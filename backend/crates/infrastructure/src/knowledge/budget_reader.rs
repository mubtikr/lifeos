//! Reads the Module 4 remaining Self-Growth / Business budget for the Tier-4
//! Budget Impact Check (Doc 03 §5.2-13 "reads your Module 4 Self-Growth /
//! Business budget remaining this month before you buy").
//!
//! Backed by `budgets.monthly_limit` minus month-to-date net spend in the
//! same intent bucket(s) from `transactions` (exact `NUMERIC(18,4)`).

use async_trait::async_trait;
use chrono::NaiveDate;
use lifeos_application::knowledge::ports::{BudgetReader, BudgetSnapshot};
use lifeos_domain::finance::money::Currency;
use lifeos_domain::knowledge::KnowledgeError;
use rust_decimal::Decimal;
use sqlx::PgPool;
use uuid::Uuid;

/// Intent buckets that count as the Self-Growth / Business budget
/// (`IntentBucket::SelfGrowth` / `BusinessInvestment` wire strings).
const BUDGET_BUCKETS: [&str; 2] = ["self_growth", "business_investment"];

/// SQLx-backed budget reader (tenanted on `user_id`).
pub struct PgBudgetReader {
    pool: PgPool,
}

impl PgBudgetReader {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl BudgetReader for PgBudgetReader {
    async fn budget_snapshot(
        &self,
        user_id: Uuid,
        today: NaiveDate,
    ) -> Result<Option<BudgetSnapshot>, KnowledgeError> {
        let currency_code = Currency::Egp.as_char3();
        let limit: Option<(Option<Decimal>,)> = sqlx::query_as(
            "SELECT SUM(monthly_limit) \
             FROM budgets \
             WHERE user_id = $1::uuid \
               AND intent_bucket = ANY($2) \
               AND currency = $3",
        )
        .bind(user_id)
        .bind(BUDGET_BUCKETS.to_vec())
        .bind(currency_code)
        .fetch_optional(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        let Some((Some(limit),)) = limit else {
            return Ok(None);
        };
        let (spent,): (Decimal,) = sqlx::query_as(
            "SELECT COALESCE(SUM(amount), 0) \
             FROM transactions \
             WHERE user_id = $1::uuid \
               AND direction = 'debit' \
               AND currency = $2 \
               AND created_at >= date_trunc('month', $3::date)::timestamptz \
               AND intent_bucket = ANY($4)",
        )
        .bind(user_id)
        .bind(currency_code)
        .bind(today)
        .bind(BUDGET_BUCKETS.to_vec())
        .fetch_one(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        Ok(Some(BudgetSnapshot {
            remaining: limit - spent,
            currency: Currency::Egp,
        }))
    }
}
