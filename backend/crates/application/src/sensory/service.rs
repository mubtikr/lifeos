//! Sensory ingestion, privacy sanctuary and System 2 distillation service
//! (TASK-505A; Doc 03 §5, Doc 04 §5).

use std::collections::BTreeSet;
use std::sync::Arc;

use chrono::{DateTime, Duration, Utc};
use lifeos_domain::sensory::{
    classify, commitment_title, extract_due_at, extract_person, forget_requested, pause_requested,
    Classification, CommitmentDirection, GatekeeperClass, SanctuaryPolicy, SensoryError,
};
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use uuid::Uuid;

use super::ports::{
    BriefRecord, CommitmentRecord, IngestEventRecord, IngestUtterance, MuteSchedule,
    NewCalendarProposal, NewCommitment, NewIngestEvent, NewMemoryFact, NewSensoryProposal,
    PurgeCounts, RawAudioBuffer, SensoryClock, SensoryDevice, SensoryEventSink, SensoryPreferences,
    SensoryProposalRecord, SensoryStore,
};

/// Device statuses accepted by the API.
pub const DEVICE_STATUSES: [&str; 4] = ["listening", "paused", "sanctuary_muted", "offline"];
/// Supported sensory node modalities.
pub const MODALITIES: [&str; 3] = ["mic", "glasses", "mac_screencapture"];
/// Window purged by Forget Last 5 Min and sanctuary halts.
pub const FORGET_WINDOW_MINUTES: i64 = 5;

/// Command to register a sensory node.
#[derive(Debug, Clone)]
pub struct RegisterDeviceCommand {
    /// Display name.
    pub device_name: String,
    /// Modality.
    pub modality: String,
    /// Mute schedules.
    pub mute_schedules: Vec<MuteSchedule>,
}

/// Command to update a sensory node.
#[derive(Debug, Clone)]
pub struct UpdateDeviceCommand {
    /// Target device id.
    pub device_id: Uuid,
    /// Optional new name.
    pub device_name: Option<String>,
    /// Optional new mute schedules.
    pub mute_schedules: Option<Vec<MuteSchedule>>,
    /// Optional status override.
    pub status: Option<String>,
}

/// Policy update command.
#[derive(Debug, Clone)]
pub struct PreferencesCommand {
    /// New sanctuary policy.
    pub policy: SanctuaryPolicy,
}

/// One ingest request.
#[derive(Debug, Clone)]
pub struct IngestCommand {
    /// Device id.
    pub device_id: Uuid,
    /// Idempotent sequence id.
    pub sequence_id: String,
    /// Optional room name for private-room muting.
    pub room: Option<String>,
    /// Optional meeting title.
    pub meeting_title: Option<String>,
    /// Transcript utterances (already decoded).
    pub utterances: Vec<IngestUtterance>,
    /// Optional ephemeral raw audio chunks (already base64-decoded).
    pub audio_chunks: Vec<Vec<u8>>,
}

/// Ingest response persisted for idempotent retries.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct IngestOutcome {
    /// True when this sequence id was already processed.
    pub duplicate: bool,
    /// `distilled|dropped_in_ram|voice_paused|voice_forgotten`.
    pub status: String,
    /// Utterances worth remembering.
    pub kept_utterances: u32,
    /// Utterances dropped in RAM (never reached System 2).
    pub dropped_in_ram: u32,
    /// System 2 tokens spent (0 for dropped/smalltalk and voice commands).
    pub system2_tokens_spent: u32,
    /// Commitment ids created.
    pub commitment_ids: Vec<Uuid>,
    /// Sensory proposal ids created.
    pub proposal_ids: Vec<Uuid>,
    /// Ambient session id.
    pub session_id: Option<Uuid>,
    /// Meeting transcript id.
    pub transcript_id: Option<Uuid>,
    /// Raw audio bytes wiped after distillation.
    pub raw_audio_bytes_wiped: u64,
    /// Purge instant.
    pub raw_audio_purged_at: DateTime<Utc>,
    /// Whether global listening is paused after this request.
    pub listening_paused: bool,
    /// Voice command handled, when any.
    pub voice_command: Option<String>,
}

/// Result of Pause Listening / Forget Last 5 Min actions.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct PrivacyActionOutcome {
    /// Whether listening is paused.
    pub listening_paused: bool,
    /// Purge counts.
    pub purge: PurgeCounts,
    /// Action label.
    pub status: String,
}

