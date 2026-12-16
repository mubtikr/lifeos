//! Reads recurring debit groups from the Module 4 finance ledger
//! (`transactions`) to feed subscription detection (Doc 03 §5.2-7,
//! Doc 07 §4.1-21).

use async_trait::async_trait;
use chrono::NaiveDate;
use lifeos_application::knowledge::ports::{FinanceLedgerReader, LedgerChargeGroup};
use lifeos_domain::finance::money::Currency;
use lifeos_domain::knowledge::KnowledgeError;
use rust_decimal::Decimal;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed ledger reader (tenanted on `user_id`).
pub struct PgFinanceLedgerReader {
    pool: PgPool,
}

impl PgFinanceLedgerReader {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct ChargeGroupRow {
    merchant: String,
    amount: Decimal,
    currency: String,
    occurrences: i64,
}

#[async_trait]
impl FinanceLedgerReader for PgFinanceLedgerReader {
    async fn recurring_candidates(
        &self,
        user_id: Uuid,
        since: NaiveDate,
    ) -> Result<Vec<LedgerChargeGroup>, KnowledgeError> {
        let rows: Vec<ChargeGroupRow> = sqlx::query_as(
            "SELECT merchant, amount, currency, COUNT(*) AS occurrences \
             FROM transactions \
             WHERE user_id = $1::uuid \
               AND direction = 'debit' \
               AND merchant IS NOT NULL \
               AND created_at >= $2::date::timestamptz \
             GROUP BY merchant, amount, currency \
             ORDER BY merchant ASC, amount DESC",
        )
        .bind(user_id)
        .bind(since)
        .fetch_all(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        rows.into_iter()
            .map(|row| {
                Ok(LedgerChargeGroup {
                    merchant: row.merchant,
                    amount: row.amount,
                    currency: Currency::parse_char3(&row.currency)
                        .map_err(KnowledgeError::store)?,
                    occurrences: row.occurrences,
                })
            })
            .collect()
    }
}
