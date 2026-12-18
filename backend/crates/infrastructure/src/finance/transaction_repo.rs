//! `transactions` repository: idempotent capture, exact balance math, transfer
//! pairing (Doc 06 §2.3-5, Doc 07 §2).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::finance::ports::{
    NewTransaction, RecordOutcome, Transaction, TransactionRepository, TriageStatus,
};
use lifeos_application::finance::FinanceError;
use lifeos_domain::finance::intent::IntentBucket;
use lifeos_domain::finance::ledger::Direction;
use lifeos_domain::finance::money::Currency;
use rust_decimal::Decimal;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed transaction adapter (tenanted on every statement).
pub struct PgTransactionRepository {
    pool: PgPool,
}

impl PgTransactionRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct TransactionRow {
    id: Uuid,
    account_id: Uuid,
    account_type: String,
    direction: String,
    amount: Decimal,
    currency: String,
    egp_equivalent: Option<Decimal>,
    intent_bucket: Option<String>,
    merchant: Option<String>,
    counterparty: Option<String>,
    raw_source: Option<String>,
    triage_status: String,
    impulse_flag: bool,
    transfer_pair_id: Option<Uuid>,
    created_at: DateTime<Utc>,
}

impl TryFrom<TransactionRow> for Transaction {
    type Error = FinanceError;

    fn try_from(row: TransactionRow) -> Result<Self, Self::Error> {
        Ok(Self {
            id: row.id,
            account_id: row.account_id,
            account_type: row.account_type,
            direction: Direction::parse(&row.direction).ok_or_else(|| {
                FinanceError::store(format!("unknown direction: {}", row.direction))
            })?,
            amount: row.amount,
            currency: Currency::parse_char3(&row.currency).map_err(FinanceError::store)?,
            egp_equivalent: row.egp_equivalent,
            intent_bucket: row.intent_bucket.as_deref().and_then(IntentBucket::parse),
            merchant: row.merchant,
            counterparty: row.counterparty,
            raw_source: row.raw_source,
            triage_status: TriageStatus::parse(&row.triage_status)
                .ok_or_else(|| FinanceError::store("unknown triage status"))?,
            impulse_flag: row.impulse_flag,
            transfer_pair_id: row.transfer_pair_id,
            created_at: row.created_at,
        })
    }
}

