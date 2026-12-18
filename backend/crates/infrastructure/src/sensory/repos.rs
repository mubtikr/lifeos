//! SQLx/PostgreSQL adapter for the Ambient Sensory Bus (TASK-505A; tenanted on
//! every statement — Doc 06 §2.4-10).

#![allow(clippy::too_many_lines)]

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::sensory::ports::{
    BriefRecord, CommitmentRecord, IngestEventRecord, InteractionRecord, MuteSchedule,
    NewCalendarProposal, NewCommitment, NewIngestEvent, NewMemoryFact, NewSensoryProposal,
    PurgeCounts, RelationshipRecord, SensoryDevice, SensoryPreferences, SensoryProposalRecord,
    SensoryStore,
};
use lifeos_domain::sensory::{SanctuaryPolicy, SensoryError};
use serde_json::Value;
use sqlx::{FromRow, PgPool};
use uuid::Uuid;

#[derive(Debug, FromRow)]
struct DeviceRow {
    id: Uuid,
    device_name: String,
    modality: String,
    mute_schedules: Value,
    status: String,
    created_at: DateTime<Utc>,
    updated_at: DateTime<Utc>,
}

impl From<DeviceRow> for SensoryDevice {
    fn from(row: DeviceRow) -> Self {
        let mute_schedules =
            serde_json::from_value::<Vec<MuteSchedule>>(row.mute_schedules).unwrap_or_default();
        Self {
            id: row.id,
            device_name: row.device_name,
            modality: row.modality,
            mute_schedules,
            status: row.status,
            created_at: row.created_at,
            updated_at: row.updated_at,
        }
    }
}

#[derive(Debug, FromRow)]
struct PreferencesRow {
    listening_paused: bool,
    retention_mode: String,
    policy: Value,
}

#[derive(Debug, FromRow)]
struct IngestRow {
    id: Uuid,
    sequence_id: String,
    status: String,
    classification_summary: Value,
    raw_audio_bytes: i32,
    raw_audio_purged_at: Option<DateTime<Utc>>,
    created_at: DateTime<Utc>,
}

impl From<IngestRow> for IngestEventRecord {
    fn from(row: IngestRow) -> Self {
        Self {
            id: row.id,
            sequence_id: row.sequence_id,
            status: row.status,
            summary: row.classification_summary,
            raw_audio_bytes: i64::from(row.raw_audio_bytes),
            raw_audio_purged_at: row.raw_audio_purged_at,
            created_at: row.created_at,
        }
    }
}

#[derive(Debug, FromRow)]
struct RelationshipRow {
    id: Uuid,
    name: String,
    ring: String,
    communication_style: Option<String>,
    last_contact_at: Option<DateTime<Utc>>,
}

impl From<RelationshipRow> for RelationshipRecord {
    fn from(row: RelationshipRow) -> Self {
        Self {
            id: row.id,
            name: row.name,
            ring: row.ring,
            communication_style: row.communication_style,
            last_contact_at: row.last_contact_at,
        }
    }
}

#[derive(Debug, FromRow)]
struct CommitmentRow {
    id: Uuid,
    relationship_id: Option<Uuid>,
    person_name: Option<String>,
    direction: String,
    description: String,
    due_date: Option<NaiveDate>,
    status: String,
    linked_task_id: Option<Uuid>,
    created_at: DateTime<Utc>,
}

impl From<CommitmentRow> for CommitmentRecord {
    fn from(row: CommitmentRow) -> Self {
        Self {
            id: row.id,
            relationship_id: row.relationship_id,
            person_name: row.person_name,
            direction: row.direction,
            description: row.description,
            due_date: row.due_date,
            status: row.status,
            linked_task_id: row.linked_task_id,
            created_at: row.created_at,
        }
    }
}

#[derive(Debug, FromRow)]
struct ProposalRow {
    id: Uuid,
    commitment_id: Option<Uuid>,
    calendar_proposal_id: Option<Uuid>,
    kind: String,
    status: String,
    person_name: Option<String>,
    title: String,
    payload: Value,
    external_task_id: Option<String>,
    approved_at: Option<DateTime<Utc>>,
    created_at: DateTime<Utc>,
}

