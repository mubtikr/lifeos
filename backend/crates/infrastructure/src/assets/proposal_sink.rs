//! Calendar Supervisor proposal sink for preventive maintenance
//! (TASK-503A; Doc 03 §4.5, Doc 07 §4.2).

use async_trait::async_trait;
use chrono::{Duration, TimeZone, Utc};
use lifeos_application::assets::ports::{MaintenanceProposal, MaintenanceProposalSink};
use lifeos_application::assets::AssetError;
use sqlx::PgPool;
use uuid::Uuid;

/// Persists maintenance proposals idempotently into `calendar_proposals`.
pub struct PgMaintenanceProposalSink {
    pool: PgPool,
}

impl PgMaintenanceProposalSink {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl MaintenanceProposalSink for PgMaintenanceProposalSink {
    async fn create_proposal(
        &self,
        user_id: Uuid,
        proposal: &MaintenanceProposal,
    ) -> Result<bool, AssetError> {
        let start_naive = proposal
            .due_date
            .and_hms_opt(9, 0, 0)
            .ok_or_else(|| AssetError::Validation("invalid maintenance due date".to_owned()))?;
        let proposed_start = Utc.from_utc_datetime(&start_naive);
        let proposed_end = proposed_start + Duration::hours(1);
        let day_start =
            Utc.from_utc_datetime(&proposal.due_date.and_hms_opt(0, 0, 0).ok_or_else(|| {
                AssetError::Validation("invalid maintenance due date".to_owned())
            })?);
        let day_end = day_start + Duration::days(1);

        let existing: Option<(Uuid,)> = sqlx::query_as(
            "SELECT id FROM calendar_proposals \
             WHERE user_id = $1::uuid AND source_module = $2 AND title = $3 \
               AND proposed_start >= $4 AND proposed_start < $5 \
               AND status IN ('pending', 'approved', 'shifted') \
             LIMIT 1",
        )
        .bind(user_id)
        .bind(&proposal.source_module)
        .bind(&proposal.title)
        .bind(day_start)
        .bind(day_end)
        .fetch_optional(&self.pool)
        .await
        .map_err(AssetError::store)?;
        if existing.is_some() {
            return Ok(false);
        }
        sqlx::query(
            "INSERT INTO calendar_proposals \
             (id, user_id, source_module, title, cognitive_profile, proposed_start, \
              proposed_end, rationale, status) \
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8, 'pending')",
        )
        .bind(Uuid::new_v4())
        .bind(user_id)
        .bind(&proposal.source_module)
        .bind(&proposal.title)
        .bind("maintenance")
        .bind(proposed_start)
        .bind(proposed_end)
        .bind(&proposal.rationale)
        .execute(&self.pool)
        .await
        .map_err(AssetError::store)?;
        Ok(true)
    }
}