/// Dashboard state for the Sensory Nodes panel and kill-switch pill.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct SensoryDashboard {
    /// Devices.
    pub devices: Vec<SensoryDevice>,
    /// Preferences.
    pub preferences: SensoryPreferences,
    /// Active sanctuary zone label, when muted.
    pub active_sanctuary_reason: Option<String>,
    /// True when a live mic/glasses node is streaming.
    pub streaming: bool,
    /// Retention badge mode.
    pub retention_mode: String,
}

/// Structured 3-line HUD brief.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BriefView {
    /// Person id.
    pub person_id: Uuid,
    /// Person name.
    pub person_name: String,
    /// Relationship ring.
    pub role: String,
    /// Role label.
    pub role_label: String,
    /// Last conversation summary.
    pub last_conversation: Option<String>,
    /// Last conversation instant.
    pub last_contact_at: Option<DateTime<Utc>>,
    /// Open promises both directions.
    pub open_promises: Vec<CommitmentRecord>,
    /// Recent facts.
    pub recent_facts: Vec<String>,
    /// Three HUD lines (name/role, last conversation, open promises).
    pub brief_lines: Vec<String>,
}

/// Command to store an opt-in/encrypted local voiceprint.
#[derive(Debug, Clone)]
pub struct SpeakerProfileCommand {
    /// Relationship id.
    pub relationship_id: Uuid,
    /// Already-encrypted local voiceprint bytes.
    pub encrypted_voiceprint: Vec<u8>,
    /// Whether the user explicitly opted in.
    pub opt_in: bool,
}

/// Sensory use-case service.
pub struct SensoryService {
    store: Arc<dyn SensoryStore>,
    audio: Arc<dyn RawAudioBuffer>,
    clock: Arc<dyn SensoryClock>,
    events: Arc<dyn SensoryEventSink>,
}

impl SensoryService {
    /// Builds the service from its ports.
    #[must_use]
    pub fn new(
        store: Arc<dyn SensoryStore>,
        audio: Arc<dyn RawAudioBuffer>,
        clock: Arc<dyn SensoryClock>,
        events: Arc<dyn SensoryEventSink>,
    ) -> Self {
        Self {
            store,
            audio,
            clock,
            events,
        }
    }

    fn now(&self) -> DateTime<Utc> {
        self.clock.now()
    }

    /// Loads preferences.
    pub async fn preferences(&self, user_id: Uuid) -> Result<SensoryPreferences, SensoryError> {
        self.store.preferences(user_id).await
    }

    /// Replaces the sanctuary policy.
    pub async fn update_preferences(
        &self,
        user_id: Uuid,
        command: PreferencesCommand,
    ) -> Result<SensoryPreferences, SensoryError> {
        command.policy.validate()?;
        let mut prefs = self.store.preferences(user_id).await?;
        prefs.policy = command.policy;
        "zero_raw_audio".clone_into(&mut prefs.retention_mode);
        self.store.save_preferences(user_id, &prefs).await?;
        Ok(prefs)
    }

    /// Lists devices and current streaming/sanctuary state.
    pub async fn dashboard(&self, user_id: Uuid) -> Result<SensoryDashboard, SensoryError> {
        let prefs = self.store.preferences(user_id).await?;
        let devices = self.store.list_devices(user_id).await?;
        let reason = prefs.policy.active_reason(self.now(), None);
        let streaming = !prefs.listening_paused
            && reason.is_none()
            && devices.iter().any(|device| {
                matches!(device.modality.as_str(), "mic" | "glasses")
                    && device.status == "listening"
            });
        Ok(SensoryDashboard {
            devices,
            active_sanctuary_reason: reason.map(|value| value.as_str().to_owned()),
            streaming,
            retention_mode: prefs.retention_mode.clone(),
            preferences: prefs,
        })
    }

