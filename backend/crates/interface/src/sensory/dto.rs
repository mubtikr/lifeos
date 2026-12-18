//! Wire DTOs for the Ambient Sensory Bus (TASK-505A; utoipa `ToSchema`).

use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::sensory::ports::{
    CommitmentRecord, IngestUtterance, MuteSchedule, SensoryDevice, SensoryPreferences,
    SensoryProposalRecord,
};
use lifeos_application::sensory::service::{
    BriefView, IngestOutcome, PrivacyActionOutcome, SensoryDashboard,
};
use lifeos_domain::sensory::{ClockWindow, SanctuaryPolicy};
use serde::{Deserialize, Serialize};
use serde_json::Value;
use utoipa::ToSchema;
use uuid::Uuid;

/// One per-device mute schedule.
#[derive(Debug, Clone, Serialize, Deserialize, ToSchema)]
pub struct MuteScheduleDto {
    /// Human label ("Work", "Sleep").
    #[serde(default)]
    pub label: String,
    /// Inclusive local start minute (`0..1440`).
    pub start_minute: u16,
    /// Exclusive local end minute (`0..1440`).
    pub end_minute: u16,
    /// Weekday numbers (`0=Sunday..6=Saturday`); empty means every day.
    #[serde(default)]
    pub days: Vec<u8>,
}

impl From<&MuteSchedule> for MuteScheduleDto {
    fn from(value: &MuteSchedule) -> Self {
        Self {
            label: value.label.clone(),
            start_minute: value.start_minute,
            end_minute: value.end_minute,
            days: value.days.clone(),
        }
    }
}

impl From<&MuteScheduleDto> for MuteSchedule {
    fn from(value: &MuteScheduleDto) -> Self {
        Self {
            label: value.label.trim().to_owned(),
            start_minute: value.start_minute,
            end_minute: value.end_minute,
            days: value.days.clone(),
        }
    }
}

/// A registered sensory node (mic, glasses or Mac ScreenCaptureKit).
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct SensoryDeviceDto {
    /// Device id.
    pub id: Uuid,
    /// Display name.
    pub device_name: String,
    /// `mic|glasses|mac_screencapture`.
    pub modality: String,
    /// Per-device mute schedules.
    pub mute_schedules: Vec<MuteScheduleDto>,
    /// `listening|paused|sanctuary_muted|offline`.
    pub status: String,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
}

impl From<&SensoryDevice> for SensoryDeviceDto {
    fn from(value: &SensoryDevice) -> Self {
        Self {
            id: value.id,
            device_name: value.device_name.clone(),
            modality: value.modality.clone(),
            mute_schedules: value
                .mute_schedules
                .iter()
                .map(MuteScheduleDto::from)
                .collect(),
            status: value.status.clone(),
            created_at: value.created_at,
            updated_at: value.updated_at,
        }
    }
}

/// `POST /api/v1/sensory/devices` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct RegisterDeviceRequest {
    /// Display name.
    pub device_name: String,
    /// `mic|glasses|mac_screencapture`.
    pub modality: String,
    /// Optional mute schedules.
    #[serde(default)]
    pub mute_schedules: Vec<MuteScheduleDto>,
}

/// `PATCH /api/v1/sensory/devices/{id}` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpdateDeviceRequest {
    /// Optional new name.
    #[serde(default)]
    pub device_name: Option<String>,
    /// Optional replacement mute schedules.
    #[serde(default)]
    pub mute_schedules: Option<Vec<MuteScheduleDto>>,
    /// Optional explicit status.
    #[serde(default)]
    pub status: Option<String>,
}

/// Daily local-time mute window.
#[derive(Debug, Clone, Copy, Serialize, Deserialize, ToSchema)]
pub struct ClockWindowDto {
    /// Inclusive start minute.
    pub start_minute: u16,
    /// Exclusive end minute.
    pub end_minute: u16,
}

impl From<&ClockWindow> for ClockWindowDto {
    fn from(value: &ClockWindow) -> Self {
        Self {
            start_minute: value.start_minute,
            end_minute: value.end_minute,
        }
    }
}

impl From<&ClockWindowDto> for ClockWindow {
    fn from(value: &ClockWindowDto) -> Self {
        Self {
            start_minute: value.start_minute,
            end_minute: value.end_minute,
        }
    }
}

/// Sanctuary Privacy Engine policy.
#[derive(Debug, Clone, Serialize, Deserialize, ToSchema)]
pub struct SanctuaryPolicyDto {
    /// Local UTC offset in minutes (e.g. `120` for Cairo).
    #[serde(default = "default_offset")]
    pub utc_offset_minutes: i32,
    /// Five daily prayer mute windows.
    #[serde(default)]
    pub prayer_windows: Vec<ClockWindowDto>,
    /// Optional sleep-hours window.
    #[serde(default)]
    pub sleep_window: Option<ClockWindowDto>,
    /// Private room names.
    #[serde(default)]
    pub private_rooms: Vec<String>,
}

