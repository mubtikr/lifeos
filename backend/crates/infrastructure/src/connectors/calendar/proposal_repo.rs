//! SQLx adapter over `calendar_proposals` (Module 2 baseline, Doc 07 §2;
//! tenanted on every statement — Doc 06 §2.4-10).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::connectors::calendar::{
    CalendarProposal, CalendarProposalRepository, CalendarServiceError,
};
use sqlx::PgPool;
use uuid::Uuid;

use sqlx::FromRow;

#[derive(Debug, FromRow)]
struct ProposalRow {
    id: Uuid,
    user_id: Uuid,
    source_module: String,
    title: String,
    proposed_start: DateTime<Utc>,
    proposed_end: DateTime<Utc>,
    rationale: Option<String>,
    status: String,
    external_event_id: Option<String>,
    lifeos_event_id: Option<Uuid>,
}

/// PostgreSQL `calendar_proposals` repository.
pub struct PgCalendarProposalRepository {
    pool: PgPool,
}

impl PgCalendarProposalRepository {
    /// Wraps an existing connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl CalendarProposalRepository for PgCalendarProposalRepository {
    async fn find(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<Option<CalendarProposal>, CalendarServiceError> {
        let row = sqlx::query_as::<_, ProposalRow>(
            "SELECT id, user_id, source_module, title, proposed_start, proposed_end, \
                    rationale, status, external_event_id, lifeos_event_id \
             FROM calendar_proposals WHERE user_id = $1 AND id = $2",
        )
        .bind(user_id)
        .bind(proposal_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        Ok(row.map(|row| CalendarProposal {
            id: row.id,
            user_id: row.user_id,
            source_module: row.source_module,
            title: row.title,
            proposed_start: row.proposed_start,
            proposed_end: row.proposed_end,
            rationale: row.rationale,
            status: row.status,
            external_event_id: row.external_event_id,
            lifeos_event_id: row.lifeos_event_id,
        }))
    }

    async fn list_window(
        &self,
        user_id: Uuid,
        start: DateTime<Utc>,
        end: DateTime<Utc>,
    ) -> Result<Vec<CalendarProposal>, CalendarServiceError> {
        let rows = sqlx::query_as::<_, ProposalRow>(
            "SELECT id, user_id, source_module, title, proposed_start, proposed_end, \
                    rationale, status, external_event_id, lifeos_event_id \
             FROM calendar_proposals \
             WHERE user_id = $1 AND status <> 'dismissed' \
               AND proposed_start < $3 AND proposed_end > $2 \
             ORDER BY proposed_start ASC, id ASC LIMIT 500",
        )
        .bind(user_id)
        .bind(start)
        .bind(end)
        .fetch_all(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        Ok(rows
            .into_iter()
            .map(|row| CalendarProposal {
                id: row.id,
                user_id: row.user_id,
                source_module: row.source_module,
                title: row.title,
                proposed_start: row.proposed_start,
                proposed_end: row.proposed_end,
                rationale: row.rationale,
                status: row.status,
                external_event_id: row.external_event_id,
                lifeos_event_id: row.lifeos_event_id,
            })
            .collect())
    }

    async fn stamp_external_event(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
        external_event_id: &str,
        lifeos_event_id: Uuid,
    ) -> Result<(), CalendarServiceError> {
        let result = sqlx::query(
            "UPDATE calendar_proposals \
             SET external_event_id = $3, lifeos_event_id = $4, updated_at = NOW() \
             WHERE user_id = $1 AND id = $2",
        )
        .bind(user_id)
        .bind(proposal_id)
        .bind(external_event_id)
        .bind(lifeos_event_id)
        .execute(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        if result.rows_affected() == 0 {
            return Err(CalendarServiceError::NotFound(
                "calendar proposal not found".to_owned(),
            ));
        }
        Ok(())
    }
}