    /// Registers a new sensory node.
    pub async fn register_device(
        &self,
        user_id: Uuid,
        command: RegisterDeviceCommand,
    ) -> Result<SensoryDevice, SensoryError> {
        let name = command.device_name.trim();
        if name.is_empty() || name.chars().count() > 120 {
            return Err(SensoryError::Validation(
                "device_name must be 1..120 characters".to_owned(),
            ));
        }
        if !MODALITIES.contains(&command.modality.as_str()) {
            return Err(SensoryError::Validation(format!(
                "unknown modality '{}'",
                command.modality
            )));
        }
        for schedule in &command.mute_schedules {
            if schedule.start_minute >= 1440 || schedule.end_minute >= 1440 {
                return Err(SensoryError::Validation(
                    "mute schedule minutes must be within 0..1440".to_owned(),
                ));
            }
        }
        let prefs = self.store.preferences(user_id).await?;
        let status = if prefs.listening_paused {
            "paused"
        } else {
            match prefs.policy.active_reason(self.now(), None) {
                Some(reason) => reason.status(),
                None => "listening",
            }
        };
        let device = self
            .store
            .upsert_device(
                user_id,
                None,
                name,
                &command.modality,
                &command.mute_schedules,
                status,
            )
            .await?;
        self.events
            .status_changed(user_id, Some(device.id), &device.status);
        Ok(device)
    }

    /// Updates a sensory node (name, schedules or explicit status).
    pub async fn update_device(
        &self,
        user_id: Uuid,
        command: UpdateDeviceCommand,
    ) -> Result<SensoryDevice, SensoryError> {
        if let Some(status) = &command.status {
            if !DEVICE_STATUSES.contains(&status.as_str()) {
                return Err(SensoryError::Validation(format!(
                    "unknown device status '{status}'"
                )));
            }
        }
        if let Some(name) = &command.device_name {
            let trimmed = name.trim();
            if trimmed.is_empty() || trimmed.chars().count() > 120 {
                return Err(SensoryError::Validation(
                    "device_name must be 1..120 characters".to_owned(),
                ));
            }
        }
        if let Some(schedules) = &command.mute_schedules {
            for schedule in schedules {
                if schedule.start_minute >= 1440 || schedule.end_minute >= 1440 {
                    return Err(SensoryError::Validation(
                        "mute schedule minutes must be within 0..1440".to_owned(),
                    ));
                }
            }
        }
        let prefs = self.store.preferences(user_id).await?;
        let mut status = command.status.clone();
        if status.as_deref() == Some("listening") {
            if prefs.listening_paused {
                status = Some("paused".to_owned());
            } else if let Some(reason) = prefs.policy.active_reason(self.now(), None) {
                status = Some(reason.status().to_owned());
            }
        }
        let updated = self
            .store
            .update_device(
                user_id,
                command.device_id,
                command.device_name.as_deref(),
                command.mute_schedules.as_deref(),
                status.as_deref(),
            )
            .await?
            .ok_or_else(|| SensoryError::NotFound("sensory device".to_owned()))?;
        self.events
            .status_changed(user_id, Some(updated.id), &updated.status);
        Ok(updated)
    }

    /// Pause Listening: stops capture and wipes uncommitted buffers/audio.
    pub async fn pause_listening(
        &self,
        user_id: Uuid,
    ) -> Result<PrivacyActionOutcome, SensoryError> {
        let now = self.now();
        let mut prefs = self.store.preferences(user_id).await?;
        prefs.listening_paused = true;
        self.store.save_preferences(user_id, &prefs).await?;
        let since = now - Duration::minutes(FORGET_WINDOW_MINUTES);
        let mut purge = self.store.purge_window(user_id, since, now).await?;
        purge.raw_audio_bytes_wiped =
            u64::try_from(self.audio.wipe_user(user_id).await).unwrap_or(u64::MAX);
        let changed = self
            .store
            .set_devices_status_from(user_id, &["listening"], "paused")
            .await?;
        if changed > 0 {
            self.events.status_changed(user_id, None, "paused");
        }
        Ok(PrivacyActionOutcome {
            listening_paused: true,
            purge,
            status: "paused".to_owned(),
        })
    }

    /// Resume Listening: clears the pause flag when no sanctuary zone is active.
    pub async fn resume_listening(
        &self,
        user_id: Uuid,
    ) -> Result<PrivacyActionOutcome, SensoryError> {
        let now = self.now();
        let mut prefs = self.store.preferences(user_id).await?;
        let active = prefs.policy.active_reason(now, None);
        prefs.listening_paused = false;
        self.store.save_preferences(user_id, &prefs).await?;
        let next = active.map_or("listening", |reason| reason.status());
        self.store
            .set_devices_status_from(user_id, &["paused"], next)
            .await?;
        self.events.status_changed(user_id, None, next);
        Ok(PrivacyActionOutcome {
            listening_paused: false,
            purge: PurgeCounts::default(),
            status: next.to_owned(),
        })
    }