impl PgTransactionRepository {
    async fn find_by_id(
        &self,
        user_id: Uuid,
        transaction_id: Uuid,
    ) -> Result<Option<Transaction>, FinanceError> {
        let row: Option<TransactionRow> = sqlx::query_as(
            "SELECT t.id, t.account_id, a.account_type, t.direction, t.amount, t.currency, \
                    t.egp_equivalent, t.intent_bucket, t.merchant, t.counterparty, t.raw_source, \
                    t.triage_status, t.impulse_flag, t.transfer_pair_id, t.created_at \
             FROM transactions t \
             JOIN accounts a ON a.id = t.account_id AND a.user_id = t.user_id \
             WHERE t.user_id = $1::uuid AND t.id = $2",
        )
        .bind(user_id)
        .bind(transaction_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        row.map(Transaction::try_from).transpose()
    }
}

#[async_trait]
impl TransactionRepository for PgTransactionRepository {
    async fn record(
        &self,
        user_id: Uuid,
        new: &NewTransaction,
        occurred_at: DateTime<Utc>,
    ) -> Result<RecordOutcome, FinanceError> {
        let mut db = self.pool.begin().await.map_err(FinanceError::store)?;
        let inserted: Option<(Uuid,)> = sqlx::query_as(
            "INSERT INTO transactions \
             (user_id, account_id, direction, amount, currency, egp_equivalent, intent_bucket, \
              merchant, counterparty, raw_source, triage_status, impulse_flag, idempotency_key, \
              created_at) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14) \
             ON CONFLICT (user_id, idempotency_key) DO NOTHING \
             RETURNING id",
        )
        .bind(user_id)
        .bind(new.account_id)
        .bind(new.direction.as_str())
        .bind(new.amount)
        .bind(new.currency.as_char3())
        .bind(new.egp_equivalent)
        .bind(new.intent_bucket.map(IntentBucket::as_str))
        .bind(&new.merchant)
        .bind(&new.counterparty)
        .bind(&new.raw_source)
        .bind(new.triage_status.as_str())
        .bind(new.impulse_flag)
        .bind(&new.idempotency_key)
        .bind(occurred_at)
        .fetch_optional(&mut *db)
        .await
        .map_err(FinanceError::store)?;

        let Some((transaction_id,)) = inserted else {
            db.rollback().await.map_err(FinanceError::store)?;
            let existing = self
                .find_by_idempotency_key(user_id, &new.idempotency_key)
                .await?
                .ok_or_else(|| FinanceError::store("idempotency replay lost its transaction"))?;
            return Ok(RecordOutcome {
                transaction: existing,
                created: false,
            });
        };

        let delta = new.direction.signed_delta(new.balance_amount);
        let updated = sqlx::query(
            "UPDATE accounts SET balance = balance + $3, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(new.account_id)
        .bind(delta)
        .execute(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        if updated.rows_affected() != 1 {
            db.rollback().await.map_err(FinanceError::store)?;
            return Err(FinanceError::NotFound("account"));
        }
        db.commit().await.map_err(FinanceError::store)?;

        let transaction = self
            .find_by_id(user_id, transaction_id)
            .await?
            .ok_or_else(|| FinanceError::store("recorded transaction disappeared"))?;
        Ok(RecordOutcome {
            transaction,
            created: true,
        })
    }

    async fn find_by_idempotency_key(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
    ) -> Result<Option<Transaction>, FinanceError> {
        let row: Option<TransactionRow> = sqlx::query_as(
            "SELECT t.id, t.account_id, a.account_type, t.direction, t.amount, t.currency, \
                    t.egp_equivalent, t.intent_bucket, t.merchant, t.counterparty, t.raw_source, \
                    t.triage_status, t.impulse_flag, t.transfer_pair_id, t.created_at \
             FROM transactions t \
             JOIN accounts a ON a.id = t.account_id AND a.user_id = t.user_id \
             WHERE t.user_id = $1::uuid AND t.idempotency_key = $2",
        )
        .bind(user_id)
        .bind(idempotency_key)
        .fetch_optional(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        row.map(Transaction::try_from).transpose()
    }

    async fn list(&self, user_id: Uuid, limit: i64) -> Result<Vec<Transaction>, FinanceError> {
        let rows: Vec<TransactionRow> = sqlx::query_as(
            "SELECT t.id, t.account_id, a.account_type, t.direction, t.amount, t.currency, \
                    t.egp_equivalent, t.intent_bucket, t.merchant, t.counterparty, t.raw_source, \
                    t.triage_status, t.impulse_flag, t.transfer_pair_id, t.created_at \
             FROM transactions t \
             JOIN accounts a ON a.id = t.account_id AND a.user_id = t.user_id \
             WHERE t.user_id = $1::uuid ORDER BY t.created_at DESC, t.id DESC LIMIT $2",
        )
        .bind(user_id)
        .bind(limit)
        .fetch_all(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        rows.into_iter().map(Transaction::try_from).collect()
    }

    async fn find_transfer_candidate(
        &self,
        user_id: Uuid,
        account_id: Uuid,
        direction: Direction,
        amount: Decimal,
        since: DateTime<Utc>,
    ) -> Result<Option<Transaction>, FinanceError> {
        let row: Option<TransactionRow> = sqlx::query_as(
            "SELECT t.id, t.account_id, a.account_type, t.direction, t.amount, t.currency, \
                    t.egp_equivalent, t.intent_bucket, t.merchant, t.counterparty, t.raw_source, \
                    t.triage_status, t.impulse_flag, t.transfer_pair_id, t.created_at \
             FROM transactions t \
             JOIN accounts a ON a.id = t.account_id AND a.user_id = t.user_id \
             WHERE t.user_id = $1::uuid AND t.account_id <> $2 AND t.direction = $3 \
               AND t.amount = $4 AND t.transfer_pair_id IS NULL AND t.created_at >= $5 \
             ORDER BY t.created_at DESC LIMIT 1",
        )
        .bind(user_id)
        .bind(account_id)
        .bind(direction.as_str())
        .bind(amount)
        .bind(since)
        .fetch_optional(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        row.map(Transaction::try_from).transpose()
    }

    async fn link_pair(
        &self,
        user_id: Uuid,
        first: Uuid,
        second: Uuid,
    ) -> Result<(), FinanceError> {
        let mut db = self.pool.begin().await.map_err(FinanceError::store)?;
        for (id, partner) in [(first, second), (second, first)] {
            let updated = sqlx::query(
                "UPDATE transactions \
                 SET transfer_pair_id = $3, intent_bucket = 'internal_transfer', updated_at = NOW() \
                 WHERE user_id = $1::uuid AND id = $2 AND transfer_pair_id IS NULL",
            )
            .bind(user_id)
            .bind(id)
            .bind(partner)
            .execute(&mut *db)
            .await
            .map_err(FinanceError::store)?;
            if updated.rows_affected() != 1 {
                db.rollback().await.map_err(FinanceError::store)?;
                return Err(FinanceError::Validation(
                    "transfer leg is already paired or missing".to_owned(),
                ));
            }
        }
        db.commit().await.map_err(FinanceError::store)
    }

    async fn count_pending_triage(&self, user_id: Uuid) -> Result<u64, FinanceError> {
        let count = sqlx::query_scalar::<_, i64>(
            "SELECT COUNT(*) FROM transactions \
             WHERE user_id = $1::uuid AND triage_status = 'pending_review'",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        Ok(u64::try_from(count).unwrap_or_default())
    }

    async fn count_similar(
        &self,
        user_id: Uuid,
        merchant: &str,
        amount: Decimal,
        currency: Currency,
        since: DateTime<Utc>,
        exclude: Uuid,
    ) -> Result<i64, FinanceError> {
        sqlx::query_scalar::<_, i64>(
            "SELECT COUNT(*) FROM transactions \
             WHERE user_id = $1::uuid AND merchant = $2 AND amount = $3 AND currency = $4 \
               AND created_at >= $5 AND id <> $6",
        )
        .bind(user_id)
        .bind(merchant)
        .bind(amount)
        .bind(currency.as_char3())
        .bind(since)
        .bind(exclude)
        .fetch_one(&self.pool)
        .await
        .map_err(FinanceError::store)
    }
}
