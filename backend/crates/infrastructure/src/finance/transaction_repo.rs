//! `transactions` repository: idempotent capture, exact balance math, search,
//! transfer pairing, reconciliation and aggregates (Doc 06 §2.3-5, Doc 07 §2).

use std::collections::BTreeMap;

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::finance::ports::{
    DeleteTransactionOutcome, LedgerAggregates, NewTransaction, NewTransfer, ReconcileOutcome,
    RecordOutcome, Transaction, TransactionPage, TransactionQuery, TransactionRepository,
    TransactionUpdate, TransferOutcome, TriageStatus,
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

const TX_SELECT: &str = "SELECT t.id, t.account_id, a.name AS account_name, a.account_type, \
     t.direction, t.amount, t.currency, t.balance_amount, t.egp_equivalent, t.intent_bucket, \
     t.merchant, t.counterparty, t.primary_category_id, t.note, t.raw_source, t.source, \
     t.triage_status, t.impulse_flag, t.transfer_pair_id, t.created_at, t.updated_at \
     FROM transactions t \
     JOIN accounts a ON a.id = t.account_id AND a.user_id = t.user_id";

#[derive(sqlx::FromRow)]
struct TransactionRow {
    id: Uuid,
    account_id: Uuid,
    account_name: String,
    account_type: String,
    direction: String,
    amount: Decimal,
    currency: String,
    balance_amount: Decimal,
    egp_equivalent: Option<Decimal>,
    intent_bucket: Option<String>,
    merchant: Option<String>,
    counterparty: Option<String>,
    primary_category_id: Option<Uuid>,
    note: Option<String>,
    raw_source: Option<String>,
    source: String,
    triage_status: String,
    impulse_flag: bool,
    transfer_pair_id: Option<Uuid>,
    created_at: DateTime<Utc>,
    updated_at: DateTime<Utc>,
}

impl TryFrom<TransactionRow> for Transaction {
    type Error = FinanceError;

    fn try_from(row: TransactionRow) -> Result<Self, Self::Error> {
        Ok(Self {
            id: row.id,
            account_id: row.account_id,
            account_name: row.account_name,
            account_type: row.account_type,
            direction: Direction::parse(&row.direction).ok_or_else(|| {
                FinanceError::store(format!("unknown direction: {}", row.direction))
            })?,
            amount: row.amount,
            currency: Currency::parse_char3(&row.currency).map_err(FinanceError::store)?,
            balance_amount: row.balance_amount,
            egp_equivalent: row.egp_equivalent,
            intent_bucket: row.intent_bucket.as_deref().and_then(IntentBucket::parse),
            merchant: row.merchant,
            counterparty: row.counterparty,
            primary_category_id: row.primary_category_id,
            note: row.note,
            raw_source: row.raw_source,
            source: row.source,
            triage_status: TriageStatus::parse(&row.triage_status)
                .ok_or_else(|| FinanceError::store("unknown triage status"))?,
            impulse_flag: row.impulse_flag,
            transfer_pair_id: row.transfer_pair_id,
            created_at: row.created_at,
            updated_at: row.updated_at,
        })
    }
}

/// Fetches one tenanted transaction (shared with the recurring adapter).
pub(crate) async fn fetch_transaction(
    pool: &PgPool,
    user_id: Uuid,
    transaction_id: Uuid,
) -> Result<Option<Transaction>, FinanceError> {
    let sql = format!("{TX_SELECT} WHERE t.user_id = $1::uuid AND t.id = $2");
    let row: Option<TransactionRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
        .bind(user_id)
        .bind(transaction_id)
        .fetch_optional(pool)
        .await
        .map_err(FinanceError::store)?;
    row.map(Transaction::try_from).transpose()
}

#[derive(sqlx::FromRow)]
struct TargetRow {
    id: Uuid,
    account_id: Uuid,
    direction: String,
    balance_amount: Decimal,
    transfer_pair_id: Option<Uuid>,
}

#[derive(sqlx::FromRow)]
struct PartnerRow {
    id: Uuid,
    account_id: Uuid,
    direction: String,
    balance_amount: Decimal,
}

#[derive(sqlx::FromRow)]
struct TransferAccountRow {
    currency: String,
}

#[derive(sqlx::FromRow)]
struct ReconcileAccountRow {
    id: Uuid,
    name: String,
    account_type: String,
    currency: String,
    balance: Decimal,
    created_at: DateTime<Utc>,
}

impl ReconcileAccountRow {
    fn try_into_account(self) -> Result<lifeos_application::finance::ports::Account, FinanceError> {
        Ok(lifeos_application::finance::ports::Account {
            id: self.id,
            name: self.name,
            account_type: self.account_type,
            currency: Currency::parse_char3(&self.currency).map_err(FinanceError::store)?,
            balance: self.balance,
            created_at: self.created_at,
        })
    }
}

#[derive(sqlx::FromRow)]
struct BucketTotalRow {
    intent_bucket: Option<String>,
    total: Decimal,
}

impl PgTransactionRepository {
    async fn find_by_id(
        &self,
        user_id: Uuid,
        transaction_id: Uuid,
    ) -> Result<Option<Transaction>, FinanceError> {
        let sql = format!("{TX_SELECT} WHERE t.user_id = $1::uuid AND t.id = $2");
        let row: Option<TransactionRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(transaction_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(FinanceError::store)?;
        row.map(Transaction::try_from).transpose()
    }

    async fn replay_transfer(
        &self,
        user_id: Uuid,
        existing: Transaction,
    ) -> Result<TransferOutcome, FinanceError> {
        let partner = match existing.transfer_pair_id {
            Some(partner_id) => self
                .find_by_id(user_id, partner_id)
                .await?
                .ok_or_else(|| FinanceError::store("paired transfer partner disappeared"))?,
            None => existing.clone(),
        };
        let (out, r#in) = if existing.direction == Direction::Debit {
            (existing, partner)
        } else {
            (partner, existing)
        };
        Ok(TransferOutcome {
            out,
            r#in,
            created: false,
        })
    }
}

#[async_trait]
#[allow(clippy::too_many_lines)]
impl TransactionRepository for PgTransactionRepository {
    async fn record(
        &self,
        user_id: Uuid,
        new: &NewTransaction,
        occurred_at: DateTime<Utc>,
    ) -> Result<RecordOutcome, FinanceError> {
        let mut db = self.pool.begin().await.map_err(FinanceError::store)?;
        let locked: Option<(Uuid,)> = sqlx::query_as(
            "SELECT id FROM accounts WHERE user_id = $1::uuid AND id = $2 FOR UPDATE",
        )
        .bind(user_id)
        .bind(new.account_id)
        .fetch_optional(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        if locked.is_none() {
            db.rollback().await.map_err(FinanceError::store)?;
            return Err(FinanceError::NotFound("account"));
        }
        let inserted: Option<(Uuid,)> = sqlx::query_as(
            "INSERT INTO transactions \
             (user_id, account_id, direction, amount, currency, balance_amount, egp_equivalent, \
              intent_bucket, merchant, counterparty, primary_category_id, note, raw_source, \
              source, triage_status, impulse_flag, idempotency_key, created_at, updated_at) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, \
                     $16, $17, $18, $18) \
             ON CONFLICT (user_id, idempotency_key) DO NOTHING \
             RETURNING id",
        )
        .bind(user_id)
        .bind(new.account_id)
        .bind(new.direction.as_str())
        .bind(new.amount)
        .bind(new.currency.as_char3())
        .bind(new.balance_amount)
        .bind(new.egp_equivalent)
        .bind(new.intent_bucket.map(IntentBucket::as_str))
        .bind(&new.merchant)
        .bind(&new.counterparty)
        .bind(new.primary_category_id)
        .bind(&new.note)
        .bind(&new.raw_source)
        .bind(&new.source)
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
        let sql = format!("{TX_SELECT} WHERE t.user_id = $1::uuid AND t.idempotency_key = $2");
        let row: Option<TransactionRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(idempotency_key)
            .fetch_optional(&self.pool)
            .await
            .map_err(FinanceError::store)?;
        row.map(Transaction::try_from).transpose()
    }

    async fn find(
        &self,
        user_id: Uuid,
        transaction_id: Uuid,
    ) -> Result<Option<Transaction>, FinanceError> {
        self.find_by_id(user_id, transaction_id).await
    }

    async fn list(&self, user_id: Uuid, limit: i64) -> Result<Vec<Transaction>, FinanceError> {
        let sql = format!(
            "{TX_SELECT} WHERE t.user_id = $1::uuid \
             ORDER BY t.created_at DESC, t.id DESC LIMIT $2"
        );
        let rows: Vec<TransactionRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(limit)
            .fetch_all(&self.pool)
            .await
            .map_err(FinanceError::store)?;
        rows.into_iter().map(Transaction::try_from).collect()
    }

    async fn search(
        &self,
        user_id: Uuid,
        query: &TransactionQuery,
    ) -> Result<TransactionPage, FinanceError> {
        let limit = usize::try_from(query.limit.max(1)).unwrap_or(50);
        let fetch_limit = i64::try_from(limit.saturating_add(1)).unwrap_or(201);
        let (cursor_at, cursor_id) = match query.cursor {
            Some((at, id)) => (Some(at), Some(id)),
            None => (None, None),
        };
        let sql = format!(
            "{TX_SELECT} \
             WHERE t.user_id = $1::uuid \
               AND ($2::text IS NULL OR finance_normalize_text( \
                    COALESCE(t.merchant, '') || ' ' || COALESCE(t.counterparty, '') || ' ' || \
                    COALESCE(t.note, '') || ' ' || t.amount::text \
               ) LIKE '%' || $2 || '%') \
               AND ($3::uuid IS NULL OR t.account_id = $3) \
               AND ($4::text IS NULL OR t.intent_bucket = $4) \
               AND ($5::text IS NULL OR t.triage_status = $5) \
               AND ($6::text IS NULL OR t.direction = $6) \
               AND ($7::timestamptz IS NULL OR t.created_at >= $7) \
               AND ($8::timestamptz IS NULL OR t.created_at < $8) \
               AND ($9::uuid IS NULL OR t.primary_category_id = $9) \
               AND ($10::timestamptz IS NULL OR (t.created_at, t.id) < ($10::timestamptz, $11::uuid)) \
             ORDER BY t.created_at DESC, t.id DESC LIMIT $12"
        );
        let mut rows: Vec<TransactionRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(query.q.as_deref())
            .bind(query.account_id)
            .bind(query.intent_bucket.map(IntentBucket::as_str))
            .bind(query.triage_status.map(TriageStatus::as_str))
            .bind(query.direction.map(Direction::as_str))
            .bind(query.from)
            .bind(query.to)
            .bind(query.category_id)
            .bind(cursor_at)
            .bind(cursor_id)
            .bind(fetch_limit)
            .fetch_all(&self.pool)
            .await
            .map_err(FinanceError::store)?;
        let has_more = rows.len() > limit;
        if has_more {
            rows.truncate(limit);
        }
        let next_cursor = if has_more {
            rows.last().map(|row| (row.created_at, row.id))
        } else {
            None
        };
        let items = rows
            .into_iter()
            .map(Transaction::try_from)
            .collect::<Result<Vec<_>, _>>()?;
        Ok(TransactionPage { items, next_cursor })
    }

    async fn update(
        &self,
        user_id: Uuid,
        transaction_id: Uuid,
        update: &TransactionUpdate,
        now: DateTime<Utc>,
    ) -> Result<Option<Transaction>, FinanceError> {
        let result = sqlx::query(
            "UPDATE transactions SET \
                intent_bucket = CASE WHEN $3::boolean THEN $4::text ELSE intent_bucket END, \
                primary_category_id = CASE WHEN $5::boolean THEN $6::uuid ELSE primary_category_id END, \
                merchant = CASE WHEN $7::boolean THEN $8::text ELSE merchant END, \
                counterparty = CASE WHEN $9::boolean THEN $10::text ELSE counterparty END, \
                note = CASE WHEN $11::boolean THEN $12::text ELSE note END, \
                triage_status = COALESCE($13::text, triage_status), \
                impulse_flag = COALESCE($14::boolean, impulse_flag), \
                updated_at = $15 \
             WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(transaction_id)
        .bind(update.intent_bucket.is_some())
        .bind(update.intent_bucket.flatten().map(IntentBucket::as_str))
        .bind(update.primary_category_id.is_some())
        .bind(update.primary_category_id.flatten())
        .bind(update.merchant.is_some())
        .bind(update.merchant.as_ref().and_then(|value| value.as_deref()))
        .bind(update.counterparty.is_some())
        .bind(
            update
                .counterparty
                .as_ref()
                .and_then(|value| value.as_deref()),
        )
        .bind(update.note.is_some())
        .bind(update.note.as_ref().and_then(|value| value.as_deref()))
        .bind(update.triage_status.map(TriageStatus::as_str))
        .bind(update.impulse_flag)
        .bind(now)
        .execute(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        if result.rows_affected() == 0 {
            return Ok(None);
        }
        self.find_by_id(user_id, transaction_id).await
    }

    #[allow(clippy::too_many_lines)]
    async fn delete(
        &self,
        user_id: Uuid,
        transaction_id: Uuid,
        delete_pair: bool,
    ) -> Result<DeleteTransactionOutcome, FinanceError> {
        let mut db = self.pool.begin().await.map_err(FinanceError::store)?;
        let target: Option<TargetRow> = sqlx::query_as(
            "SELECT id, account_id, direction, balance_amount, transfer_pair_id \
             FROM transactions WHERE user_id = $1::uuid AND id = $2 FOR UPDATE",
        )
        .bind(user_id)
        .bind(transaction_id)
        .fetch_optional(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        let Some(target) = target else {
            db.rollback().await.map_err(FinanceError::store)?;
            return Ok(DeleteTransactionOutcome::NotFound);
        };
        let target_direction = Direction::parse(&target.direction)
            .ok_or_else(|| FinanceError::store("bad direction"))?;
        let mut partner: Option<PartnerRow> = None;
        if let Some(partner_id) = target.transfer_pair_id {
            partner = sqlx::query_as(
                "SELECT id, account_id, direction, balance_amount \
                 FROM transactions WHERE user_id = $1::uuid AND id = $2 FOR UPDATE",
            )
            .bind(user_id)
            .bind(partner_id)
            .fetch_optional(&mut *db)
            .await
            .map_err(FinanceError::store)?;
        }

        let mut balance_reversals: BTreeMap<Uuid, Decimal> = BTreeMap::new();
        let signed_target = target_direction.signed_delta(target.balance_amount);
        *balance_reversals
            .entry(target.account_id)
            .or_insert(Decimal::ZERO) -= signed_target;

        let mut delete_ids: Vec<Uuid> = vec![target.id];
        if let Some(partner) = &partner {
            if delete_pair {
                let partner_direction = Direction::parse(&partner.direction)
                    .ok_or_else(|| FinanceError::store("bad direction"))?;
                *balance_reversals
                    .entry(partner.account_id)
                    .or_insert(Decimal::ZERO) -=
                    partner_direction.signed_delta(partner.balance_amount);
                delete_ids.push(partner.id);
            } else {
                sqlx::query(
                    "UPDATE transactions SET transfer_pair_id = NULL, intent_bucket = NULL, \
                     updated_at = NOW() WHERE user_id = $1::uuid AND id = $2",
                )
                .bind(user_id)
                .bind(partner.id)
                .execute(&mut *db)
                .await
                .map_err(FinanceError::store)?;
            }
        }

        for (account_id, reversal) in balance_reversals {
            sqlx::query(
                "UPDATE accounts SET balance = balance + $3, updated_at = NOW() \
                 WHERE user_id = $1::uuid AND id = $2",
            )
            .bind(user_id)
            .bind(account_id)
            .bind(reversal)
            .execute(&mut *db)
            .await
            .map_err(FinanceError::store)?;
        }
        if delete_ids.len() > 1 {
            sqlx::query(
                "UPDATE transactions SET transfer_pair_id = NULL \
                 WHERE user_id = $1::uuid AND id = ANY($2)",
            )
            .bind(user_id)
            .bind(&delete_ids)
            .execute(&mut *db)
            .await
            .map_err(FinanceError::store)?;
        }
        sqlx::query("DELETE FROM transactions WHERE user_id = $1::uuid AND id = ANY($2)")
            .bind(user_id)
            .bind(&delete_ids)
            .execute(&mut *db)
            .await
            .map_err(FinanceError::store)?;
        db.commit().await.map_err(FinanceError::store)?;
        Ok(DeleteTransactionOutcome::Deleted)
    }

    #[allow(clippy::too_many_lines)]
    async fn create_transfer(
        &self,
        user_id: Uuid,
        new: &NewTransfer,
        occurred_at: DateTime<Utc>,
    ) -> Result<TransferOutcome, FinanceError> {
        let mut db = self.pool.begin().await.map_err(FinanceError::store)?;
        let account_ids = vec![new.from_account_id, new.to_account_id];
        let accounts: Vec<TransferAccountRow> = sqlx::query_as(
            "SELECT currency FROM accounts \
             WHERE user_id = $1::uuid AND id = ANY($2) ORDER BY id FOR UPDATE",
        )
        .bind(user_id)
        .bind(&account_ids)
        .fetch_all(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        if accounts.len() != 2 {
            db.rollback().await.map_err(FinanceError::store)?;
            return Err(FinanceError::NotFound("account"));
        }
        for account in &accounts {
            let currency = Currency::parse_char3(&account.currency).map_err(FinanceError::store)?;
            if currency != new.currency {
                db.rollback().await.map_err(FinanceError::store)?;
                return Err(FinanceError::CurrencyMismatch {
                    amount: new.currency,
                    account: currency,
                });
            }
        }

        let out_id = Uuid::new_v4();
        let in_id = Uuid::new_v4();
        let inserted: Option<(Uuid,)> = sqlx::query_as(
            "INSERT INTO transactions \
             (id, user_id, account_id, direction, amount, currency, balance_amount, intent_bucket, \
              merchant, note, source, triage_status, impulse_flag, \
              idempotency_key, created_at, updated_at) \
             VALUES ($1, $2::uuid, $3, 'debit', $4, $5, $4, 'internal_transfer', $6, $7, 'transfer', \
                     'confirmed', FALSE, $8, $9, $9) \
             ON CONFLICT (user_id, idempotency_key) DO NOTHING \
             RETURNING id",
        )
        .bind(out_id)
        .bind(user_id)
        .bind(new.from_account_id)
        .bind(new.amount)
        .bind(new.currency.as_char3())
        .bind(&new.merchant_out)
        .bind(&new.note)
        .bind(&new.idempotency_key)
        .bind(occurred_at)
        .fetch_optional(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        if inserted.is_none() {
            db.rollback().await.map_err(FinanceError::store)?;
            let existing = self
                .find_by_idempotency_key(user_id, &new.idempotency_key)
                .await?
                .ok_or_else(|| FinanceError::store("transfer replay lost its transaction"))?;
            return self.replay_transfer(user_id, existing).await;
        }
        sqlx::query(
            "INSERT INTO transactions \
             (id, user_id, account_id, direction, amount, currency, balance_amount, intent_bucket, \
              merchant, note, source, triage_status, impulse_flag, \
              idempotency_key, created_at, updated_at) \
             VALUES ($1, $2::uuid, $3, 'credit', $4, $5, $4, 'internal_transfer', $6, $7, 'transfer', \
                     'confirmed', FALSE, $8, $9, $9)",
        )
        .bind(in_id)
        .bind(user_id)
        .bind(new.to_account_id)
        .bind(new.amount)
        .bind(new.currency.as_char3())
        .bind(&new.merchant_in)
        .bind(&new.note)
        .bind(format!("{}#in", new.idempotency_key))
        .bind(occurred_at)
        .execute(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        for (leg_id, partner_id) in [(out_id, in_id), (in_id, out_id)] {
            sqlx::query(
                "UPDATE transactions SET transfer_pair_id = $3 \
                 WHERE user_id = $1::uuid AND id = $2",
            )
            .bind(user_id)
            .bind(leg_id)
            .bind(partner_id)
            .execute(&mut *db)
            .await
            .map_err(FinanceError::store)?;
        }
        let out_updated = sqlx::query(
            "UPDATE accounts SET balance = balance - $3, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(new.from_account_id)
        .bind(new.amount)
        .execute(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        let in_updated = sqlx::query(
            "UPDATE accounts SET balance = balance + $3, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(new.to_account_id)
        .bind(new.amount)
        .execute(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        if out_updated.rows_affected() != 1 || in_updated.rows_affected() != 1 {
            db.rollback().await.map_err(FinanceError::store)?;
            return Err(FinanceError::NotFound("account"));
        }
        db.commit().await.map_err(FinanceError::store)?;
        let out = self
            .find_by_id(user_id, out_id)
            .await?
            .ok_or_else(|| FinanceError::store("transfer out leg disappeared"))?;
        let r#in = self
            .find_by_id(user_id, in_id)
            .await?
            .ok_or_else(|| FinanceError::store("transfer in leg disappeared"))?;
        Ok(TransferOutcome {
            out,
            r#in,
            created: true,
        })
    }

    #[allow(clippy::too_many_lines)]
    async fn reconcile(
        &self,
        user_id: Uuid,
        account_id: Uuid,
        actual_balance: Decimal,
        note: Option<String>,
        idempotency_key: &str,
        now: DateTime<Utc>,
    ) -> Result<ReconcileOutcome, FinanceError> {
        let mut db = self.pool.begin().await.map_err(FinanceError::store)?;
        let locked: Option<ReconcileAccountRow> = sqlx::query_as(
            "SELECT id, name, account_type, currency, balance, created_at FROM accounts \
             WHERE user_id = $1::uuid AND id = $2 FOR UPDATE",
        )
        .bind(user_id)
        .bind(account_id)
        .fetch_optional(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        let Some(current) = locked else {
            db.rollback().await.map_err(FinanceError::store)?;
            return Err(FinanceError::NotFound("account"));
        };
        let existing: Option<(Uuid, Uuid)> = sqlx::query_as(
            "SELECT id, account_id FROM transactions \
             WHERE user_id = $1::uuid AND idempotency_key = $2",
        )
        .bind(user_id)
        .bind(idempotency_key)
        .fetch_optional(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        if let Some((existing_id, existing_account)) = existing {
            if existing_account != account_id {
                db.rollback().await.map_err(FinanceError::store)?;
                return Err(FinanceError::idempotency_conflict());
            }
            db.rollback().await.map_err(FinanceError::store)?;
            let account = current.try_into_account()?;
            let adjustment = self
                .find_by_id(user_id, existing_id)
                .await?
                .ok_or_else(|| FinanceError::store("reconcile replay lost its adjustment"))?;
            return Ok(ReconcileOutcome {
                account,
                adjustment: Some(adjustment),
                replayed: true,
            });
        }
        let current_currency =
            Currency::parse_char3(&current.currency).map_err(FinanceError::store)?;
        let delta = actual_balance - current.balance;
        if delta.is_zero() {
            db.rollback().await.map_err(FinanceError::store)?;
            return Ok(ReconcileOutcome {
                account: current.try_into_account()?,
                adjustment: None,
                replayed: false,
            });
        }
        let direction = if delta > Decimal::ZERO {
            Direction::Credit
        } else {
            Direction::Debit
        };
        let adjustment_id = Uuid::new_v4();
        let inserted: Option<(Uuid,)> = sqlx::query_as(
            "INSERT INTO transactions \
             (id, user_id, account_id, direction, amount, currency, balance_amount, merchant, \
              note, source, triage_status, impulse_flag, idempotency_key, created_at, updated_at) \
             VALUES ($1, $2::uuid, $3, $4, $5, $6, $5, 'Balance adjustment', $7, 'adjustment', \
                     'confirmed', FALSE, $8, $9, $9) \
             ON CONFLICT (user_id, idempotency_key) DO NOTHING \
             RETURNING id",
        )
        .bind(adjustment_id)
        .bind(user_id)
        .bind(account_id)
        .bind(direction.as_str())
        .bind(delta.abs())
        .bind(current_currency.as_char3())
        .bind(&note)
        .bind(idempotency_key)
        .bind(now)
        .fetch_optional(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        if inserted.is_none() {
            db.rollback().await.map_err(FinanceError::store)?;
            let existing = self
                .find_by_idempotency_key(user_id, idempotency_key)
                .await?
                .ok_or_else(|| FinanceError::store("reconcile conflict lost its adjustment"))?;
            if existing.account_id != account_id {
                return Err(FinanceError::idempotency_conflict());
            }
            return Ok(ReconcileOutcome {
                account: current.try_into_account()?,
                adjustment: Some(existing),
                replayed: true,
            });
        }
        sqlx::query(
            "UPDATE accounts SET balance = $3, updated_at = $4 \
             WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(account_id)
        .bind(actual_balance)
        .bind(now)
        .execute(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        db.commit().await.map_err(FinanceError::store)?;
        let adjustment = self
            .find_by_id(user_id, adjustment_id)
            .await?
            .ok_or_else(|| FinanceError::store("reconcile adjustment disappeared"))?;
        let mut updated = current.try_into_account()?;
        updated.balance = actual_balance;
        Ok(ReconcileOutcome {
            account: updated,
            adjustment: Some(adjustment),
            replayed: false,
        })
    }

    async fn summary_aggregates(
        &self,
        user_id: Uuid,
        currency: Currency,
        month_start: DateTime<Utc>,
        month_end: DateTime<Utc>,
        window_start: DateTime<Utc>,
    ) -> Result<LedgerAggregates, FinanceError> {
        let excluded_source = "('adjustment', 'transfer')";
        let month_sql = format!(
            "SELECT \
                COALESCE(SUM(CASE WHEN direction = 'credit' THEN amount ELSE 0 END), 0) AS income, \
                COALESCE(SUM(CASE WHEN direction = 'debit' THEN amount ELSE 0 END), 0) AS expense \
             FROM transactions \
             WHERE user_id = $1::uuid AND currency = $2 \
               AND created_at >= $3 AND created_at < $4 \
               AND source NOT IN {excluded_source} \
               AND (intent_bucket IS NULL OR intent_bucket NOT IN ('internal_transfer', 'debt_reimbursable'))"
        );
        let (month_income, month_expense): (Decimal, Decimal) =
            sqlx::query_as(sqlx::AssertSqlSafe(month_sql))
                .bind(user_id)
                .bind(currency.as_char3())
                .bind(month_start)
                .bind(month_end)
                .fetch_one(&self.pool)
                .await
                .map_err(FinanceError::store)?;

        let bucket_sql = format!(
            "SELECT intent_bucket, COALESCE(SUM(CASE WHEN direction = 'debit' THEN amount ELSE -amount END), 0) AS total \
             FROM transactions \
             WHERE user_id = $1::uuid AND currency = $2 \
               AND created_at >= $3 AND created_at < $4 \
               AND source NOT IN {excluded_source} \
               AND intent_bucket IN ('essential_need', 'business_investment', 'self_growth', 'charity_family', 'lifestyle_want') \
             GROUP BY intent_bucket"
        );
        let bucket_rows: Vec<BucketTotalRow> = sqlx::query_as(sqlx::AssertSqlSafe(bucket_sql))
            .bind(user_id)
            .bind(currency.as_char3())
            .bind(month_start)
            .bind(month_end)
            .fetch_all(&self.pool)
            .await
            .map_err(FinanceError::store)?;
        let mut bucket_totals = Vec::with_capacity(bucket_rows.len());
        for row in bucket_rows {
            if let Some(bucket) = row.intent_bucket.as_deref().and_then(IntentBucket::parse) {
                bucket_totals.push((bucket, row.total));
            }
        }

        let window_sql = format!(
            "SELECT COALESCE(SUM(amount), 0) FROM transactions \
             WHERE user_id = $1::uuid AND currency = $2 \
               AND created_at >= $3 AND created_at < $4 \
               AND direction = 'debit' \
               AND source NOT IN {excluded_source} \
               AND (intent_bucket IS NULL OR intent_bucket NOT IN ('internal_transfer', 'debt_reimbursable'))"
        );
        let window_expense: Decimal = sqlx::query_scalar(sqlx::AssertSqlSafe(window_sql))
            .bind(user_id)
            .bind(currency.as_char3())
            .bind(window_start)
            .bind(month_end)
            .fetch_one(&self.pool)
            .await
            .map_err(FinanceError::store)?;

        let pending_triage_count: i64 = sqlx::query_scalar(
            "SELECT COUNT(*) FROM transactions \
             WHERE user_id = $1::uuid AND triage_status = 'pending_review'",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(FinanceError::store)?;

        Ok(LedgerAggregates {
            month_income,
            month_expense,
            bucket_totals,
            window_expense,
            pending_triage_count,
        })
    }

    async fn find_transfer_candidate(
        &self,
        user_id: Uuid,
        account_id: Uuid,
        direction: Direction,
        amount: Decimal,
        since: DateTime<Utc>,
    ) -> Result<Option<Transaction>, FinanceError> {
        let sql = format!(
            "{TX_SELECT} \
             WHERE t.user_id = $1::uuid AND t.account_id <> $2 AND t.direction = $3 \
               AND t.amount = $4 AND t.transfer_pair_id IS NULL AND t.created_at >= $5 \
             ORDER BY t.created_at DESC LIMIT 1"
        );
        let row: Option<TransactionRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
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