    /// Forget Last 5 Min purge.
    pub async fn forget_last_five_minutes(
        &self,
        user_id: Uuid,
    ) -> Result<PrivacyActionOutcome, SensoryError> {
        let now = self.now();
        let since = now - Duration::minutes(FORGET_WINDOW_MINUTES);
        let mut purge = self.store.purge_window(user_id, since, now).await?;
        purge.raw_audio_bytes_wiped =
            u64::try_from(self.audio.wipe_user(user_id).await).unwrap_or(u64::MAX);
        Ok(PrivacyActionOutcome {
            listening_paused: self.store.preferences(user_id).await?.listening_paused,
            purge,
            status: "forgotten".to_owned(),
        })
    }

    /// Ingests a batch of Schema #5 utterances with idempotency and privacy.
    #[allow(clippy::too_many_lines)]
    pub async fn ingest(
        &self,
        user_id: Uuid,
        command: IngestCommand,
    ) -> Result<IngestOutcome, SensoryError> {
        let now = self.now();
        let sequence_id = command.sequence_id.trim().to_owned();
        if sequence_id.is_empty() || sequence_id.chars().count() > 128 {
            return Err(SensoryError::Validation(
                "sequence_id must be 1..128 characters".to_owned(),
            ));
        }
        if command.utterances.is_empty() {
            return Err(SensoryError::Validation(
                "at least one utterance is required".to_owned(),
            ));
        }
        for utterance in &command.utterances {
            if utterance.sequence_id.trim().is_empty() {
                return Err(SensoryError::Validation(
                    "utterance sequence_id must not be blank".to_owned(),
                ));
            }
        }
        let prefs = self.store.preferences(user_id).await?;
        if prefs.listening_paused {
            return Err(SensoryError::ListeningPaused);
        }
        if let Some(reason) = prefs.policy.active_reason(now, command.room.as_deref()) {
            let since = now - Duration::minutes(FORGET_WINDOW_MINUTES);
            let _ = self.store.purge_window(user_id, since, now).await?;
            let _ = self.audio.wipe_user(user_id).await;
            let status = reason.status();
            let changed = self
                .store
                .set_devices_status_from(user_id, &["listening"], status)
                .await?;
            if changed > 0 {
                self.events.status_changed(user_id, None, status);
            }
            return Err(SensoryError::SanctuaryMuted(reason.as_str().to_owned()));
        }
        let device = self
            .store
            .find_device(user_id, command.device_id)
            .await?
            .ok_or_else(|| SensoryError::NotFound("sensory device".to_owned()))?;
        if device.status != "listening" {
            return Err(SensoryError::DeviceUnavailable(device.status.clone()));
        }
        let input_audio_bytes: u64 = command
            .audio_chunks
            .iter()
            .map(|chunk| chunk.len() as u64)
            .sum();
        if let Some(command_kind) = self
            .command_action(user_id, &command.utterances, now, input_audio_bytes)
            .await?
        {
            return Ok(command_kind);
        }
        if let Some(existing) = self
            .store
            .find_ingest(user_id, device.id, &sequence_id)
            .await?
        {
            let mut outcome = Self::outcome_from_existing(&existing, now);
            outcome.duplicate = true;
            return Ok(outcome);
        }
        let mut kept: Vec<(&IngestUtterance, Classification)> = Vec::new();
        let mut dropped = 0_u32;
        for utterance in &command.utterances {
            let classification = classify(&utterance.text);
            if classification.worth_remembering {
                kept.push((utterance, classification));
            } else {
                dropped += 1;
            }
        }
        if kept.is_empty() {
            let outcome = IngestOutcome {
                duplicate: false,
                status: "dropped_in_ram".to_owned(),
                kept_utterances: 0,
                dropped_in_ram: dropped,
                system2_tokens_spent: 0,
                commitment_ids: Vec::new(),
                proposal_ids: Vec::new(),
                session_id: None,
                transcript_id: None,
                raw_audio_bytes_wiped: input_audio_bytes,
                raw_audio_purged_at: now,
                listening_paused: false,
                voice_command: None,
            };
            let event = self
                .store
                .create_ingest(
                    user_id,
                    device.id,
                    &NewIngestEvent {
                        sequence_id: sequence_id.clone(),
                        utterances: json!([]),
                        status: "dropped_in_ram".to_owned(),
                        raw_audio_bytes: i64::try_from(input_audio_bytes).unwrap_or(i64::MAX),
                        created_at: now,
                    },
                )
                .await?;
            self.store
                .finish_ingest(
                    user_id,
                    event.id,
                    "dropped_in_ram",
                    &outcome_value(&outcome)?,
                    None,
                    now,
                )
                .await?;
            return Ok(outcome);
        }
        let raw_utterances: Vec<IngestUtterance> = kept
            .iter()
            .map(|(utterance, _)| (*utterance).clone())
            .collect();
        let event = self
            .store
            .create_ingest(
                user_id,
                device.id,
                &NewIngestEvent {
                    sequence_id: sequence_id.clone(),
                    utterances: serde_json::to_value(&raw_utterances)
                        .map_err(|error| SensoryError::Store(error.to_string()))?,
                    status: "buffered".to_owned(),
                    raw_audio_bytes: i64::try_from(input_audio_bytes).unwrap_or(i64::MAX),
                    created_at: now,
                },
            )
            .await?;
        let _stored = self
            .audio
            .store(user_id, device.id, &sequence_id, &command.audio_chunks)
            .await;
        let session_id = self.store.create_session(user_id, device.id, now).await?;
        let mut participants: BTreeSet<String> = BTreeSet::new();
        let mut commitment_ids = Vec::new();
        let mut proposal_ids = Vec::new();
        let mut decisions = Vec::new();
        let mut distilled_lines = Vec::new();
        let mut classes = Vec::new();
        let mut commitment_summaries = Vec::new();
        let due_offset = prefs.policy.utc_offset_minutes;
        for (utterance, classification) in &kept {
            let text = utterance.text.trim();
            distilled_lines.push(text.to_owned());
            classes.push(classification.class.as_str().to_owned());
            let person = extract_person(text);
            let ring = match classification.class {
                GatekeeperClass::FamilyMoment => "household",
                _ => "professional_network",
            };
            let relationship = match &person {
                Some(name) => {
                    participants.insert(name.clone());
                    Some(self.store.upsert_relationship(user_id, name, ring).await?)
                }
                None => None,
            };
            let source_modality = utterance
                .source_modality
                .clone()
                .unwrap_or_else(|| device.modality.clone());
            match classification.class {
                GatekeeperClass::CommitmentByMe | GatekeeperClass::CommitmentToMe => {
                    let direction = if classification.class == GatekeeperClass::CommitmentByMe {
                        CommitmentDirection::OwedByMe
                    } else {
                        CommitmentDirection::WaitingFor
                    };
                    let title = commitment_title(text);
                    let due_at = extract_due_at(text, now, due_offset);
                    let due_date = (due_at + Duration::minutes(i64::from(due_offset))).date_naive();
                    let commitment = self
                        .store
                        .create_commitment(
                            user_id,
                            &NewCommitment {
                                relationship_id: relationship.as_ref().map(|rel| rel.id),
                                direction: direction.as_str().to_owned(),
                                description: title.clone(),
                                due_date: Some(due_date),
                                status: "proposed".to_owned(),
                                source_session_id: Some(session_id),
                                created_at: now,
                            },
                        )
                        .await?;
                    let calendar_title = truncate_title(&format!("Follow up: {title}"));
                    let calendar_id = self
                        .store
                        .create_calendar_proposal(
                            user_id,
                            &NewCalendarProposal {
                                source_module: "sensory".to_owned(),
                                title: calendar_title.clone(),
                                proposed_start: due_at,
                                proposed_end: due_at + Duration::minutes(30),
                                rationale: person.as_ref().map_or_else(
                                    || "Promise captured by ambient sensory bus".to_owned(),
                                    |name| {
                                        format!(
                                            "Promise captured by ambient sensory bus with {name}"
                                        )
                                    },
                                ),
                                created_at: now,
                            },
                        )
                        .await?;
                    let clickup_task = json!({
                        "title": calendar_title,
                        "description": title,
                        "due_date": due_date.format("%Y-%m-%d").to_string(),
                        "priority": if classification.class == GatekeeperClass::CommitmentByMe { "high" } else { "normal" },
                        "connector": "clickup",
                        "action": "create_task"
                    });
                    let payload = json!({
                        "direction": direction.as_str(),
                        "person": person,
                        "commitment_id": commitment.id,
                        "due_date": due_date.format("%Y-%m-%d").to_string(),
                        "due_at": due_at,
                        "clickup_task": clickup_task,
                        "calendar_proposal": {
                            "id": calendar_id,
                            "title": calendar_title,
                            "proposed_start": due_at,
                            "proposed_end": due_at + Duration::minutes(30),
                        }
                    });
                    let proposal = self
                        .store
                        .create_proposal(
                            user_id,
                            &NewSensoryProposal {
                                commitment_id: Some(commitment.id),
                                calendar_proposal_id: Some(calendar_id),
                                kind: classification.class.as_str().to_owned(),
                                status: "pending".to_owned(),
                                person_name: person.clone(),
                                title: title.clone(),
                                payload,
                                created_at: now,
                            },
                        )
                        .await?;
                    commitment_ids.push(commitment.id);
                    proposal_ids.push(proposal.id);
                    commitment_summaries.push(json!({
                        "id": commitment.id,
                        "direction": direction.as_str(),
                        "description": title,
                        "person": person,
                        "due_date": due_date.format("%Y-%m-%d").to_string(),
                    }));
                    let fact_text = match &person {
                        Some(name) => {
                            format!("Promise {} with {name}: {title}", direction.as_str())
                        }
                        None => format!("Promise {}: {title}", direction.as_str()),
                    };
                    let _ = self
                        .store
                        .create_memory_fact(
                            user_id,
                            &NewMemoryFact {
                                fact_text,
                                importance: 0.85,
                                source_modality: Some(source_modality.clone()),
                                source_device_id: None,
                                participants: participants.iter().cloned().collect(),
                                raw_media_purged_at: Some(now),
                                valid_from: now,
                            },
                        )
                        .await?;
                    if let Some(rel) = &relationship {
                        self.store
                            .add_interaction(
                                user_id,
                                rel.id,
                                "sensory_commitment",
                                utterance.captured_at.unwrap_or(now),
                                &title,
                            )
                            .await?;
                    }
                }
                GatekeeperClass::MeetingDecision => {
                    decisions.push(text.to_owned());
                    let _ = self
                        .store
                        .create_memory_fact(
                            user_id,
                            &NewMemoryFact {
                                fact_text: text.to_owned(),
                                importance: 0.7,
                                source_modality: Some(source_modality.clone()),
                                source_device_id: None,
                                participants: participants.iter().cloned().collect(),
                                raw_media_purged_at: Some(now),
                                valid_from: now,
                            },
                        )
                        .await?;
                }
                GatekeeperClass::FamilyMoment
                | GatekeeperClass::IdeaSecondBrain
                | GatekeeperClass::PeopleInsight => {
                    let importance = match classification.class {
                        GatekeeperClass::IdeaSecondBrain => 0.5,
                        _ => 0.6,
                    };
                    let _ = self
                        .store
                        .create_memory_fact(
                            user_id,
                            &NewMemoryFact {
                                fact_text: text.to_owned(),
                                importance,
                                source_modality: Some(source_modality.clone()),
                                source_device_id: None,
                                participants: participants.iter().cloned().collect(),
                                raw_media_purged_at: Some(now),
                                valid_from: now,
                            },
                        )
                        .await?;
                    if let Some(rel) = &relationship {
                        self.store
                            .add_interaction(
                                user_id,
                                rel.id,
                                "sensory_note",
                                utterance.captured_at.unwrap_or(now),
                                text,
                            )
                            .await?;
                    }
                }
                GatekeeperClass::CasualSmalltalk | GatekeeperClass::NoiseIgnore => {}
            }
        }
        let raw_audio_bytes_wiped = u64::try_from(
            self.audio
                .wipe_sequence(user_id, device.id, &sequence_id)
                .await,
        )
        .unwrap_or(u64::MAX);
        let participants_vec: Vec<String> = participants.iter().cloned().collect();
        let transcript_id = self
            .store
            .save_transcript(
                user_id,
                session_id,
                &json!({
                    "meeting_title": command.meeting_title,
                    "utterances": distilled_lines,
                    "gatekeeper_classes": classes,
                    "decisions": decisions,
                    "commitments": commitment_summaries,
                }),
                &participants_vec,
                now,
            )
            .await?;
        self.store
            .finish_session(user_id, session_id, now, now)
            .await?;
        let outcome = IngestOutcome {
            duplicate: false,
            status: "distilled".to_owned(),
            kept_utterances: u32::try_from(kept.len()).unwrap_or(u32::MAX),
            dropped_in_ram: dropped,
            system2_tokens_spent: u32::try_from(kept.len()).unwrap_or(u32::MAX),
            commitment_ids,
            proposal_ids,
            session_id: Some(session_id),
            transcript_id: Some(transcript_id),
            raw_audio_bytes_wiped,
            raw_audio_purged_at: now,
            listening_paused: false,
            voice_command: None,
        };
        self.store
            .finish_ingest(
                user_id,
                event.id,
                "distilled",
                &outcome_value(&outcome)?,
                Some(session_id),
                now,
            )
            .await?;
        Ok(outcome)
    }