const fn default_offset() -> i32 {
    120
}

impl Default for SanctuaryPolicyDto {
    fn default() -> Self {
        Self {
            utc_offset_minutes: default_offset(),
            prayer_windows: Vec::new(),
            sleep_window: None,
            private_rooms: Vec::new(),
        }
    }
}

impl From<&SanctuaryPolicy> for SanctuaryPolicyDto {
    fn from(value: &SanctuaryPolicy) -> Self {
        Self {
            utc_offset_minutes: value.utc_offset_minutes,
            prayer_windows: value
                .prayer_windows
                .iter()
                .map(ClockWindowDto::from)
                .collect(),
            sleep_window: value.sleep_window.as_ref().map(ClockWindowDto::from),
            private_rooms: value.private_rooms.clone(),
        }
    }
}

impl From<&SanctuaryPolicyDto> for SanctuaryPolicy {
    fn from(value: &SanctuaryPolicyDto) -> Self {
        Self {
            utc_offset_minutes: value.utc_offset_minutes,
            prayer_windows: value.prayer_windows.iter().map(ClockWindow::from).collect(),
            sleep_window: value.sleep_window.as_ref().map(ClockWindow::from),
            private_rooms: value.private_rooms.clone(),
        }
    }
}

/// Stored sensory preferences.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct SensoryPreferencesDto {
    /// Global Pause Listening flag.
    pub listening_paused: bool,
    /// Retention badge mode (always `zero_raw_audio`).
    pub retention_mode: String,
    /// Sanctuary policy.
    pub policy: SanctuaryPolicyDto,
}

impl From<&SensoryPreferences> for SensoryPreferencesDto {
    fn from(value: &SensoryPreferences) -> Self {
        Self {
            listening_paused: value.listening_paused,
            retention_mode: value.retention_mode.clone(),
            policy: SanctuaryPolicyDto::from(&value.policy),
        }
    }
}

/// `PUT /api/v1/sensory/preferences` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpdatePreferencesRequest {
    /// Replacement sanctuary policy.
    pub policy: SanctuaryPolicyDto,
}

/// Dashboard response (Sensory Nodes panel + kill-switch pill).
#[derive(Debug, Serialize, ToSchema)]
pub struct SensoryDashboardDto {
    /// Tenant devices.
    pub devices: Vec<SensoryDeviceDto>,
    /// Preferences.
    pub preferences: SensoryPreferencesDto,
    /// Active sanctuary zone when muted.
    pub active_sanctuary_reason: Option<String>,
    /// True when a live mic/glasses node streams.
    pub streaming: bool,
    /// Retention badge mode.
    pub retention_mode: String,
}

impl From<&SensoryDashboard> for SensoryDashboardDto {
    fn from(value: &SensoryDashboard) -> Self {
        Self {
            devices: value.devices.iter().map(SensoryDeviceDto::from).collect(),
            preferences: SensoryPreferencesDto::from(&value.preferences),
            active_sanctuary_reason: value.active_sanctuary_reason.clone(),
            streaming: value.streaming,
            retention_mode: value.retention_mode.clone(),
        }
    }
}

/// One Schema #5 utterance in an ingest request.
#[derive(Debug, Clone, Deserialize, ToSchema)]
pub struct IngestUtteranceDto {
    /// Per-utterance sequence id.
    pub sequence_id: String,
    /// Bilingual transcript text.
    pub text: String,
    /// Speaker role or diarized id.
    #[serde(default)]
    pub speaker_role_or_id: Option<String>,
    /// Source modality reported by Schema #5.
    #[serde(default)]
    pub source_modality: Option<String>,
    /// Active meeting title reported by Schema #5.
    #[serde(default)]
    pub active_meeting_title: Option<String>,
    /// Client-side prayer/private-zone flag.
    #[serde(default)]
    pub prayer_or_private_zone: Option<bool>,
    /// Visual scene tags.
    #[serde(default)]
    pub visual_scene_tags: Vec<String>,
    /// Urgency hint.
    #[serde(default)]
    pub live_whisper_urgency: Option<u8>,
    /// Capture timestamp.
    #[serde(default)]
    pub captured_at: Option<DateTime<Utc>>,
}

