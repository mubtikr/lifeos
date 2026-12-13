//! `accounts` repository: tenanted multi-currency balances (Doc 03 §4.3).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::finance::ports::{Account, AccountRepository, NewAccount};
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
}