    async fn command_action(
        &self,
        user_id: Uuid,
        utterances: &[IngestUtterance],
        now: DateTime<Utc>,
        incoming_audio_bytes: u64,
    ) -> Result<Option<IngestOutcome>, SensoryError> {
        let mentions_pause = utterances
            .iter()
            .any(|utterance| pause_requested(&utterance.text));
        let mentions_forget = utterances
            .iter()
            .any(|utterance| forget_requested(&utterance.text));
        if !mentions_pause && !mentions_forget {
            return Ok(None);
        }
        let since = now - Duration::minutes(FORGET_WINDOW_MINUTES);
        let mut purge = self.store.purge_window(user_id, since, now).await?;
        purge.raw_audio_bytes_wiped = u64::try_from(self.audio.wipe_user(user_id).await)
            .unwrap_or(u64::MAX)
            + incoming_audio_bytes;
        let mut listening_paused = self.store.preferences(user_id).await?.listening_paused;
        if mentions_pause {
            let mut prefs = self.store.preferences(user_id).await?;
            prefs.listening_paused = true;
            self.store.save_preferences(user_id, &prefs).await?;
            listening_paused = true;
            self.store
                .set_devices_status_from(user_id, &["listening"], "paused")
                .await?;
            self.events.status_changed(user_id, None, "paused");
        }
        Ok(Some(IngestOutcome {
            duplicate: false,
            status: if mentions_pause {
                "voice_paused".to_owned()
            } else {
                "voice_forgotten".to_owned()
            },
            kept_utterances: 0,
            dropped_in_ram: 0,
            system2_tokens_spent: 0,
            commitment_ids: Vec::new(),
            proposal_ids: Vec::new(),
            session_id: None,
            transcript_id: None,
            raw_audio_bytes_wiped: purge.raw_audio_bytes_wiped,
            raw_audio_purged_at: now,
            listening_paused,
            voice_command: Some(if mentions_pause {
                "pause_listening".to_owned()
            } else {
                "forget_last_5_minutes".to_owned()
            }),
        }))
    }