impl From<&IngestUtteranceDto> for IngestUtterance {
    fn from(value: &IngestUtteranceDto) -> Self {
        Self {
            sequence_id: value.sequence_id.clone(),
            text: value.text.clone(),
            speaker_role_or_id: value.speaker_role_or_id.clone(),
            source_modality: value.source_modality.clone(),
            active_meeting_title: value.active_meeting_title.clone(),
            prayer_or_private_zone: value.prayer_or_private_zone,
            visual_scene_tags: value.visual_scene_tags.clone(),
            live_whisper_urgency: value.live_whisper_urgency,
            captured_at: value.captured_at,
        }
    }
}

/// `POST /api/v1/sensory/ingest` body (chunked Opus REST ingest).
#[derive(Debug, Clone, Deserialize, ToSchema)]
pub struct IngestRequest {
    /// Target sensory node id.
    pub device_id: Uuid,
    /// Idempotent sequence id.
    pub sequence_id: String,
    /// Optional room name for private-room muting.
    #[serde(default)]
    pub room: Option<String>,
    /// Optional meeting title.
    #[serde(default)]
    pub meeting_title: Option<String>,
    /// Transcript utterances.
    #[serde(default)]
    pub utterances: Vec<IngestUtteranceDto>,
    /// Ephemeral base64-encoded audio chunks (purged post-distillation).
    #[serde(default)]
    pub audio_chunks_base64: Vec<String>,
}

/// Ingest response.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct IngestOutcomeDto {
    /// True when this sequence id was already processed.
    pub duplicate: bool,
    /// Outcome status.
    pub status: String,
    /// Utterances kept for memory.
    pub kept_utterances: u32,
    /// Utterances dropped in RAM.
    pub dropped_in_ram: u32,
    /// System 2 tokens spent.
    pub system2_tokens_spent: u32,
    /// Created commitment ids.
    pub commitment_ids: Vec<Uuid>,
    /// Created proposal ids.
    pub proposal_ids: Vec<Uuid>,
    /// Ambient session id.
    pub session_id: Option<Uuid>,
    /// Meeting transcript id.
    pub transcript_id: Option<Uuid>,
    /// Raw audio bytes wiped.
    pub raw_audio_bytes_wiped: u64,
    /// Purge instant.
    pub raw_audio_purged_at: DateTime<Utc>,
    /// Whether listening is paused.
    pub listening_paused: bool,
    /// Voice command handled, when any.
    pub voice_command: Option<String>,
}

impl From<IngestOutcome> for IngestOutcomeDto {
    fn from(value: IngestOutcome) -> Self {
        Self {
            duplicate: value.duplicate,
            status: value.status,
            kept_utterances: value.kept_utterances,
            dropped_in_ram: value.dropped_in_ram,
            system2_tokens_spent: value.system2_tokens_spent,
            commitment_ids: value.commitment_ids,
            proposal_ids: value.proposal_ids,
            session_id: value.session_id,
            transcript_id: value.transcript_id,
            raw_audio_bytes_wiped: value.raw_audio_bytes_wiped,
            raw_audio_purged_at: value.raw_audio_purged_at,
            listening_paused: value.listening_paused,
            voice_command: value.voice_command,
        }
    }
}

/// Purge counts returned by privacy actions.
#[derive(Debug, Clone, Serialize, Deserialize, ToSchema)]
pub struct PurgeCountsDto {
    /// Ingest events wiped.
    pub events_wiped: u64,
    /// Transcripts wiped.
    pub transcripts_wiped: u64,
    /// Memory facts wiped.
    pub facts_wiped: u64,
    /// Commitments wiped.
    pub commitments_wiped: u64,
    /// Raw audio bytes wiped.
    pub raw_audio_bytes_wiped: u64,
}

/// Result of Pause Listening / Forget Last 5 Min.
#[derive(Debug, Serialize, ToSchema)]
pub struct PrivacyActionDto {
    /// Whether listening is paused.
    pub listening_paused: bool,
    /// Purge counts.
    pub purge: PurgeCountsDto,
    /// Action status.
    pub status: String,
}

impl From<PrivacyActionOutcome> for PrivacyActionDto {
    fn from(value: PrivacyActionOutcome) -> Self {
        Self {
            listening_paused: value.listening_paused,
            purge: PurgeCountsDto {
                events_wiped: value.purge.events_wiped,
                transcripts_wiped: value.purge.transcripts_wiped,
                facts_wiped: value.purge.facts_wiped,
                commitments_wiped: value.purge.commitments_wiped,
                raw_audio_bytes_wiped: value.purge.raw_audio_bytes_wiped,
            },
            status: value.status,
        }
    }
}

