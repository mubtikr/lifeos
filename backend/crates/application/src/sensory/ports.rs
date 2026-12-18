//! Sensory use-case ports (Doc 06 §2.2): persistence, ephemeral raw-audio
//! buffer, clock and event publishing.

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::sensory::{SanctuaryPolicy, SensoryError};
use serde::{Deserialize, Serialize};
use serde_json::Value;
use uuid::Uuid;

/// One sensory device node (`sensory_devices`).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct SensoryDevice {
    /// Device id.
    pub id: Uuid,
    /// Display name (e.g. "Living Room Mic").
    pub device_name: String,
    /// Node modality (`mic|glasses|mac_screencapture`).
    pub modality: String,
    /// Per-device mute schedules.
    pub mute_schedules: Vec<MuteSchedule>,
    /// Live status (`listening|paused|sanctuary_muted|offline`).
    pub status: String,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
}

/// A mute schedule entry stored in `sensory_devices.mute_schedules`.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(default)]
pub struct MuteSchedule {
    /// Human label ("Work", "Sleep").
    pub label: String,
    /// Inclusive local start minute.
    pub start_minute: u16,
    /// Exclusive local end minute.
    pub end_minute: u16,
    /// Weekday numbers (`0=Sunday..6=Saturday`); empty means every day.
    pub days: Vec<u8>,
}

/// Stored sensory preferences.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(default)]
pub struct SensoryPreferences {
    /// Global Pause Listening flag.
    pub listening_paused: bool,
    /// Retention badge mode (always `zero_raw_audio`).
    pub retention_mode: String,
    /// Sanctuary policy windows/private rooms.
    pub policy: SanctuaryPolicy,
}

impl Default for SensoryPreferences {
    fn default() -> Self {
        Self {
            listening_paused: false,
            retention_mode: "zero_raw_audio".to_owned(),
            policy: SanctuaryPolicy::default(),
        }
    }
}

/// A single ingested transcript utterance.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct IngestUtterance {
    /// Per-utterance sequence id (idempotent).
    pub sequence_id: String,
    /// Bilingual transcript text.
    pub text: String,
    /// Speaker role or diarized id.
    pub speaker_role_or_id: Option<String>,
    /// Source modality reported by Schema #5.
    pub source_modality: Option<String>,
    /// Active meeting title reported by Schema #5.
    pub active_meeting_title: Option<String>,
    /// Client-side prayer/private-zone flag.
    pub prayer_or_private_zone: Option<bool>,
    /// Visual scene tags reported by Schema #5.
    pub visual_scene_tags: Vec<String>,
    /// Urgency hint reported by the edge worker.
    pub live_whisper_urgency: Option<u8>,
    /// Capture timestamp reported by the edge worker.
    pub captured_at: Option<DateTime<Utc>>,
}

/// Persisted ingest event header for idempotency and purge audits.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct IngestEventRecord {
    /// Event id.
    pub id: Uuid,
    /// Client sequence id.
    pub sequence_id: String,
    /// `buffered|distilled|dropped_in_ram|forgotten`.
    pub status: String,
    /// Persisted outcome summary for duplicate retries.
    pub summary: Value,
    /// Raw audio byte count received.
    pub raw_audio_bytes: i64,
    /// Instant raw audio was purged.
    pub raw_audio_purged_at: Option<DateTime<Utc>>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

/// New ingest event row before persistence.
#[derive(Debug, Clone)]
pub struct NewIngestEvent {
    /// Client sequence id.
    pub sequence_id: String,
    /// Sanitized/kept utterance payload.
    pub utterances: Value,
    /// Initial status.
    pub status: String,
    /// Raw audio byte count.
    pub raw_audio_bytes: i64,
    /// Creation instant (service clock).
    pub created_at: DateTime<Utc>,
}

/// Relationship row used by distillation and the 3-line brief.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct RelationshipRecord {
    /// Relationship id.
    pub id: Uuid,
    /// Person display name.
    pub name: String,
    /// Ring (`household|close_kin|extended_kin|mentors|professional_network`).
    pub ring: String,
    /// Communication style/context note.
    pub communication_style: Option<String>,
    /// Last contact instant.
    pub last_contact_at: Option<DateTime<Utc>>,
}