impl From<ProposalRow> for SensoryProposalRecord {
    fn from(row: ProposalRow) -> Self {
        Self {
            id: row.id,
            commitment_id: row.commitment_id,
            calendar_proposal_id: row.calendar_proposal_id,
            kind: row.kind,
            status: row.status,
            person_name: row.person_name,
            title: row.title,
            payload: row.payload,
            external_task_id: row.external_task_id,
            approved_at: row.approved_at,
            created_at: row.created_at,
        }
    }
}

const DEVICE_COLUMNS: &str =
    "id, device_name, modality, mute_schedules, status, created_at, updated_at";
const PROPOSAL_COLUMNS: &str = "id, commitment_id, calendar_proposal_id, kind, status, \
     person_name, title, payload, external_task_id, approved_at, created_at";
const COMMITMENT_SELECT: &str = "SELECT c.id, c.relationship_id, r.name AS person_name, \
     c.direction, c.description, c.due_date, c.status, c.linked_task_id, c.created_at \
     FROM commitments c LEFT JOIN relationships r ON r.id = c.relationship_id AND r.user_id = c.user_id";

#[allow(clippy::needless_pass_by_value)]
fn store_error(error: sqlx::Error) -> SensoryError {
    SensoryError::Store(error.to_string())
}

/// PostgreSQL sensory store.
pub struct PgSensoryStore {
    pool: PgPool,
}

