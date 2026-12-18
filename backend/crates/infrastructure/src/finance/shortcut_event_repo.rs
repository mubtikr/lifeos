//! `finance_shortcut_events` repository: per-event idempotency (T-P5-05).

use async_trait::async_trait;
use lifeos_application::finance::ports::{ShortcutEventRecord, ShortcutEventRepository};
use lifeos_application::finance::FinanceError;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed shortcut event adapter (tenanted on every statement).
pub struct PgShortcutEventRepository {
    pool: PgPool,
}

impl PgShortcutEventRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl ShortcutEventRepository for PgShortcutEventRepository {
    async fn record_if_new(
        &self,
        user_id: Uuid,
        record: &ShortcutEventRecord,
    ) -> Result<bool, FinanceError> {
        let inserted: Option<(Uuid,)> = sqlx::query_as(
            "INSERT INTO finance_shortcut_events \
             (user_id, event_id, event_type, action, transaction_id) \
             VALUES ($1::uuid, $2, $3, $4, $5) \
             ON CONFLICT (user_id, event_id) DO NOTHING \
             RETURNING id",
        )
        .bind(user_id)
        .bind(&record.event_id)
        .bind(&record.event_type)
        .bind(&record.action)
        .bind(record.transaction_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        Ok(inserted.is_some())
    }
}
