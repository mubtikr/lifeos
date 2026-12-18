//! `accounts` repository: tenanted multi-currency balances (Doc 03 §4.3).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::finance::ports::{
    Account, AccountDeleteOutcome, AccountRepository, AccountUpdate, NewAccount,
};
use lifeos_application::finance::FinanceError;
use lifeos_domain::finance::money::Currency;
use rust_decimal::Decimal;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed accounts adapter (every statement is scoped to `user_id`).
pub struct PgAccountRepository {
    pool: PgPool,
}

impl PgAccountRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct AccountRow {
    id: Uuid,
    name: String,
    account_type: String,
    currency: String,
    balance: Decimal,
    created_at: DateTime<Utc>,
}

impl TryFrom<AccountRow> for Account {
    type Error = FinanceError;

    fn try_from(row: AccountRow) -> Result<Self, Self::Error> {
        Ok(Self {
            id: row.id,
            name: row.name,
            account_type: row.account_type,
            currency: Currency::parse_char3(&row.currency).map_err(FinanceError::store)?,
            balance: row.balance,
            created_at: row.created_at,
        })
    }
}

#[async_trait]
impl AccountRepository for PgAccountRepository {
    async fn create(&self, user_id: Uuid, new: &NewAccount) -> Result<Account, FinanceError> {
        let row: AccountRow = sqlx::query_as(
            "INSERT INTO accounts (user_id, name, account_type, currency, balance) \
             VALUES ($1::uuid, $2, $3, $4, $5) \
             RETURNING id, name, account_type, currency, balance, created_at",
        )
        .bind(user_id)
        .bind(&new.name)
        .bind(&new.account_type)
        .bind(new.currency.as_char3())
        .bind(new.opening_balance)
        .fetch_one(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        Account::try_from(row)
    }

    async fn list(&self, user_id: Uuid) -> Result<Vec<Account>, FinanceError> {
        let rows: Vec<AccountRow> = sqlx::query_as(
            "SELECT id, name, account_type, currency, balance, created_at FROM accounts \
             WHERE user_id = $1::uuid ORDER BY created_at, id",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        rows.into_iter().map(Account::try_from).collect()
    }

    async fn find(&self, user_id: Uuid, account_id: Uuid) -> Result<Option<Account>, FinanceError> {
        let row: Option<AccountRow> = sqlx::query_as(
            "SELECT id, name, account_type, currency, balance, created_at FROM accounts \
             WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(account_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        row.map(Account::try_from).transpose()
    }

    async fn update(
        &self,
        user_id: Uuid,
        account_id: Uuid,
        update: &AccountUpdate,
    ) -> Result<Option<Account>, FinanceError> {
        let mut db = self.pool.begin().await.map_err(FinanceError::store)?;
        let locked: Option<AccountRow> = sqlx::query_as(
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
            return Ok(None);
        };
        if let Some(currency) = update.currency {
            if currency.as_char3() != current.currency {
                let has_transactions: bool = sqlx::query_scalar(
                    "SELECT EXISTS(SELECT 1 FROM transactions \
                     WHERE user_id = $1::uuid AND account_id = $2)",
                )
                .bind(user_id)
                .bind(account_id)
                .fetch_one(&mut *db)
                .await
                .map_err(FinanceError::store)?;
                if has_transactions {
                    db.rollback().await.map_err(FinanceError::store)?;
                    return Err(FinanceError::currency_immutable());
                }
            }
        }
        let row: AccountRow = sqlx::query_as(
            "UPDATE accounts \
             SET name = COALESCE($3, name), \
                 account_type = COALESCE($4, account_type), \
                 currency = COALESCE($5, currency), \
                 updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2 \
             RETURNING id, name, account_type, currency, balance, created_at",
        )
        .bind(user_id)
        .bind(account_id)
        .bind(update.name.as_deref())
        .bind(update.account_type.as_deref())
        .bind(update.currency.map(Currency::as_char3))
        .fetch_one(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        db.commit().await.map_err(FinanceError::store)?;
        Account::try_from(row).map(Some)
    }

    async fn delete_if_empty(
        &self,
        user_id: Uuid,
        account_id: Uuid,
    ) -> Result<AccountDeleteOutcome, FinanceError> {
        let mut db = self.pool.begin().await.map_err(FinanceError::store)?;
        let locked: Option<(Uuid,)> = sqlx::query_as(
            "SELECT id FROM accounts WHERE user_id = $1::uuid AND id = $2 FOR UPDATE",
        )
        .bind(user_id)
        .bind(account_id)
        .fetch_optional(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        if locked.is_none() {
            db.rollback().await.map_err(FinanceError::store)?;
            return Ok(AccountDeleteOutcome::NotFound);
        }
        let has_transactions: bool = sqlx::query_scalar(
            "SELECT EXISTS(SELECT 1 FROM transactions \
             WHERE user_id = $1::uuid AND account_id = $2)",
        )
        .bind(user_id)
        .bind(account_id)
        .fetch_one(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        if has_transactions {
            db.rollback().await.map_err(FinanceError::store)?;
            return Ok(AccountDeleteOutcome::HasTransactions);
        }
        sqlx::query("DELETE FROM accounts WHERE user_id = $1::uuid AND id = $2")
            .bind(user_id)
            .bind(account_id)
            .execute(&mut *db)
            .await
            .map_err(FinanceError::store)?;
        db.commit().await.map_err(FinanceError::store)?;
        Ok(AccountDeleteOutcome::Deleted)
    }
}