/// One commitment row.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct CommitmentRecord {
    /// Commitment id.
    pub id: Uuid,
    /// Related person, when known.
    pub relationship_id: Option<Uuid>,
    /// Person display name (joined), when known.
    pub person_name: Option<String>,
    /// `owed_by_me|waiting_for`.
    pub direction: String,
    /// Promise description.
    pub description: String,
    /// Due date.
    pub due_date: Option<NaiveDate>,
    /// Lifecycle status (`proposed|open|done|dismissed`).
    pub status: String,
    /// Idempotent clickup/task link after approval.
    pub linked_task_id: Option<Uuid>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

/// New commitment insertion.
#[derive(Debug, Clone)]
pub struct NewCommitment {
    /// Related person.
    pub relationship_id: Option<Uuid>,
    /// Direction.
    pub direction: String,
    /// Description.
    pub description: String,
    /// Due date.
    pub due_date: Option<NaiveDate>,
    /// Initial status.
    pub status: String,
    /// Source ambient session id.
    pub source_session_id: Option<Uuid>,
    /// Creation instant (service clock).
    pub created_at: DateTime<Utc>,
}

/// A sensory triage proposal.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct SensoryProposalRecord {
    /// Proposal id.
    pub id: Uuid,
    /// Commitment id.
    pub commitment_id: Option<Uuid>,
    /// Calendar proposal id (Level 1 proposal card).
    pub calendar_proposal_id: Option<Uuid>,
    /// `commitment_by_me|commitment_to_me`.
    pub kind: String,
    /// `pending|approved|dismissed`.
    pub status: String,
    /// Person name.
    pub person_name: Option<String>,
    /// Proposal title.
    pub title: String,
    /// Triage payload (ClickUp task draft, calendar slot, direction).
    pub payload: Value,
    /// External task id after approval.
    pub external_task_id: Option<String>,
    /// Approval instant.
    pub approved_at: Option<DateTime<Utc>>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

/// New proposal insertion.
#[derive(Debug, Clone)]
pub struct NewSensoryProposal {
    /// Commitment id.
    pub commitment_id: Option<Uuid>,
    /// Calendar proposal id.
    pub calendar_proposal_id: Option<Uuid>,
    /// Kind.
    pub kind: String,
    /// Status.
    pub status: String,
    /// Person name.
    pub person_name: Option<String>,
    /// Title.
    pub title: String,
    /// Payload.
    pub payload: Value,
    /// Creation instant (service clock).
    pub created_at: DateTime<Utc>,
}

/// New Level 1 calendar proposal row emitted by sensory distillation.
#[derive(Debug, Clone)]
pub struct NewCalendarProposal {
    /// Module source (`sensory`).
    pub source_module: String,
    /// Title.
    pub title: String,
    /// Proposed start.
    pub proposed_start: DateTime<Utc>,
    /// Proposed end.
    pub proposed_end: DateTime<Utc>,
    /// Rationale.
    pub rationale: String,
    /// Creation instant (service clock).
    pub created_at: DateTime<Utc>,
}

/// New memory fact insertion.
#[derive(Debug, Clone)]
pub struct NewMemoryFact {
    /// Fact text.
    pub fact_text: String,
    /// Importance (0..1).
    pub importance: f32,
    /// Source modality.
    pub source_modality: Option<String>,
    /// Source device id.
    pub source_device_id: Option<Uuid>,
    /// Participants.
    pub participants: Vec<String>,
    /// Instant raw media was purged.
    pub raw_media_purged_at: Option<DateTime<Utc>>,
    /// Valid-from instant.
    pub valid_from: DateTime<Utc>,
}

/// Brief data for `GET /api/v1/people/:id/brief`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BriefRecord {
    /// Relationship identity.
    pub relationship: RelationshipRecord,
    /// Latest interaction summary.
    pub last_interaction: Option<InteractionRecord>,
    /// Open commitments both directions.
    pub open_promises: Vec<CommitmentRecord>,
    /// Recent distilled facts mentioning the person.
    pub recent_facts: Vec<String>,
}