impl PgSensoryStore {
    /// Wraps an existing connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl SensoryStore for PgSensoryStore {
    async fn preferences(&self, user_id: Uuid) -> Result<SensoryPreferences, SensoryError> {
        sqlx::query(
            "INSERT INTO sensory_preferences (user_id) VALUES ($1) \
             ON CONFLICT (user_id) DO NOTHING",
        )
        .bind(user_id)
        .execute(&self.pool)
        .await
        .map_err(store_error)?;
        let row = sqlx::query_as::<_, PreferencesRow>(
            "SELECT listening_paused, retention_mode, policy FROM sensory_preferences \
             WHERE user_id = $1",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(store_error)?;
        let policy = serde_json::from_value::<SanctuaryPolicy>(row.policy).unwrap_or_default();
        Ok(SensoryPreferences {
            listening_paused: row.listening_paused,
            retention_mode: row.retention_mode,
            policy,
        })
    }

    async fn save_preferences(
        &self,
        user_id: Uuid,
        prefs: &SensoryPreferences,
    ) -> Result<(), SensoryError> {
        let policy = serde_json::to_value(&prefs.policy)
            .map_err(|error| SensoryError::Store(error.to_string()))?;
        sqlx::query(
            "INSERT INTO sensory_preferences \
             (user_id, listening_paused, retention_mode, policy) \
             VALUES ($1, $2, $3, $4) \
             ON CONFLICT (user_id) DO UPDATE SET \
               listening_paused = EXCLUDED.listening_paused, \
               retention_mode = EXCLUDED.retention_mode, \
               policy = EXCLUDED.policy, \
               updated_at = NOW()",
        )
        .bind(user_id)
        .bind(prefs.listening_paused)
        .bind(&prefs.retention_mode)
        .bind(policy)
        .execute(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(())
    }

    async fn list_devices(&self, user_id: Uuid) -> Result<Vec<SensoryDevice>, SensoryError> {
        let sql = format!(
            "SELECT {DEVICE_COLUMNS} FROM sensory_devices WHERE user_id = $1 \
             ORDER BY created_at ASC"
        );
        let rows = sqlx::query_as::<_, DeviceRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .fetch_all(&self.pool)
            .await
            .map_err(store_error)?;
        Ok(rows.into_iter().map(SensoryDevice::from).collect())
    }

    async fn find_device(
        &self,
        user_id: Uuid,
        device_id: Uuid,
    ) -> Result<Option<SensoryDevice>, SensoryError> {
        let sql =
            format!("SELECT {DEVICE_COLUMNS} FROM sensory_devices WHERE user_id = $1 AND id = $2");
        let row = sqlx::query_as::<_, DeviceRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(device_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(store_error)?;
        Ok(row.map(SensoryDevice::from))
    }

    async fn upsert_device(
        &self,
        user_id: Uuid,
        device_id: Option<Uuid>,
        device_name: &str,
        modality: &str,
        mute_schedules: &[MuteSchedule],
        status: &str,
    ) -> Result<SensoryDevice, SensoryError> {
        let schedules = serde_json::to_value(mute_schedules)
            .map_err(|error| SensoryError::Store(error.to_string()))?;
        if let Some(id) = device_id {
            let sql = format!(
                "UPDATE sensory_devices SET device_name = $3, modality = $4, \
                 mute_schedules = $5, status = $6, updated_at = NOW() \
                 WHERE user_id = $1 AND id = $2 RETURNING {DEVICE_COLUMNS}"
            );
            let row = sqlx::query_as::<_, DeviceRow>(sqlx::AssertSqlSafe(sql))
                .bind(user_id)
                .bind(id)
                .bind(device_name)
                .bind(modality)
                .bind(schedules)
                .bind(status)
                .fetch_optional(&self.pool)
                .await
                .map_err(store_error)?
                .ok_or_else(|| SensoryError::NotFound("sensory device".to_owned()))?;
            return Ok(row.into());
        }
        let sql = format!(
            "INSERT INTO sensory_devices \
             (user_id, device_name, modality, mute_schedules, status) \
             VALUES ($1, $2, $3, $4, $5) RETURNING {DEVICE_COLUMNS}"
        );
        let row = sqlx::query_as::<_, DeviceRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(device_name)
            .bind(modality)
            .bind(schedules)
            .bind(status)
            .fetch_one(&self.pool)
            .await
            .map_err(store_error)?;
        Ok(row.into())
    }

    async fn update_device(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        device_name: Option<&str>,
        mute_schedules: Option<&[MuteSchedule]>,
        status: Option<&str>,
    ) -> Result<Option<SensoryDevice>, SensoryError> {
        let schedules = match mute_schedules {
            Some(value) => Some(
                serde_json::to_value(value)
                    .map_err(|error| SensoryError::Store(error.to_string()))?,
            ),
            None => None,
        };
        let sql = format!(
            "UPDATE sensory_devices SET \
               device_name = COALESCE($3, device_name), \
               mute_schedules = COALESCE($4, mute_schedules), \
               status = COALESCE($5, status), \
               updated_at = NOW() \
             WHERE user_id = $1 AND id = $2 RETURNING {DEVICE_COLUMNS}"
        );
        let row = sqlx::query_as::<_, DeviceRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(device_id)
            .bind(device_name)
            .bind(schedules)
            .bind(status)
            .fetch_optional(&self.pool)
            .await
            .map_err(store_error)?;
        Ok(row.map(SensoryDevice::from))
    }

    async fn set_devices_status_from(
        &self,
        user_id: Uuid,
        from_statuses: &[&str],
        to_status: &str,
    ) -> Result<u64, SensoryError> {
        let statuses: Vec<String> = from_statuses
            .iter()
            .map(|value| (*value).to_owned())
            .collect();
        let result = sqlx::query(
            "UPDATE sensory_devices SET status = $3, updated_at = NOW() \
             WHERE user_id = $1 AND status = ANY($2)",
        )
        .bind(user_id)
        .bind(statuses)
        .bind(to_status)
        .execute(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(result.rows_affected())
    }

    async fn find_ingest(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        sequence_id: &str,
    ) -> Result<Option<IngestEventRecord>, SensoryError> {
        let row = sqlx::query_as::<_, IngestRow>(
            "SELECT id, sequence_id, status, classification_summary, raw_audio_bytes, \
                    raw_audio_purged_at, created_at \
             FROM sensory_ingest_events \
             WHERE user_id = $1 AND device_id = $2 AND sequence_id = $3",
        )
        .bind(user_id)
        .bind(device_id)
        .bind(sequence_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(row.map(IngestEventRecord::from))
    }

    async fn create_ingest(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        event: &NewIngestEvent,
    ) -> Result<IngestEventRecord, SensoryError> {
        let row = sqlx::query_as::<_, IngestRow>(
            "INSERT INTO sensory_ingest_events \
             (user_id, device_id, sequence_id, utterances, status, raw_audio_bytes, created_at) \
             VALUES ($1, $2, $3, $4, $5, $6, $7) \
             RETURNING id, sequence_id, status, classification_summary, raw_audio_bytes, \
                       raw_audio_purged_at, created_at",
        )
        .bind(user_id)
        .bind(device_id)
        .bind(&event.sequence_id)
        .bind(&event.utterances)
        .bind(&event.status)
        .bind(i32::try_from(event.raw_audio_bytes).unwrap_or(i32::MAX))
        .bind(event.created_at)
        .fetch_one(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(row.into())
    }

    async fn finish_ingest(
        &self,
        user_id: Uuid,
        event_id: Uuid,
        status: &str,
        summary: &Value,
        session_id: Option<Uuid>,
        purged_at: DateTime<Utc>,
    ) -> Result<(), SensoryError> {
        sqlx::query(
            "UPDATE sensory_ingest_events SET status = $3, classification_summary = $4, \
                    session_id = $5, utterances = '[]'::jsonb, \
                    raw_audio_purged_at = $6, updated_at = NOW() \
             WHERE user_id = $1 AND id = $2",
        )
        .bind(user_id)
        .bind(event_id)
        .bind(status)
        .bind(summary)
        .bind(session_id)
        .bind(purged_at)
        .execute(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(())
    }

    async fn create_session(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        started_at: DateTime<Utc>,
    ) -> Result<Uuid, SensoryError> {
        let id = sqlx::query_scalar::<_, Uuid>(
            "INSERT INTO ambient_sessions (user_id, device_id, started_at) \
             SELECT $1, $2, $3 \
             WHERE EXISTS (SELECT 1 FROM sensory_devices WHERE id = $2 AND user_id = $1) \
             RETURNING id",
        )
        .bind(user_id)
        .bind(device_id)
        .bind(started_at)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?
        .ok_or_else(|| SensoryError::NotFound("sensory device".to_owned()))?;
        Ok(id)
    }

    async fn finish_session(
        &self,
        user_id: Uuid,
        session_id: Uuid,
        ended_at: DateTime<Utc>,
        purged_at: DateTime<Utc>,
    ) -> Result<(), SensoryError> {
        sqlx::query(
            "UPDATE ambient_sessions SET ended_at = $3, raw_purged_at = $4, updated_at = NOW() \
             WHERE user_id = $1 AND id = $2",
        )
        .bind(user_id)
        .bind(session_id)
        .bind(ended_at)
        .bind(purged_at)
        .execute(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(())
    }

    async fn save_transcript(
        &self,
        user_id: Uuid,
        session_id: Uuid,
        summary: &Value,
        participants: &[String],
        created_at: DateTime<Utc>,
    ) -> Result<Uuid, SensoryError> {
        let id = sqlx::query_scalar::<_, Uuid>(
            "INSERT INTO meeting_transcripts \
             (user_id, session_id, summary_json, participants, created_at) \
             SELECT $1, $2, $3, $4, $5 \
             WHERE EXISTS (SELECT 1 FROM ambient_sessions WHERE id = $2 AND user_id = $1) \
             RETURNING id",
        )
        .bind(user_id)
        .bind(session_id)
        .bind(summary)
        .bind(participants)
        .bind(created_at)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?
        .ok_or_else(|| SensoryError::NotFound("ambient session".to_owned()))?;
        Ok(id)
    }

    async fn upsert_relationship(
        &self,
        user_id: Uuid,
        name: &str,
        ring: &str,
    ) -> Result<RelationshipRecord, SensoryError> {
        let trimmed = name.trim();
        let existing = sqlx::query_as::<_, RelationshipRow>(
            "SELECT id, name, ring, communication_style, last_contact_at \
             FROM relationships \
             WHERE user_id = $1 AND lower(name) = lower($2) \
             ORDER BY created_at ASC LIMIT 1",
        )
        .bind(user_id)
        .bind(trimmed)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?;
        if let Some(row) = existing {
            return Ok(row.into());
        }
        let row = sqlx::query_as::<_, RelationshipRow>(
            "INSERT INTO relationships (user_id, name, ring) VALUES ($1, $2, $3) \
             RETURNING id, name, ring, communication_style, last_contact_at",
        )
        .bind(user_id)
        .bind(trimmed)
        .bind(ring)
        .fetch_one(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(row.into())
    }

    async fn add_interaction(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
        interaction_type: &str,
        occurred_at: DateTime<Utc>,
        summary: &str,
    ) -> Result<(), SensoryError> {
        let inserted = sqlx::query(
            "INSERT INTO relationship_interactions \
             (user_id, relationship_id, interaction_type, occurred_at, summary) \
             SELECT $1, $2, $3, $4, $5 \
             WHERE EXISTS (SELECT 1 FROM relationships WHERE id = $2 AND user_id = $1)",
        )
        .bind(user_id)
        .bind(relationship_id)
        .bind(interaction_type)
        .bind(occurred_at)
        .bind(summary)
        .execute(&self.pool)
        .await
        .map_err(store_error)?;
        if inserted.rows_affected() == 0 {
            return Err(SensoryError::NotFound("relationship".to_owned()));
        }
        sqlx::query(
            "UPDATE relationships SET last_contact_at = GREATEST(COALESCE(last_contact_at, $3), $3), \
                    updated_at = NOW() \
             WHERE user_id = $1 AND id = $2",
        )
        .bind(user_id)
        .bind(relationship_id)
        .bind(occurred_at)
        .execute(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(())
    }

    async fn create_commitment(
        &self,
        user_id: Uuid,
        commitment: &NewCommitment,
    ) -> Result<CommitmentRecord, SensoryError> {
        let row = sqlx::query_as::<_, CommitmentRow>(
            "WITH inserted AS ( \
               INSERT INTO commitments \
               (user_id, relationship_id, direction, description, due_date, status, source_session_id, created_at) \
               VALUES ($1, $2, $3, $4, $5, $6, $7, $8) RETURNING * \
             ) \
             SELECT i.id, i.relationship_id, r.name AS person_name, i.direction, i.description, \
                    i.due_date, i.status, i.linked_task_id, i.created_at \
             FROM inserted i \
             LEFT JOIN relationships r ON r.id = i.relationship_id AND r.user_id = i.user_id",
        )
        .bind(user_id)
        .bind(commitment.relationship_id)
        .bind(&commitment.direction)
        .bind(&commitment.description)
        .bind(commitment.due_date)
        .bind(&commitment.status)
        .bind(commitment.source_session_id)
        .bind(commitment.created_at)
        .fetch_one(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(row.into())
    }

    async fn create_memory_fact(
        &self,
        user_id: Uuid,
        fact: &NewMemoryFact,
    ) -> Result<Uuid, SensoryError> {
        let id = sqlx::query_scalar::<_, Uuid>(
            "INSERT INTO memory_facts \
             (user_id, fact_text, importance, source_modality, source_device_id, participants, \
              raw_media_purged_at, valid_from, created_at) \
             VALUES ($1, $2, CAST($3 AS NUMERIC(4,3)), $4, $5, $6, $7, $8, $8) \
             RETURNING id",
        )
        .bind(user_id)
        .bind(&fact.fact_text)
        .bind(f64::from(fact.importance))
        .bind(&fact.source_modality)
        .bind(fact.source_device_id)
        .bind(&fact.participants)
        .bind(fact.raw_media_purged_at)
        .bind(fact.valid_from)
        .fetch_one(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(id)
    }

    async fn create_calendar_proposal(
        &self,
        user_id: Uuid,
        proposal: &NewCalendarProposal,
    ) -> Result<Uuid, SensoryError> {
        let id = sqlx::query_scalar::<_, Uuid>(
            "INSERT INTO calendar_proposals \
             (user_id, source_module, title, cognitive_profile, proposed_start, proposed_end, \
              rationale, status, created_at) \
             VALUES ($1, $2, $3, 'admin', $4, $5, $6, 'pending', $7) \
             RETURNING id",
        )
        .bind(user_id)
        .bind(&proposal.source_module)
        .bind(&proposal.title)
        .bind(proposal.proposed_start)
        .bind(proposal.proposed_end)
        .bind(&proposal.rationale)
        .bind(proposal.created_at)
        .fetch_one(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(id)
    }

    async fn create_proposal(
        &self,
        user_id: Uuid,
        proposal: &NewSensoryProposal,
    ) -> Result<SensoryProposalRecord, SensoryError> {
        let sql = format!(
            "INSERT INTO sensory_proposals \
             (user_id, commitment_id, calendar_proposal_id, kind, status, person_name, title, payload, created_at) \
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9) RETURNING {PROPOSAL_COLUMNS}"
        );
        let row = sqlx::query_as::<_, ProposalRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(proposal.commitment_id)
            .bind(proposal.calendar_proposal_id)
            .bind(&proposal.kind)
            .bind(&proposal.status)
            .bind(&proposal.person_name)
            .bind(&proposal.title)
            .bind(&proposal.payload)
            .bind(proposal.created_at)
            .fetch_one(&self.pool)
            .await
            .map_err(store_error)?;
        Ok(row.into())
    }

    async fn list_proposals(
        &self,
        user_id: Uuid,
        status: Option<&str>,
    ) -> Result<Vec<SensoryProposalRecord>, SensoryError> {
        let rows = if let Some(status) = status {
            let sql = format!(
                "SELECT {PROPOSAL_COLUMNS} FROM sensory_proposals \
                 WHERE user_id = $1 AND status = $2 ORDER BY created_at DESC"
            );
            sqlx::query_as::<_, ProposalRow>(sqlx::AssertSqlSafe(sql))
                .bind(user_id)
                .bind(status)
                .fetch_all(&self.pool)
                .await
                .map_err(store_error)?
        } else {
            let sql = format!(
                "SELECT {PROPOSAL_COLUMNS} FROM sensory_proposals \
                 WHERE user_id = $1 ORDER BY created_at DESC"
            );
            sqlx::query_as::<_, ProposalRow>(sqlx::AssertSqlSafe(sql))
                .bind(user_id)
                .fetch_all(&self.pool)
                .await
                .map_err(store_error)?
        };
        Ok(rows.into_iter().map(SensoryProposalRecord::from).collect())
    }

    async fn find_proposal(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<Option<SensoryProposalRecord>, SensoryError> {
        let sql = format!(
            "SELECT {PROPOSAL_COLUMNS} FROM sensory_proposals WHERE user_id = $1 AND id = $2"
        );
        let row = sqlx::query_as::<_, ProposalRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(proposal_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(store_error)?;
        Ok(row.map(SensoryProposalRecord::from))
    }

    async fn approve_proposal(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
        approved_at: DateTime<Utc>,
    ) -> Result<SensoryProposalRecord, SensoryError> {
        let mut tx = self.pool.begin().await.map_err(store_error)?;
        let select_sql = format!(
            "SELECT {PROPOSAL_COLUMNS} FROM sensory_proposals \
             WHERE user_id = $1 AND id = $2 FOR UPDATE"
        );
        let current = sqlx::query_as::<_, ProposalRow>(sqlx::AssertSqlSafe(select_sql))
            .bind(user_id)
            .bind(proposal_id)
            .fetch_optional(&mut *tx)
            .await
            .map_err(store_error)?
            .ok_or_else(|| SensoryError::NotFound("sensory proposal".to_owned()))?;
        if current.status != "pending" {
            return Err(SensoryError::Validation(format!(
                "proposal is already {}",
                current.status
            )));
        }
        let due_at = current
            .payload
            .get("due_at")
            .and_then(|value| serde_json::from_value::<DateTime<Utc>>(value.clone()).ok());
        let external_id = format!("clickup-draft-{proposal_id}");
        let task_id = sqlx::query_scalar::<_, Uuid>(
            "INSERT INTO external_tasks \
             (user_id, connector_id, workspace_tag, external_id, pillar_key, title, due_at, \
              status, sync_state) \
             VALUES ($1, NULL, 'clickup', $2, NULL, $3, $4, 'pending_sync', 'pending') \
             RETURNING id",
        )
        .bind(user_id)
        .bind(&external_id)
        .bind(&current.title)
        .bind(due_at)
        .fetch_one(&mut *tx)
        .await
        .map_err(store_error)?;
        if let Some(commitment_id) = current.commitment_id {
            sqlx::query(
                "UPDATE commitments SET status = 'open', linked_task_id = $3, updated_at = NOW() \
                 WHERE user_id = $1 AND id = $2",
            )
            .bind(user_id)
            .bind(commitment_id)
            .bind(task_id)
            .execute(&mut *tx)
            .await
            .map_err(store_error)?;
        }
        if let Some(calendar_id) = current.calendar_proposal_id {
            sqlx::query(
                "UPDATE calendar_proposals SET status = 'approved', updated_at = NOW() \
                 WHERE user_id = $1 AND id = $2 AND status = 'pending'",
            )
            .bind(user_id)
            .bind(calendar_id)
            .execute(&mut *tx)
            .await
            .map_err(store_error)?;
        }
        let update_sql = format!(
            "UPDATE sensory_proposals SET status = 'approved', approved_at = $3, \
                    external_task_id = $4, updated_at = NOW() \
             WHERE user_id = $1 AND id = $2 RETURNING {PROPOSAL_COLUMNS}"
        );
        let updated = sqlx::query_as::<_, ProposalRow>(sqlx::AssertSqlSafe(update_sql))
            .bind(user_id)
            .bind(proposal_id)
            .bind(approved_at)
            .bind(task_id.to_string())
            .fetch_one(&mut *tx)
            .await
            .map_err(store_error)?;
        tx.commit().await.map_err(store_error)?;
        Ok(updated.into())
    }

    async fn list_commitments(
        &self,
        user_id: Uuid,
        relationship_id: Option<Uuid>,
        direction: Option<&str>,
    ) -> Result<Vec<CommitmentRecord>, SensoryError> {
        let sql = format!(
            "{COMMITMENT_SELECT} \
             WHERE c.user_id = $1 \
               AND ($2::uuid IS NULL OR c.relationship_id = $2) \
               AND ($3::text IS NULL OR c.direction = $3) \
             ORDER BY c.created_at DESC"
        );
        let rows = sqlx::query_as::<_, CommitmentRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(relationship_id)
            .bind(direction)
            .fetch_all(&self.pool)
            .await
            .map_err(store_error)?;
        Ok(rows.into_iter().map(CommitmentRecord::from).collect())
    }

    async fn brief(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
    ) -> Result<Option<BriefRecord>, SensoryError> {
        let relation = sqlx::query_as::<_, RelationshipRow>(
            "SELECT id, name, ring, communication_style, last_contact_at \
             FROM relationships WHERE user_id = $1 AND id = $2",
        )
        .bind(user_id)
        .bind(relationship_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?;
        let Some(row) = relation else {
            return Ok(None);
        };
        let relationship: RelationshipRecord = row.into();
        let interaction = sqlx::query_as::<_, (Option<String>, DateTime<Utc>)>(
            "SELECT summary, occurred_at FROM relationship_interactions \
             WHERE user_id = $1 AND relationship_id = $2 \
             ORDER BY occurred_at DESC LIMIT 1",
        )
        .bind(user_id)
        .bind(relationship_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?
        .and_then(|(summary, occurred_at)| {
            summary.map(|summary| InteractionRecord {
                summary,
                occurred_at,
            })
        });
        let promise_sql = format!(
            "{COMMITMENT_SELECT} \
             WHERE c.user_id = $1 AND c.relationship_id = $2 \
               AND c.status IN ('proposed', 'open') \
             ORDER BY c.created_at DESC"
        );
        let promises = sqlx::query_as::<_, CommitmentRow>(sqlx::AssertSqlSafe(promise_sql))
            .bind(user_id)
            .bind(relationship_id)
            .fetch_all(&self.pool)
            .await
            .map_err(store_error)?;
        let facts = sqlx::query_scalar::<_, String>(
            "SELECT fact_text FROM memory_facts \
             WHERE user_id = $1 \
               AND (participants @> ARRAY[$2]::text[] OR fact_text ILIKE '%' || $2 || '%') \
             ORDER BY created_at DESC LIMIT 5",
        )
        .bind(user_id)
        .bind(&relationship.name)
        .fetch_all(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(Some(BriefRecord {
            relationship,
            last_interaction: interaction,
            open_promises: promises.into_iter().map(CommitmentRecord::from).collect(),
            recent_facts: facts,
        }))
    }

    async fn save_speaker_profile(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
        encrypted_voiceprint: Vec<u8>,
        consent_at: DateTime<Utc>,
    ) -> Result<Uuid, SensoryError> {
        let exists = sqlx::query_scalar::<_, bool>(
            "SELECT EXISTS(SELECT 1 FROM relationships WHERE user_id = $1 AND id = $2)",
        )
        .bind(user_id)
        .bind(relationship_id)
        .fetch_one(&self.pool)
        .await
        .map_err(store_error)?;
        if !exists {
            return Err(SensoryError::NotFound("person".to_owned()));
        }
        let existing = sqlx::query_scalar::<_, Uuid>(
            "SELECT id FROM speaker_profiles \
             WHERE user_id = $1 AND relationship_id = $2 ORDER BY created_at DESC LIMIT 1",
        )
        .bind(user_id)
        .bind(relationship_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?;
        let id = if let Some(id) = existing {
            sqlx::query(
                "UPDATE speaker_profiles SET local_voiceprint_encrypted = $3, \
                        opt_in_consent_at = $4, updated_at = NOW() \
                 WHERE user_id = $1 AND id = $2",
            )
            .bind(user_id)
            .bind(id)
            .bind(&encrypted_voiceprint)
            .bind(consent_at)
            .execute(&self.pool)
            .await
            .map_err(store_error)?;
            id
        } else {
            sqlx::query_scalar::<_, Uuid>(
                "INSERT INTO speaker_profiles \
                 (user_id, relationship_id, local_voiceprint_encrypted, opt_in_consent_at) \
                 VALUES ($1, $2, $3, $4) RETURNING id",
            )
            .bind(user_id)
            .bind(relationship_id)
            .bind(&encrypted_voiceprint)
            .bind(consent_at)
            .fetch_one(&self.pool)
            .await
            .map_err(store_error)?
        };
        Ok(id)
    }

    async fn purge_window(
        &self,
        user_id: Uuid,
        since: DateTime<Utc>,
        now: DateTime<Utc>,
    ) -> Result<PurgeCounts, SensoryError> {
        let mut tx = self.pool.begin().await.map_err(store_error)?;
        let events = sqlx::query(
            "UPDATE sensory_ingest_events SET status = 'forgotten', \
                    utterances = '[]'::jsonb, \
                    raw_audio_purged_at = COALESCE(raw_audio_purged_at, $3), \
                    updated_at = NOW() \
             WHERE user_id = $1 AND created_at >= $2 AND created_at <= $3 \
               AND status <> 'forgotten'",
        )
        .bind(user_id)
        .bind(since)
        .bind(now)
        .execute(&mut *tx)
        .await
        .map_err(store_error)?;
        sqlx::query(
            "UPDATE ambient_sessions SET raw_purged_at = COALESCE(raw_purged_at, $3), \
                    updated_at = NOW() \
             WHERE user_id = $1 AND started_at >= $2 AND started_at <= $3",
        )
        .bind(user_id)
        .bind(since)
        .bind(now)
        .execute(&mut *tx)
        .await
        .map_err(store_error)?;
        let transcripts = sqlx::query(
            "DELETE FROM meeting_transcripts \
             WHERE user_id = $1 AND created_at >= $2 AND created_at <= $3",
        )
        .bind(user_id)
        .bind(since)
        .bind(now)
        .execute(&mut *tx)
        .await
        .map_err(store_error)?;
        let facts = sqlx::query(
            "DELETE FROM memory_facts \
             WHERE user_id = $1 AND created_at >= $2 AND created_at <= $3 \
               AND source_modality IS NOT NULL",
        )
        .bind(user_id)
        .bind(since)
        .bind(now)
        .execute(&mut *tx)
        .await
        .map_err(store_error)?;
        sqlx::query(
            "DELETE FROM sensory_proposals \
             WHERE user_id = $1 AND created_at >= $2 AND created_at <= $3",
        )
        .bind(user_id)
        .bind(since)
        .bind(now)
        .execute(&mut *tx)
        .await
        .map_err(store_error)?;
        let commitments = sqlx::query(
            "DELETE FROM commitments \
             WHERE user_id = $1 AND created_at >= $2 AND created_at <= $3 \
               AND source_session_id IS NOT NULL",
        )
        .bind(user_id)
        .bind(since)
        .bind(now)
        .execute(&mut *tx)
        .await
        .map_err(store_error)?;
        sqlx::query(
            "DELETE FROM calendar_proposals \
             WHERE user_id = $1 AND source_module = 'sensory' \
               AND created_at >= $2 AND created_at <= $3 AND status = 'pending'",
        )
        .bind(user_id)
        .bind(since)
        .bind(now)
        .execute(&mut *tx)
        .await
        .map_err(store_error)?;
        tx.commit().await.map_err(store_error)?;
        Ok(PurgeCounts {
            events_wiped: events.rows_affected(),
            transcripts_wiped: transcripts.rows_affected(),
            facts_wiped: facts.rows_affected(),
            commitments_wiped: commitments.rows_affected(),
            raw_audio_bytes_wiped: 0,
        })
    }
}