    fn outcome_from_existing(existing: &IngestEventRecord, now: DateTime<Utc>) -> IngestOutcome {
        serde_json::from_value::<IngestOutcome>(existing.summary.clone()).unwrap_or(IngestOutcome {
            duplicate: true,
            status: existing.status.clone(),
            kept_utterances: 0,
            dropped_in_ram: 0,
            system2_tokens_spent: 0,
            commitment_ids: Vec::new(),
            proposal_ids: Vec::new(),
            session_id: None,
            transcript_id: None,
            raw_audio_bytes_wiped: 0,
            raw_audio_purged_at: existing.raw_audio_purged_at.unwrap_or(now),
            listening_paused: false,
            voice_command: None,
        })
    }

    /// Lists sensory proposals (optionally pending).
    pub async fn list_proposals(
        &self,
        user_id: Uuid,
        status: Option<&str>,
    ) -> Result<Vec<SensoryProposalRecord>, SensoryError> {
        self.store.list_proposals(user_id, status).await
    }

    /// Approves a pending proposal (ClickUp task draft + Calendar proposal).
    pub async fn approve_proposal(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<SensoryProposalRecord, SensoryError> {
        let proposal = self
            .store
            .find_proposal(user_id, proposal_id)
            .await?
            .ok_or_else(|| SensoryError::NotFound("sensory proposal".to_owned()))?;
        if proposal.status != "pending" {
            return Err(SensoryError::Validation(format!(
                "proposal is already {}",
                proposal.status
            )));
        }
        let approved = self
            .store
            .approve_proposal(user_id, proposal_id, self.now())
            .await?;
        self.events
            .status_changed(user_id, None, "proposal_approved");
        Ok(approved)
    }

    /// Lists commitments.
    pub async fn list_commitments(
        &self,
        user_id: Uuid,
        relationship_id: Option<Uuid>,
        direction: Option<&str>,
    ) -> Result<Vec<CommitmentRecord>, SensoryError> {
        self.store
            .list_commitments(user_id, relationship_id, direction)
            .await
    }

    /// Builds the 3-line HUD brief for one person.
    pub async fn brief(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
    ) -> Result<BriefView, SensoryError> {
        let record: BriefRecord = self
            .store
            .brief(user_id, relationship_id)
            .await?
            .ok_or_else(|| SensoryError::NotFound("person".to_owned()))?;
        Ok(build_brief_view(record))
    }

    /// Stores an opt-in encrypted voiceprint.
    pub async fn save_speaker_profile(
        &self,
        user_id: Uuid,
        command: SpeakerProfileCommand,
    ) -> Result<Uuid, SensoryError> {
        if !command.opt_in {
            return Err(SensoryError::Validation(
                "voiceprint enrollment requires explicit opt-in consent".to_owned(),
            ));
        }
        if command.encrypted_voiceprint.is_empty() {
            return Err(SensoryError::Validation(
                "encrypted_voiceprint must not be empty".to_owned(),
            ));
        }
        self.store
            .save_speaker_profile(
                user_id,
                command.relationship_id,
                command.encrypted_voiceprint,
                self.now(),
            )
            .await
    }
}

fn truncate_title(value: &str) -> String {
    let chars: Vec<char> = value.chars().collect();
    if chars.len() <= 120 {
        value.to_owned()
    } else {
        let mut short: String = chars.into_iter().take(117).collect();
        short.push('…');
        short
    }
}

fn outcome_value(outcome: &IngestOutcome) -> Result<Value, SensoryError> {
    serde_json::to_value(outcome).map_err(|error| SensoryError::Store(error.to_string()))
}

fn role_label(ring: &str) -> &'static str {
    match ring {
        "household" => "Household",
        "close_kin" => "Close family",
        "extended_kin" => "Extended family",
        "mentors" => "Mentor",
        _ => "Professional contact",
    }
}

