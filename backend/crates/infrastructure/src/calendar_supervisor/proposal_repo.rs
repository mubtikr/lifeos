//! SQLx adapter over `calendar_proposals` for the Calendar Supervisor
//! (TASK-501; tenanted on every statement — Doc 06 §2.4-10).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::calendar_supervisor::{
    NewSupervisorProposal, StoredProposal, SupervisorProposalRepository, SupervisorServiceError,
};
use lifeos_domain::calendar_supervisor::ScoredSlot;
use rust_decimal::Decimal;
use serde::{Deserialize, Serialize};
use sqlx::{FromRow, PgPool};
use std::str::FromStr;
use uuid::Uuid;

#[derive(Debug, FromRow)]
struct ProposalRow {
    id: Uuid,
    user_id: Uuid,
    source_module: String,
    title: String,
    cognitive_profile: Option<String>,
    proposed_start: DateTime<Utc>,
    proposed_end: DateTime<Utc>,
    rationale: Option<String>,
    status: String,
    external_event_id: Option<String>,
    lifeos_event_id: Option<Uuid>,
    source_title: Option<String>,
    candidates: serde_json::Value,
    conflict: Option<serde_json::Value>,
    created_at: DateTime<Utc>,
}

#[derive(Debug, Serialize, Deserialize)]
struct CandidateJson {
    start: DateTime<Utc>,
    end: DateTime<Utc>,
    curve_fit: u8,
    readiness_fit: u8,
    compatibility: u8,
    total: String,
}

impl From<&ScoredSlot> for CandidateJson {
    fn from(slot: &ScoredSlot) -> Self {
        Self {
            start: slot.start,
            end: slot.end,
            curve_fit: slot.curve_fit,
            readiness_fit: slot.readiness_fit,
            compatibility: slot.compatibility,
            total: slot.total.round_dp(4).to_string(),
        }
    }
}

impl From<CandidateJson> for ScoredSlot {
    fn from(candidate: CandidateJson) -> Self {
        Self {
            start: candidate.start,
            end: candidate.end,
            curve_fit: candidate.curve_fit,
            readiness_fit: candidate.readiness_fit,
            compatibility: candidate.compatibility,
            total: Decimal::from_str(&candidate.total).unwrap_or(Decimal::ZERO),
        }
    }
}

fn candidates_to_json(
    candidates: &[ScoredSlot],
) -> Result<serde_json::Value, SupervisorServiceError> {
    let payload: Vec<CandidateJson> = candidates.iter().map(CandidateJson::from).collect();
    serde_json::to_value(payload).map_err(|error| SupervisorServiceError::Store(error.to_string()))
}

fn candidates_from_json(value: &serde_json::Value) -> Vec<ScoredSlot> {
    serde_json::from_value::<Vec<CandidateJson>>(value.clone())
        .map(|items| items.into_iter().map(ScoredSlot::from).collect())
        .unwrap_or_default()
}

impl From<ProposalRow> for StoredProposal {
    fn from(row: ProposalRow) -> Self {
        let candidates = candidates_from_json(&row.candidates);
        Self {
            id: row.id,
            user_id: row.user_id,
            source_module: row.source_module,
            title: row.title,
            cognitive_profile: row.cognitive_profile,
            proposed_start: row.proposed_start,
            proposed_end: row.proposed_end,
            rationale: row.rationale,
            status: row.status,
            external_event_id: row.external_event_id,
            lifeos_event_id: row.lifeos_event_id,
            source_title: row.source_title,
            candidates,
            conflict: row.conflict,
            created_at: row.created_at,
        }
    }
}

const SELECT_COLUMNS: &str = "id, user_id, source_module, title, cognitive_profile, \
     proposed_start, proposed_end, rationale, status, external_event_id, lifeos_event_id, \
     source_title, candidates, conflict, created_at";

/// Upper bound on rows returned by one listing (oldest proposed start first).
pub const MAX_LISTED_PROPOSALS: i64 = 500;