/// One sensory triage proposal.
#[derive(Debug, Serialize, ToSchema)]
pub struct SensoryProposalDto {
    /// Proposal id.
    pub id: Uuid,
    /// Commitment id.
    pub commitment_id: Option<Uuid>,
    /// Level 1 calendar proposal id.
    pub calendar_proposal_id: Option<Uuid>,
    /// `commitment_by_me|commitment_to_me`.
    pub kind: String,
    /// `pending|approved|dismissed`.
    pub status: String,
    /// Person name.
    pub person_name: Option<String>,
    /// Title.
    pub title: String,
    /// Triage payload.
    #[schema(value_type = Object)]
    pub payload: Value,
    /// External task id after approval.
    pub external_task_id: Option<String>,
    /// Approval instant.
    pub approved_at: Option<DateTime<Utc>>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

impl From<&SensoryProposalRecord> for SensoryProposalDto {
    fn from(value: &SensoryProposalRecord) -> Self {
        Self {
            id: value.id,
            commitment_id: value.commitment_id,
            calendar_proposal_id: value.calendar_proposal_id,
            kind: value.kind.clone(),
            status: value.status.clone(),
            person_name: value.person_name.clone(),
            title: value.title.clone(),
            payload: value.payload.clone(),
            external_task_id: value.external_task_id.clone(),
            approved_at: value.approved_at,
            created_at: value.created_at,
        }
    }
}

/// One commitment (owed by me / waiting for).
#[derive(Debug, Serialize, ToSchema)]
pub struct CommitmentDto {
    /// Commitment id.
    pub id: Uuid,
    /// Related person id.
    pub relationship_id: Option<Uuid>,
    /// Person name.
    pub person_name: Option<String>,
    /// `owed_by_me|waiting_for`.
    pub direction: String,
    /// Promise description.
    pub description: String,
    /// Due date.
    pub due_date: Option<NaiveDate>,
    /// Lifecycle status.
    pub status: String,
    /// Linked task id after approval.
    pub linked_task_id: Option<Uuid>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

impl From<&CommitmentRecord> for CommitmentDto {
    fn from(value: &CommitmentRecord) -> Self {
        Self {
            id: value.id,
            relationship_id: value.relationship_id,
            person_name: value.person_name.clone(),
            direction: value.direction.clone(),
            description: value.description.clone(),
            due_date: value.due_date,
            status: value.status.clone(),
            linked_task_id: value.linked_task_id,
            created_at: value.created_at,
        }
    }
}

/// Three-line HUD brief for a person.
#[derive(Debug, Serialize, ToSchema)]
pub struct BriefDto {
    /// Person id.
    pub person_id: Uuid,
    /// Person name.
    pub person_name: String,
    /// Relationship ring.
    pub role: String,
    /// Human role label.
    pub role_label: String,
    /// Last conversation summary.
    pub last_conversation: Option<String>,
    /// Last contact instant.
    pub last_contact_at: Option<DateTime<Utc>>,
    /// Open promises both directions.
    pub open_promises: Vec<CommitmentDto>,
    /// Recent facts.
    pub recent_facts: Vec<String>,
    /// Three HUD lines.
    pub brief_lines: Vec<String>,
}

impl From<BriefView> for BriefDto {
    fn from(value: BriefView) -> Self {
        Self {
            person_id: value.person_id,
            person_name: value.person_name,
            role: value.role,
            role_label: value.role_label,
            last_conversation: value.last_conversation,
            last_contact_at: value.last_contact_at,
            open_promises: value
                .open_promises
                .iter()
                .map(CommitmentDto::from)
                .collect(),
            recent_facts: value.recent_facts,
            brief_lines: value.brief_lines,
        }
    }
}

/// `POST /api/v1/sensory/livekit/token` body.
#[derive(Debug, Default, Deserialize, ToSchema)]
pub struct LiveKitTokenRequest {
    /// Optional room override.
    #[serde(default)]
    pub room: Option<String>,
    /// Optional device id.
    #[serde(default)]
    pub device_id: Option<Uuid>,
}

/// Issued LiveKit room token.
#[derive(Debug, Serialize, ToSchema)]
pub struct LiveKitTokenDto {
    /// LiveKit websocket URL.
    pub url: String,
    /// Room name.
    pub room: String,
    /// HS256 room token.
    pub token: String,
    /// Expiry instant.
    pub expires_at: DateTime<Utc>,
}

/// `POST /api/v1/sensory/relationships/{id}/voiceprint` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct SpeakerProfileRequest {
    /// Base64 encrypted voiceprint bytes (encrypted locally before upload).
    pub encrypted_voiceprint_base64: String,
    /// Explicit opt-in consent.
    pub opt_in: bool,
}

/// Voiceprint enrollment response.
#[derive(Debug, Serialize, ToSchema)]
pub struct SpeakerProfileResponse {
    /// Speaker profile id.
    pub speaker_profile_id: Uuid,
    /// Always true when stored.
    pub local_only: bool,
}