fn build_brief_view(record: BriefRecord) -> BriefView {
    let name = record.relationship.name.clone();
    let role = record.relationship.ring.clone();
    let role_text = role_label(&role);
    let line1 = format!("{name} · {role_text}");
    let line2 = match &record.last_interaction {
        Some(interaction) => format!(
            "Last conversation ({}): {}",
            interaction.occurred_at.format("%Y-%m-%d"),
            interaction.summary
        ),
        None => "No recent conversation yet".to_owned(),
    };
    let owed: Vec<String> = record
        .open_promises
        .iter()
        .filter(|item| item.direction == "owed_by_me")
        .map(|item| item.description.clone())
        .collect();
    let waiting: Vec<String> = record
        .open_promises
        .iter()
        .filter(|item| item.direction == "waiting_for")
        .map(|item| item.description.clone())
        .collect();
    let line3 = if owed.is_empty() && waiting.is_empty() {
        "No open promises".to_owned()
    } else {
        let mut parts = Vec::new();
        if !owed.is_empty() {
            parts.push(format!("You owe: {}", owed.join("; ")));
        }
        if !waiting.is_empty() {
            parts.push(format!("Waiting for: {}", waiting.join("; ")));
        }
        parts.join(" · ")
    };
    BriefView {
        person_id: record.relationship.id,
        person_name: name,
        role_label: role_text.to_owned(),
        role,
        last_conversation: record
            .last_interaction
            .as_ref()
            .map(|item| item.summary.clone()),
        last_contact_at: record
            .last_interaction
            .as_ref()
            .map(|item| item.occurred_at)
            .or(record.relationship.last_contact_at),
        open_promises: record.open_promises,
        recent_facts: record.recent_facts,
        brief_lines: vec![line1, line2, line3],
    }
}