/// One interaction row.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct InteractionRecord {
    /// Interaction summary.
    pub summary: String,
    /// Occurred-at instant.
    pub occurred_at: DateTime<Utc>,
}

/// Counts returned by a Forget Last 5 Min purge.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct PurgeCounts {
    /// Uncommitted/ingested events wiped.
    pub events_wiped: u64,
    /// Transcripts deleted.
    pub transcripts_wiped: u64,
    /// Distilled facts deleted.
    pub facts_wiped: u64,
    /// Proposals/commitments deleted.
    pub commitments_wiped: u64,
    /// Raw audio bytes wiped from the ephemeral buffer.
    pub raw_audio_bytes_wiped: u64,
}

/// Persistence port for all sensory tables (tenanted by `user_id`).
#[async_trait]
pub trait SensoryStore: Send + Sync {
    /// Loads preferences (creates defaults lazily in adapters).
    async fn preferences(&self, user_id: Uuid) -> Result<SensoryPreferences, SensoryError>;
    /// Saves preferences.
    async fn save_preferences(
        &self,
        user_id: Uuid,
        prefs: &SensoryPreferences,
    ) -> Result<(), SensoryError>;
    /// Lists devices for a tenant.
    async fn list_devices(&self, user_id: Uuid) -> Result<Vec<SensoryDevice>, SensoryError>;
    /// Finds one device.
    async fn find_device(
        &self,
        user_id: Uuid,
        device_id: Uuid,
    ) -> Result<Option<SensoryDevice>, SensoryError>;
    /// Creates or updates a device.
    async fn upsert_device(
        &self,
        user_id: Uuid,
        device_id: Option<Uuid>,
        device_name: &str,
        modality: &str,
        mute_schedules: &[MuteSchedule],
        status: &str,
    ) -> Result<SensoryDevice, SensoryError>;
    /// Updates device fields (status/name/schedules). `None` leaves unchanged.
    async fn update_device(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        device_name: Option<&str>,
        mute_schedules: Option<&[MuteSchedule]>,
        status: Option<&str>,
    ) -> Result<Option<SensoryDevice>, SensoryError>;
    /// Updates status on all devices whose status is in `from_statuses`.
    async fn set_devices_status_from(
        &self,
        user_id: Uuid,
        from_statuses: &[&str],
        to_status: &str,
    ) -> Result<u64, SensoryError>;
    /// Idempotency lookup by `(user, device, sequence_id)`.
    async fn find_ingest(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        sequence_id: &str,
    ) -> Result<Option<IngestEventRecord>, SensoryError>;
    /// Creates an ingest event.
    async fn create_ingest(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        event: &NewIngestEvent,
    ) -> Result<IngestEventRecord, SensoryError>;
    /// Marks an ingest event finished and clears buffered utterances.
    async fn finish_ingest(
        &self,
        user_id: Uuid,
        event_id: Uuid,
        status: &str,
        summary: &Value,
        session_id: Option<Uuid>,
        purged_at: DateTime<Utc>,
    ) -> Result<(), SensoryError>;
    /// Creates an ambient session.
    async fn create_session(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        started_at: DateTime<Utc>,
    ) -> Result<Uuid, SensoryError>;
    /// Finishes an ambient session with purge timestamp.
    async fn finish_session(
        &self,
        user_id: Uuid,
        session_id: Uuid,
        ended_at: DateTime<Utc>,
        purged_at: DateTime<Utc>,
    ) -> Result<(), SensoryError>;
    /// Inserts a meeting transcript.
    async fn save_transcript(
        &self,
        user_id: Uuid,
        session_id: Uuid,
        summary: &Value,
        participants: &[String],
        created_at: DateTime<Utc>,
    ) -> Result<Uuid, SensoryError>;
    /// Gets or creates a relationship by normalized name/ring.
    async fn upsert_relationship(
        &self,
        user_id: Uuid,
        name: &str,
        ring: &str,
    ) -> Result<RelationshipRecord, SensoryError>;
    /// Adds a relationship interaction and updates last contact.
    async fn add_interaction(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
        interaction_type: &str,
        occurred_at: DateTime<Utc>,
        summary: &str,
    ) -> Result<(), SensoryError>;
    /// Inserts a commitment.
    async fn create_commitment(
        &self,
        user_id: Uuid,
        commitment: &NewCommitment,
    ) -> Result<CommitmentRecord, SensoryError>;
    /// Inserts a memory fact with `raw_media_purged_at`.
    async fn create_memory_fact(
        &self,
        user_id: Uuid,
        fact: &NewMemoryFact,
    ) -> Result<Uuid, SensoryError>;
    /// Inserts a Level 1 calendar proposal.
    async fn create_calendar_proposal(
        &self,
        user_id: Uuid,
        proposal: &NewCalendarProposal,
    ) -> Result<Uuid, SensoryError>;
    /// Inserts a sensory proposal.
    async fn create_proposal(
        &self,
        user_id: Uuid,
        proposal: &NewSensoryProposal,
    ) -> Result<SensoryProposalRecord, SensoryError>;
    /// Lists proposals optionally filtered by status.
    async fn list_proposals(
        &self,
        user_id: Uuid,
        status: Option<&str>,
    ) -> Result<Vec<SensoryProposalRecord>, SensoryError>;
    /// Loads one proposal.
    async fn find_proposal(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<Option<SensoryProposalRecord>, SensoryError>;
    /// Approves a pending proposal, its commitment and calendar proposal,
    /// creating a ClickUp task draft/link atomically.
    async fn approve_proposal(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
        approved_at: DateTime<Utc>,
    ) -> Result<SensoryProposalRecord, SensoryError>;
    /// Lists commitments for a tenant/person/direction.
    async fn list_commitments(
        &self,
        user_id: Uuid,
        relationship_id: Option<Uuid>,
        direction: Option<&str>,
    ) -> Result<Vec<CommitmentRecord>, SensoryError>;
    /// Loads the 3-line brief data for one relationship.
    async fn brief(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
    ) -> Result<Option<BriefRecord>, SensoryError>;
    /// Stores an opt-in encrypted voiceprint after consent.
    async fn save_speaker_profile(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
        encrypted_voiceprint: Vec<u8>,
        consent_at: DateTime<Utc>,
    ) -> Result<Uuid, SensoryError>;
    /// Purges ingest events/transcripts/facts/commitments in `[since, now]`.
    async fn purge_window(
        &self,
        user_id: Uuid,
        since: DateTime<Utc>,
        now: DateTime<Utc>,
    ) -> Result<PurgeCounts, SensoryError>;
}

/// Ephemeral raw-audio buffer (zero retention; always RAM-only).
#[async_trait]
pub trait RawAudioBuffer: Send + Sync {
    /// Stores chunk bytes keyed by `(user, device, sequence)`.
    async fn store(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        sequence_id: &str,
        chunks: &[Vec<u8>],
    ) -> usize;
    /// Wipes one sequence and returns bytes removed.
    async fn wipe_sequence(&self, user_id: Uuid, device_id: Uuid, sequence_id: &str) -> usize;
    /// Wipes all buffered audio for a user and returns bytes removed.
    async fn wipe_user(&self, user_id: Uuid) -> usize;
    /// Number of buffered bytes for a user (test/audit helper).
    async fn buffered_bytes(&self, user_id: Uuid) -> usize;
}

/// Injected wall clock.
pub trait SensoryClock: Send + Sync {
    /// Current UTC instant.
    fn now(&self) -> DateTime<Utc>;
}

/// System wall clock.
#[derive(Debug, Clone, Copy, Default)]
pub struct SystemSensoryClock;

impl SensoryClock for SystemSensoryClock {
    fn now(&self) -> DateTime<Utc> {
        Utc::now()
    }
}

/// Optional status-event sink (WS `sensory.status_changed`).
pub trait SensoryEventSink: Send + Sync {
    /// Publishes a status change payload.
    fn status_changed(&self, user_id: Uuid, device_id: Option<Uuid>, status: &str);
}

/// No-op event sink used in tests.
#[derive(Debug, Clone, Copy, Default)]
pub struct NoopSensoryEvents;

impl SensoryEventSink for NoopSensoryEvents {
    fn status_changed(&self, _user_id: Uuid, _device_id: Option<Uuid>, _status: &str) {}
}
