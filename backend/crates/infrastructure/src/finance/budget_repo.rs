//! `budgets` repository: one monthly limit per spending bucket (T-P5-05).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::finance::ports::{Budget, BudgetRepository};
use lifeos_application::finance::FinanceError;
use lifeos_domain::finance::intent::IntentBucket;
use lifeos_domain::finance::money::Currency;
use rust_decimal::Decimal;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed budget adapter (tenanted on every statement).
pub struct PgBudgetRepository {
    pool: PgPool,
}

impl PgBudgetRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct BudgetRow {
    id: Uuid,
    intent_bucket: Option<String>,
    primary_category_id: Option<Uuid>,
    monthly_limit: Decimal,
    currency: String,
    created_at: DateTime<Utc>,
    updated_at: DateTime<Utc>,
}

impl TryFrom<BudgetRow> for Budget {
    type Error = FinanceError;

    fn try_from(row: BudgetRow) -> Result<Self, Self::Error> {
        Ok(Self {
            id: row.id,
            intent_bucket: row.intent_bucket,
            primary_category_id: row.primary_category_id,
            monthly_limit: row.monthly_limit,
            currency: Currency::parse_char3(&row.currency).map_err(FinanceError::store)?,
            created_at: row.created_at,
            updated_at: row.updated_at,
        })
    }
}

#[async_trait]
impl BudgetRepository for PgBudgetRepository {
    async fn list(&self, user_id: Uuid) -> Result<Vec<Budget>, FinanceError> {
        let rows: Vec<BudgetRow> = sqlx::query_as(
            "SELECT id, intent_bucket, primary_category_id, monthly_limit, currency, created_at, \
                    updated_at \
             FROM budgets WHERE user_id = $1::uuid ORDER BY intent_bucket NULLS LAST, id",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        rows.into_iter().map(Budget::try_from).collect()
    }

    async fn upsert(
        &self,
        user_id: Uuid,
        intent_bucket: IntentBucket,
        monthly_limit: Decimal,
        currency: Currency,
    ) -> Result<Budget, FinanceError> {
        let row: BudgetRow = sqlx::query_as(
            "INSERT INTO budgets (user_id, intent_bucket, monthly_limit, currency) \
             VALUES ($1::uuid, $2, $3, $4) \
             ON CONFLICT (user_id, intent_bucket) WHERE intent_bucket IS NOT NULL \
             DO UPDATE SET monthly_limit = EXCLUDED.monthly_limit, \
                           currency = EXCLUDED.currency, \
                           updated_at = NOW() \
             RETURNING id, intent_bucket, primary_category_id, monthly_limit, currency, \
                       created_at, updated_at",
        )
        .bind(user_id)
        .bind(intent_bucket.as_str())
        .bind(monthly_limit)
        .bind(currency.as_char3())
        .fetch_one(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        Budget::try_from(row)
    }
}