/// PostgreSQL `calendar_proposals` repository for the supervisor.
pub struct PgSupervisorProposalRepository {
    pool: PgPool,
}

impl PgSupervisorProposalRepository {
    /// Wraps an existing connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl SupervisorProposalRepository for PgSupervisorProposalRepository {
    async fn create(
        &self,
        user_id: Uuid,
        record: &NewSupervisorProposal,
    ) -> Result<StoredProposal, SupervisorServiceError> {
        let candidates = candidates_to_json(&record.candidates)?;
        let row = sqlx::query_as::<_, ProposalRow>(
            "INSERT INTO calendar_proposals \
             (id, user_id, source_module, title, cognitive_profile, proposed_start, \
              proposed_end, rationale, status, source_title, candidates, conflict) \
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12) \
             RETURNING id, user_id, source_module, title, cognitive_profile, \
                       proposed_start, proposed_end, rationale, status, \
                       external_event_id, lifeos_event_id, source_title, candidates, \
                       conflict, created_at",
        )
        .bind(record.id)
        .bind(user_id)
        .bind(&record.source_module)
        .bind(&record.title)
        .bind(&record.cognitive_profile)
        .bind(record.proposed_start)
        .bind(record.proposed_end)
        .bind(&record.rationale)
        .bind(&record.status)
        .bind(&record.source_title)
        .bind(candidates)
        .bind(&record.conflict)
        .fetch_one(&self.pool)
        .await
        .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        Ok(row.into())
    }

    async fn find(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<Option<StoredProposal>, SupervisorServiceError> {
        let sql = format!(
            "SELECT {SELECT_COLUMNS} FROM calendar_proposals WHERE user_id = $1 AND id = $2"
        );
        let row = sqlx::query_as::<_, ProposalRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(proposal_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        Ok(row.map(StoredProposal::from))
    }

    async fn list_by_status(
        &self,
        user_id: Uuid,
        status: Option<&str>,
    ) -> Result<Vec<StoredProposal>, SupervisorServiceError> {
        let sql = format!(
            "SELECT {SELECT_COLUMNS} FROM calendar_proposals \
             WHERE user_id = $1 AND ($2::text IS NULL OR status = $2) \
             ORDER BY proposed_start ASC, id ASC LIMIT $3"
        );
        let rows = sqlx::query_as::<_, ProposalRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(status)
            .bind(MAX_LISTED_PROPOSALS)
            .fetch_all(&self.pool)
            .await
            .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        Ok(rows.into_iter().map(StoredProposal::from).collect())
    }

    async fn list_filtered(
        &self,
        user_id: Uuid,
        status: Option<&str>,
        from: Option<DateTime<Utc>>,
        to: Option<DateTime<Utc>>,
    ) -> Result<Vec<StoredProposal>, SupervisorServiceError> {
        let sql = format!(
            "SELECT {SELECT_COLUMNS} FROM calendar_proposals \
             WHERE user_id = $1 AND ($2::text IS NULL OR status = $2) \
               AND ($3::timestamptz IS NULL OR proposed_start >= $3) \
               AND ($4::timestamptz IS NULL OR proposed_start < $4) \
             ORDER BY proposed_start ASC, id ASC LIMIT $5"
        );
        let rows = sqlx::query_as::<_, ProposalRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(status)
            .bind(from)
            .bind(to)
            .bind(MAX_LISTED_PROPOSALS)
            .fetch_all(&self.pool)
            .await
            .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        Ok(rows.into_iter().map(StoredProposal::from).collect())
    }

    async fn transition_status(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
        from: &str,
        to: &str,
    ) -> Result<bool, SupervisorServiceError> {
        let updated: Option<(Uuid,)> = sqlx::query_as(
            "UPDATE calendar_proposals SET status = $4, updated_at = NOW() \
             WHERE user_id = $1 AND id = $2 AND status = $3 \
             RETURNING id",
        )
        .bind(user_id)
        .bind(proposal_id)
        .bind(from)
        .bind(to)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        Ok(updated.is_some())
    }
}
