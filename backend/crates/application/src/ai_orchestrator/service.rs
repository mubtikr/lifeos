//! Orchestrator service: the mandatory System 2 pipeline
//! **redact → quota gate → tool injection → gateway → card parse → ledger**
//! (TASK-404; Doc 04 §3.1, Doc 07 §5.4), plus the persisted coach session
//! pipeline of T-P2-01 (threads, messages, idempotency, context assembly).

use std::sync::Arc;

use chrono::{DateTime, Duration, NaiveDate, Utc};
use lifeos_domain::ai_orchestrator::cards::{CoachCard, CoachMessage};
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use lifeos_domain::ai_orchestrator::model::{
    validate_model, validate_model_for_tier, ModelTier, DEFAULT_SYSTEM2_MODEL,
};
use lifeos_domain::ai_orchestrator::quota::{
    bucket_exhausted, defer_needed, window_exhausted, QuotaCaps, QuotaPurpose, QuotaWindow,
    DEFER_THRESHOLD_PCT,
};
use lifeos_domain::ai_orchestrator::redaction::redact_prompt;
use lifeos_domain::identity::PillarKey;
use uuid::Uuid;

use super::briefing::{
    morning_briefing_prompt, week_start_for, weekly_review_prompt, BriefingRecord,
    DeferredWeeklyReview, WeeklyReviewOutcome, WeeklyReviewRecord, COACH_SYSTEM_PROMPT,
};
use super::coach::{
    render_coach_context, CoachCardEnricher, CoachContextReader, CoachMessagePage,
    CoachMessageRecord, CoachRepository, CoachRole, CoachThread, NewCoachMessage,
};
use super::ports::{
    QuotaLedger, System2Gateway, System2Message, System2Request, System2Response, ToolRegistry,
};

/// Maximum accepted coach message size in characters.
const MAX_MESSAGE_CHARS: usize = 16_000;
/// Maximum persisted `client_message_id` length.
const MAX_CLIENT_MESSAGE_ID_LEN: usize = 128;
/// Number of prior turns fed back into the LLM conversation.
const HISTORY_LIMIT: usize = 10;
/// Maximum derived thread title length.
const MAX_TITLE_CHARS: usize = 80;

/// Fallback retry hint when the ledger cannot estimate window release time.
pub const DEFAULT_DEFERRED_RETRY_SECONDS: i64 = 300;

/// One served Morning Briefing plus whether it came from the daily cache.
#[derive(Debug, Clone, PartialEq)]
pub struct BriefingView {
    /// The stored briefing row (freshly generated ones are already saved).
    pub record: BriefingRecord,
    /// True when an existing cached row was returned without an LLM call.
    pub cached: bool,
}

/// The three collaborators the orchestrator needs.
pub struct OrchestratorPorts {
    /// Outbound LiteLLM gateway.
    pub gateway: Arc<dyn System2Gateway>,
    /// Durable quota ledger.
    pub ledger: Arc<dyn QuotaLedger>,
    /// Pluggable tool registry.
    pub registry: Arc<dyn ToolRegistry>,
}

/// One interactive coach chat command (legacy non-persisted path).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct ChatCommand {
    /// Raw user message (redacted before any outbound call).
    pub message: String,
    /// Optional ZDR model override; defaults to `subq-savant-1.4-free`.
    pub model_override: Option<String>,
    /// Active goal pillar used to scope tool injection.
    pub goal_pillar: Option<String>,
}

/// One persisted coach chat command (`POST /ai/coach/messages`).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct CoachChatCommand {
    /// Raw user message (redacted before any outbound call).
    pub message: String,
    /// Optional ZDR model override; defaults to `subq-savant-1.4-free`.
    pub model_override: Option<String>,
    /// Active goal pillar used to scope tool injection.
    pub goal_pillar: Option<String>,
    /// Context pillar used for context assembly and prompt scoping.
    pub context_pillar: Option<String>,
    /// Existing thread id to continue; omitted creates a new thread.
    pub thread_id: Option<Uuid>,
    /// Client idempotency key; omitted generates one server-side.
    pub client_message_id: Option<String>,
}

/// Result of one persisted coach turn.
#[derive(Debug, Clone, PartialEq)]
pub struct CoachChatOutcome {
    /// Owning thread (refreshed after assistant persistence).
    pub thread: CoachThread,
    /// Persisted user turn.
    pub user_message: CoachMessageRecord,
    /// Persisted assistant turn.
    pub assistant_message: CoachMessageRecord,
    /// Assistant message text + cards.
    pub message: CoachMessage,
    /// Effective idempotency key.
    pub client_message_id: String,
}

/// Pre-flight state of a coach turn after validation, idempotency lookup,
/// quota gating, thread creation and user-message persistence.
#[derive(Clone)]
pub struct CoachTurnStart {
    /// Owning thread.
    pub thread: CoachThread,
    /// Persisted (or synthetic when no repository is wired) user turn.
    pub user_message: CoachMessageRecord,
    /// Redacted outbound request; `None` when an idempotent reply already
    /// exists and no gateway call is needed.
    pub request: Option<System2Request>,
    /// Selected model id.
    pub model: String,
    /// Effective idempotency key.
    pub client_message_id: String,
    /// Completed reply for an idempotent replay.
    pub existing: Option<CoachChatOutcome>,
    /// True when thread/user rows were actually persisted.
    pub persisted: bool,
}

/// One rolling-window quota snapshot.
#[derive(Debug, Clone, PartialEq)]
pub struct QuotaWindowSnapshot {
    /// Rolling window kind.
    pub window: QuotaWindow,
    /// Usage percentage (`0.0..=100.0+`).
    pub used_pct: f64,
    /// Derived tokens used against the cap.
    pub used_tokens: u64,
    /// Window token cap.
    pub cap_tokens: u64,
    /// Instant the oldest usage exits the window, when known.
    pub resets_at: Option<DateTime<Utc>>,
}

/// One reserved-bucket quota snapshot.
#[derive(Debug, Clone, PartialEq)]
pub struct QuotaBucketSnapshot {
    /// Purpose bucket.
    pub purpose: QuotaPurpose,
    /// Usage percentage of the monthly pool.
    pub used_pct: f64,
    /// Reserved share of the monthly pool (60/30/10).
    pub bucket_cap_pct: u8,
    /// Instant the monthly usage rolls out, when known.
    pub resets_at: Option<DateTime<Utc>>,
}

/// `GET /ai/quota` payload: rolling windows + reserved buckets.
#[derive(Debug, Clone, PartialEq)]
pub struct QuotaSnapshot {
    /// 5h / week / month windows.
    pub windows: Vec<QuotaWindowSnapshot>,
    /// Interactive / weekly review / escalation buckets.
    pub buckets: Vec<QuotaBucketSnapshot>,
    /// Weekly review deferral threshold.
    pub defer_threshold_pct: f64,
    /// Configured caps.
    pub caps: QuotaCaps,
}

/// System 2 use-case service shared by the HTTP routes and off-peak runtime.
pub struct OrchestratorService {
    ports: OrchestratorPorts,
    coach: Option<Arc<dyn CoachRepository>>,
    context: Option<Arc<dyn CoachContextReader>>,
    card_enricher: Option<Arc<dyn CoachCardEnricher>>,
}

impl OrchestratorService {
    /// Builds the service from its ports.
    #[must_use]
    pub const fn new(ports: OrchestratorPorts) -> Self {
        Self {
            ports,
            coach: None,
            context: None,
            card_enricher: None,
        }
    }

    /// Attaches the coach thread/message repository (T-P2-01).
    #[must_use]
    pub fn with_coach_repository(mut self, repository: Arc<dyn CoachRepository>) -> Self {
        self.coach = Some(repository);
        self
    }

    /// Attaches the coach context reader (T-P2-01 context assembly).
    #[must_use]
    pub fn with_context_reader(mut self, reader: Arc<dyn CoachContextReader>) -> Self {
        self.context = Some(reader);
        self
    }

    /// Attaches the stable-ID / live-status card enricher (T-P2-01 cards).
    #[must_use]
    pub fn with_card_enricher(mut self, enricher: Arc<dyn CoachCardEnricher>) -> Self {
        self.card_enricher = Some(enricher);
        self
    }

    /// Interactive coach chat (60% bucket; never deferred). Legacy stateless
    /// path kept for callers that do not persist threads.
    pub async fn chat(
        &self,
        user_id: Uuid,
        command: &ChatCommand,
    ) -> Result<CoachMessage, AiOrchestratorError> {
        let message = command.message.trim();
        if message.is_empty() {
            return Err(AiOrchestratorError::InvalidRequest(
                "message must not be empty".to_owned(),
            ));
        }
        let (model, tier) = Self::resolve_model(command.model_override.as_deref())?;
        self.ensure_interactive_quota(user_id).await?;
        let context_block = self
            .load_context_block(user_id, command.goal_pillar.as_deref())
            .await?;
        let request = self
            .build_redacted_request_with_history(
                user_id,
                &model,
                tier,
                QuotaPurpose::Interactive,
                COACH_SYSTEM_PROMPT,
                context_block.as_deref(),
                &[],
                message,
                command.goal_pillar.as_deref(),
            )
            .await?;
        let response = self.ports.gateway.complete(request).await?;
        let mut cards = response.cards;
        if let Some(enricher) = &self.card_enricher {
            prepare_cards_for_enrichment(&mut cards);
            enricher.enrich_cards(user_id, &mut cards).await?;
        }
        self.record_usage(
            user_id,
            QuotaPurpose::Interactive,
            &model,
            response.tokens_in,
            response.tokens_out,
        )
        .await?;
        Ok(CoachMessage {
            text: response.text,
            cards,
        })
    }

    /// Fast-tier Morning Briefing generator (interactive/ritual bucket),
    /// always calling the gateway without consulting the daily cache.
    /// Persisted coach turn: validates, enforces idempotency and quota,
    /// creates/reuses the thread, inserts the user message, and prepares the
    /// redacted outbound request. Call [`Self::complete_turn_request`] and
    /// [`Self::finish_coach_turn`] to run and persist the turn, or use
    /// [`Self::coach_chat`] for the one-shot non-streaming path.
    #[allow(clippy::too_many_lines)] // linear persisted-turn pipeline
    pub async fn begin_coach_turn(
        &self,
        user_id: Uuid,
        command: &CoachChatCommand,
    ) -> Result<CoachTurnStart, AiOrchestratorError> {
        let message = command.message.trim().to_owned();
        if message.is_empty() {
            return Err(AiOrchestratorError::InvalidRequest(
                "message must not be empty".to_owned(),
            ));
        }
        if message.chars().count() > MAX_MESSAGE_CHARS {
            return Err(AiOrchestratorError::InvalidRequest(format!(
                "message must be at most {MAX_MESSAGE_CHARS} characters"
            )));
        }
        let client_message_id = match command.client_message_id.as_deref().map(str::trim) {
            Some("") => {
                return Err(AiOrchestratorError::InvalidRequest(
                    "client_message_id must not be empty".to_owned(),
                ));
            }
            Some(id) if id.chars().count() > MAX_CLIENT_MESSAGE_ID_LEN => {
                return Err(AiOrchestratorError::InvalidRequest(format!(
                    "client_message_id must be at most {MAX_CLIENT_MESSAGE_ID_LEN} characters"
                )));
            }
            Some(id) => id.to_owned(),
            None => Uuid::new_v4().to_string(),
        };
        let (model, tier) = Self::resolve_model(command.model_override.as_deref())?;
        let context_pillar = normalize_pillar(command.context_pillar.as_deref())?;
        let goal_pillar = normalize_pillar_option(command.goal_pillar.as_deref())?;
        let effective_pillar = context_pillar.clone().or(goal_pillar.clone());

        // 1. Idempotency lookup first: a completed turn replays verbatim.
        let existing_turn = if let Some(repo) = &self.coach {
            repo.find_turn_by_client_message(user_id, &client_message_id)
                .await?
        } else {
            None
        };
        if let Some(turn) = &existing_turn {
            if let Some(assistant) = &turn.assistant_message {
                let mut assistant = assistant.clone();
                if let Some(enricher) = &self.card_enricher {
                    enricher.enrich_cards(user_id, &mut assistant.cards).await?;
                }
                let user_message = if let Some(user) = &turn.user_message {
                    user.clone()
                } else {
                    synthetic_message(
                        &turn.thread,
                        user_id,
                        CoachRole::User,
                        String::new(),
                        Some(client_message_id.clone()),
                    )
                };
                let message = CoachMessage {
                    text: assistant.content.clone(),
                    cards: assistant.cards.clone(),
                };
                return Ok(CoachTurnStart {
                    thread: turn.thread.clone(),
                    user_message: user_message.clone(),
                    request: None,
                    model,
                    client_message_id: client_message_id.clone(),
                    existing: Some(CoachChatOutcome {
                        thread: turn.thread.clone(),
                        user_message,
                        assistant_message: assistant,
                        message,
                        client_message_id,
                    }),
                    persisted: true,
                });
            }
        }

        // 2. Validate thread ownership before side effects.
        if existing_turn.is_none() {
            if let (Some(repo), Some(thread_id)) = (&self.coach, command.thread_id) {
                if repo.get_thread(user_id, thread_id).await?.is_none() {
                    return Err(AiOrchestratorError::NotFound(
                        "coach thread not found".to_owned(),
                    ));
                }
            }
        }

        // 3. Interactive quota gate (5-hour window + monthly reserved bucket).
        self.ensure_interactive_quota(user_id).await?;

        // 4. Reuse/create thread and persist the user turn.
        let (thread, user_message, persisted) = if let Some(turn) = existing_turn {
            let repo = self.coach.as_ref().ok_or_else(|| {
                AiOrchestratorError::Store("coach repository not configured".to_owned())
            })?;
            let user_message = if let Some(user) = turn.user_message {
                user
            } else {
                repo.insert_message(&NewCoachMessage {
                    thread_id: turn.thread.id,
                    user_id,
                    role: CoachRole::User,
                    content: message.clone(),
                    cards: Vec::new(),
                    client_message_id: Some(client_message_id.clone()),
                    tokens_in: 0,
                    tokens_out: 0,
                })
                .await?
            };
            (turn.thread, user_message, true)
        } else if let Some(repo) = &self.coach {
            let thread = if let Some(thread_id) = command.thread_id {
                repo.get_thread(user_id, thread_id).await?.ok_or_else(|| {
                    AiOrchestratorError::NotFound("coach thread not found".to_owned())
                })?
            } else {
                repo.create_thread(
                    user_id,
                    Some(derive_title(&message)),
                    context_pillar.clone(),
                )
                .await?
            };
            let user_message = repo
                .insert_message(&NewCoachMessage {
                    thread_id: thread.id,
                    user_id,
                    role: CoachRole::User,
                    content: message.clone(),
                    cards: Vec::new(),
                    client_message_id: Some(client_message_id.clone()),
                    tokens_in: 0,
                    tokens_out: 0,
                })
                .await?;
            (thread, user_message, true)
        } else {
            let now = Utc::now();
            let thread = CoachThread {
                id: Uuid::new_v4(),
                user_id,
                title: Some(derive_title(&message)),
                context_pillar: context_pillar.clone(),
                created_at: now,
                updated_at: now,
                last_message_at: None,
            };
            let user_message = synthetic_message(
                &thread,
                user_id,
                CoachRole::User,
                message.clone(),
                Some(client_message_id.clone()),
            );
            (thread, user_message, false)
        };

        // 5. Assemble context + recent history and build the redacted request.
        let effective_pillar = effective_pillar.or_else(|| thread.context_pillar.clone());
        let context_block = self
            .load_context_block(user_id, effective_pillar.as_deref())
            .await?;
        let history = if persisted {
            if let Some(repo) = &self.coach {
                repo.recent_messages(user_id, thread.id, HISTORY_LIMIT + 4)
                    .await?
            } else {
                Vec::new()
            }
        } else {
            Vec::new()
        };
        let history: Vec<&CoachMessageRecord> = history
            .iter()
            .filter(|entry| entry.id != user_message.id)
            .collect();
        let history_tail = if history.len() > HISTORY_LIMIT {
            &history[history.len() - HISTORY_LIMIT..]
        } else {
            &history[..]
        };
        let request = self
            .build_redacted_request_with_history(
                user_id,
                &model,
                tier,
                QuotaPurpose::Interactive,
                COACH_SYSTEM_PROMPT,
                context_block.as_deref(),
                history_tail,
                &message,
                goal_pillar.as_deref().or(effective_pillar.as_deref()),
            )
            .await?;
        Ok(CoachTurnStart {
            thread,
            user_message,
            request: Some(request),
            model,
            client_message_id,
            existing: None,
            persisted,
        })
    }

    /// Calls the outbound gateway for a prepared turn.
    pub async fn complete_turn_request(
        &self,
        start: &CoachTurnStart,
    ) -> Result<System2Response, AiOrchestratorError> {
        let request = start.request.clone().ok_or_else(|| {
            AiOrchestratorError::InvalidRequest("turn has no outbound request".to_owned())
        })?;
        self.ports.gateway.complete(request).await
    }

    /// Enriches cards, records quota usage, persists the assistant message
    /// (completion-only persistence) and returns the completed turn.
    pub async fn finish_coach_turn(
        &self,
        user_id: Uuid,
        start: CoachTurnStart,
        response: System2Response,
    ) -> Result<CoachChatOutcome, AiOrchestratorError> {
        let mut cards = response.cards;
        if let Some(enricher) = &self.card_enricher {
            prepare_cards_for_enrichment(&mut cards);
            enricher.enrich_cards(user_id, &mut cards).await?;
        }
        self.record_usage(
            user_id,
            QuotaPurpose::Interactive,
            &start.model,
            response.tokens_in,
            response.tokens_out,
        )
        .await?;
        let message = CoachMessage {
            text: response.text.clone(),
            cards: cards.clone(),
        };
        let (assistant_message, thread) = if start.persisted {
            let repo = self.coach.as_ref().ok_or_else(|| {
                AiOrchestratorError::Store("coach repository not configured".to_owned())
            })?;
            let assistant = repo
                .insert_message(&NewCoachMessage {
                    thread_id: start.thread.id,
                    user_id,
                    role: CoachRole::Assistant,
                    content: response.text,
                    cards,
                    client_message_id: Some(start.client_message_id.clone()),
                    tokens_in: response.tokens_in,
                    tokens_out: response.tokens_out,
                })
                .await?;
            let thread = repo
                .get_thread(user_id, start.thread.id)
                .await?
                .unwrap_or(start.thread);
            (assistant, thread)
        } else {
            let assistant = synthetic_message(
                &start.thread,
                user_id,
                CoachRole::Assistant,
                response.text,
                Some(start.client_message_id.clone()),
            );
            let mut assistant = assistant;
            assistant.cards = cards;
            assistant.tokens_in = response.tokens_in;
            assistant.tokens_out = response.tokens_out;
            (assistant, start.thread)
        };
        Ok(CoachChatOutcome {
            thread,
            user_message: start.user_message,
            assistant_message,
            message,
            client_message_id: start.client_message_id,
        })
    }

    /// One-shot persisted coach chat (non-streaming).
    pub async fn coach_chat(
        &self,
        user_id: Uuid,
        command: &CoachChatCommand,
    ) -> Result<CoachChatOutcome, AiOrchestratorError> {
        let start = self.begin_coach_turn(user_id, command).await?;
        if let Some(existing) = start.existing.clone() {
            return Ok(existing);
        }
        let response = self.complete_turn_request(&start).await?;
        self.finish_coach_turn(user_id, start, response).await
    }

    /// Lists this tenant's coach threads.
    pub async fn list_coach_threads(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<CoachThread>, AiOrchestratorError> {
        let repo = self.coach_repository()?;
        repo.list_threads(user_id).await
    }

    /// Creates an empty coach thread.
    pub async fn create_coach_thread(
        &self,
        user_id: Uuid,
        title: Option<String>,
        context_pillar: Option<String>,
    ) -> Result<CoachThread, AiOrchestratorError> {
        let repo = self.coach_repository()?;
        let title = title
            .as_deref()
            .map(str::trim)
            .filter(|value| !value.is_empty())
            .map(|value| {
                if value.chars().count() > MAX_TITLE_CHARS {
                    return Err(AiOrchestratorError::InvalidRequest(format!(
                        "title must be at most {MAX_TITLE_CHARS} characters"
                    )));
                }
                Ok(value.to_owned())
            })
            .transpose()?;
        let pillar = normalize_pillar_option(context_pillar.as_deref())?;
        repo.create_thread(user_id, title, pillar).await
    }

    /// Lists one cursor page of messages for an owned thread, refreshing card
    /// action statuses on read.
    pub async fn list_coach_messages(
        &self,
        user_id: Uuid,
        thread_id: Uuid,
        cursor: Option<&str>,
        limit: usize,
    ) -> Result<CoachMessagePage, AiOrchestratorError> {
        if limit == 0 || limit > 100 {
            return Err(AiOrchestratorError::InvalidRequest(
                "limit must be between 1 and 100".to_owned(),
            ));
        }
        let repo = self.coach_repository()?;
        let mut page = repo
            .list_messages(user_id, thread_id, cursor, limit)
            .await?
            .ok_or_else(|| AiOrchestratorError::NotFound("coach thread not found".to_owned()))?;
        if let Some(enricher) = &self.card_enricher {
            for message in &mut page.messages {
                if !message.cards.is_empty() {
                    enricher.enrich_cards(user_id, &mut message.cards).await?;
                }
            }
        }
        Ok(page)
    }

    /// Deletes an owned thread and cascades its messages; returns false when
    /// the thread does not exist for this tenant.
    pub async fn delete_coach_thread(
        &self,
        user_id: Uuid,
        thread_id: Uuid,
    ) -> Result<bool, AiOrchestratorError> {
        let repo = self.coach_repository()?;
        repo.delete_thread(user_id, thread_id).await
    }

    /// Current quota windows, reserved buckets and reset instants.
    pub async fn coach_quota(&self, user_id: Uuid) -> Result<QuotaSnapshot, AiOrchestratorError> {
        let caps = self.ports.ledger.caps();
        let mut windows = Vec::with_capacity(3);
        for window in [QuotaWindow::FiveHour, QuotaWindow::Week, QuotaWindow::Month] {
            let used_pct = self.ports.ledger.window_pct(user_id, window).await?;
            let cap_tokens = window.cap(&caps);
            #[allow(
                clippy::cast_precision_loss,
                clippy::cast_sign_loss,
                clippy::cast_possible_truncation
            )]
            let used_tokens = ((used_pct / 100.0) * cap_tokens as f64).round() as u64;
            let resets_at = self.ports.ledger.window_reset_at(user_id, window).await?;
            windows.push(QuotaWindowSnapshot {
                window,
                used_pct,
                used_tokens,
                cap_tokens,
                resets_at,
            });
        }
        let month_resets_at = windows
            .iter()
            .find(|entry| entry.window == QuotaWindow::Month)
            .and_then(|entry| entry.resets_at);
        let mut buckets = Vec::with_capacity(3);
        for purpose in [
            QuotaPurpose::Interactive,
            QuotaPurpose::WeeklyReview,
            QuotaPurpose::Escalation,
        ] {
            let used_pct = self
                .ports
                .ledger
                .month_purpose_pct(user_id, purpose)
                .await?;
            buckets.push(QuotaBucketSnapshot {
                purpose,
                used_pct,
                bucket_cap_pct: purpose.bucket_cap_pct(),
                resets_at: month_resets_at,
            });
        }
        Ok(QuotaSnapshot {
            windows,
            buckets,
            defer_threshold_pct: DEFER_THRESHOLD_PCT,
            caps,
        })
    }

    fn coach_repository(&self) -> Result<&Arc<dyn CoachRepository>, AiOrchestratorError> {
        self.coach
            .as_ref()
            .ok_or_else(|| AiOrchestratorError::Store("coach repository not configured".to_owned()))
    }

    pub async fn morning_briefing(
        &self,
        user_id: Uuid,
        display_name: Option<&str>,
    ) -> Result<CoachMessage, AiOrchestratorError> {
        self.generate_briefing(user_id, display_name).await
    }

    /// Cached daily Morning Briefing: returns the stored row when present,
    /// otherwise generates and caches one for `date` (defaults to `now`'s UTC
    /// day; future dates are rejected).
    pub async fn daily_briefing(
        &self,
        user_id: Uuid,
        date: Option<NaiveDate>,
        display_name: Option<&str>,
        now: DateTime<Utc>,
    ) -> Result<BriefingView, AiOrchestratorError> {
        let resolved = resolve_briefing_date(date, now)?;
        if let Some(record) = self.ports.ledger.cached_briefing(user_id, resolved).await? {
            return Ok(BriefingView {
                record,
                cached: true,
            });
        }
        self.generate_and_save_briefing(user_id, resolved, display_name)
            .await
    }

    /// Forces regeneration of the daily Morning Briefing and overwrites the
    /// cached row for `date`.
    pub async fn refresh_briefing(
        &self,
        user_id: Uuid,
        date: Option<NaiveDate>,
        display_name: Option<&str>,
        now: DateTime<Utc>,
    ) -> Result<BriefingView, AiOrchestratorError> {
        let resolved = resolve_briefing_date(date, now)?;
        self.generate_and_save_briefing(user_id, resolved, display_name)
            .await
    }

    /// Cached Morning Briefing for `date` without generating one.
    pub async fn cached_briefing(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<BriefingRecord>, AiOrchestratorError> {
        self.ports.ledger.cached_briefing(user_id, date).await
    }

    async fn generate_and_save_briefing(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        display_name: Option<&str>,
    ) -> Result<BriefingView, AiOrchestratorError> {
        let message = self.generate_briefing(user_id, display_name).await?;
        let updated_at = self
            .ports
            .ledger
            .save_briefing(user_id, date, &message.text, &message.cards)
            .await?;
        Ok(BriefingView {
            record: BriefingRecord {
                date,
                message: message.text,
                cards: message.cards,
                updated_at,
            },
            cached: false,
        })
    }

    async fn generate_briefing(
        &self,
        user_id: Uuid,
        display_name: Option<&str>,
    ) -> Result<CoachMessage, AiOrchestratorError> {
        let model = ModelTier::Fast.default_model().to_owned();
        let tier = validate_model(&model)?;
        self.ensure_interactive_quota(user_id).await?;
        let prompt = morning_briefing_prompt(display_name.unwrap_or("there"));
        let request = self
            .build_redacted_request_with_history(
                user_id,
                &model,
                tier,
                QuotaPurpose::Interactive,
                COACH_SYSTEM_PROMPT,
                None,
                &[],
                &prompt,
                None,
            )
            .await?;
        let response = self.ports.gateway.complete(request).await?;
        self.record_usage(
            user_id,
            QuotaPurpose::Interactive,
            &model,
            response.tokens_in,
            response.tokens_out,
        )
        .await?;
        Ok(CoachMessage {
            text: response.text,
            cards: response.cards,
        })
    }

    /// Heavy-tier Weekly Life Review generator. Returns
    /// [`WeeklyReviewOutcome::Deferred`] above 85% of the 5-hour rolling window
    /// (TASK-404 AC2 — automatic off-peak deferral).
    pub async fn run_weekly_review(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<WeeklyReviewOutcome, AiOrchestratorError> {
        let five_hour_pct = self
            .ports
            .ledger
            .window_pct(user_id, QuotaWindow::FiveHour)
            .await?;
        if defer_needed(five_hour_pct, QuotaPurpose::WeeklyReview) {
            let retry_after_seconds = self
                .ports
                .ledger
                .retry_after_seconds(user_id, QuotaWindow::FiveHour)
                .await?
                .unwrap_or(DEFAULT_DEFERRED_RETRY_SECONDS)
                .max(0);
            let resets_at = now + Duration::seconds(retry_after_seconds);
            return Ok(WeeklyReviewOutcome::Deferred(DeferredWeeklyReview {
                reason: "5-hour rolling quota is above the 85% deferral threshold".to_owned(),
                quota_used_pct: five_hour_pct,
                retry_after_seconds,
                resets_at: Some(resets_at),
            }));
        }
        let week_pct = self
            .ports
            .ledger
            .window_pct(user_id, QuotaWindow::Week)
            .await?;
        if window_exhausted(week_pct) {
            return Err(AiOrchestratorError::QuotaExhausted(
                QuotaPurpose::WeeklyReview.wire_value(),
            ));
        }
        self.ensure_budget(user_id, QuotaPurpose::WeeklyReview)
            .await?;
        let model = ModelTier::Heavy.default_model().to_owned();
        let tier = validate_model_for_tier(&model, ModelTier::Heavy)?;
        let week_start = week_start_for(now);
        let prompt = weekly_review_prompt(week_start);
        let request = self
            .build_redacted_request_with_history(
                user_id,
                &model,
                tier,
                QuotaPurpose::WeeklyReview,
                COACH_SYSTEM_PROMPT,
                None,
                &[],
                &prompt,
                None,
            )
            .await?;
        let response = self.ports.gateway.complete(request).await?;
        self.record_usage(
            user_id,
            QuotaPurpose::WeeklyReview,
            &model,
            response.tokens_in,
            response.tokens_out,
        )
        .await?;
        let mut record = WeeklyReviewRecord {
            week_start,
            message: response.text,
            cards: response.cards,
        };
        if let Some(enricher) = &self.card_enricher {
            set_weekly_scorecard_week_start(&mut record.cards, week_start);
            enricher.enrich_cards(user_id, &mut record.cards).await?;
        }
        self.ports
            .ledger
            .save_weekly_review(user_id, &record)
            .await?;
        if let Some(enricher) = &self.card_enricher {
            let before = record.cards.clone();
            enricher.enrich_cards(user_id, &mut record.cards).await?;
            if record.cards != before {
                self.ports
                    .ledger
                    .save_weekly_review(user_id, &record)
                    .await?;
            }
        }
        Ok(WeeklyReviewOutcome::Completed(record))
    }

    /// Latest stored Weekly Life Review for `user_id`, with live card statuses.
    pub async fn latest_weekly_review(
        &self,
        user_id: Uuid,
    ) -> Result<Option<WeeklyReviewRecord>, AiOrchestratorError> {
        let mut record = self.ports.ledger.latest_weekly_review(user_id).await?;
        if let (Some(review), Some(enricher)) = (&mut record, &self.card_enricher) {
            if !review.cards.is_empty() {
                enricher.enrich_cards(user_id, &mut review.cards).await?;
            }
        }
        Ok(record)
    }

    /// Reserve check for the 10% urgent escalation buffer (System 1
    /// escalations, Doc 04 §3.1-24).
    pub async fn ensure_escalation_budget(&self, user_id: Uuid) -> Result<(), AiOrchestratorError> {
        self.ensure_budget(user_id, QuotaPurpose::Escalation).await
    }

    fn resolve_model(
        override_model: Option<&str>,
    ) -> Result<(String, ModelTier), AiOrchestratorError> {
        let model = override_model
            .map(str::trim)
            .filter(|candidate| !candidate.is_empty())
            .map_or_else(|| DEFAULT_SYSTEM2_MODEL.to_owned(), str::to_owned);
        let tier = validate_model(&model)?;
        Ok((model, tier))
    }

    async fn ensure_interactive_quota(&self, user_id: Uuid) -> Result<(), AiOrchestratorError> {
        let five_hour_pct = self
            .ports
            .ledger
            .window_pct(user_id, QuotaWindow::FiveHour)
            .await?;
        if window_exhausted(five_hour_pct) {
            return Err(AiOrchestratorError::QuotaExhausted(
                QuotaPurpose::Interactive.wire_value(),
            ));
        }
        self.ensure_budget(user_id, QuotaPurpose::Interactive).await
    }

    /// Enforces the 100% monthly cap and the purpose's reserved bucket share
    /// (60% interactive / 30% weekly review / 10% escalation).
    async fn ensure_budget(
        &self,
        user_id: Uuid,
        purpose: QuotaPurpose,
    ) -> Result<(), AiOrchestratorError> {
        let month_pct = self
            .ports
            .ledger
            .window_pct(user_id, QuotaWindow::Month)
            .await?;
        if window_exhausted(month_pct) {
            return Err(AiOrchestratorError::QuotaExhausted(purpose.wire_value()));
        }
        let bucket_pct = self
            .ports
            .ledger
            .month_purpose_pct(user_id, purpose)
            .await?;
        if bucket_exhausted(purpose, bucket_pct) {
            return Err(AiOrchestratorError::QuotaExhausted(purpose.wire_value()));
        }
        Ok(())
    }

    async fn load_context_block(
        &self,
        user_id: Uuid,
        context_pillar: Option<&str>,
    ) -> Result<Option<String>, AiOrchestratorError> {
        let Some(reader) = &self.context else {
            return Ok(None);
        };
        let snapshot = reader.load_coach_context(user_id, Utc::now()).await?;
        let rendered = render_coach_context(&snapshot, context_pillar);
        if rendered.trim().is_empty() {
            Ok(None)
        } else {
            Ok(Some(rendered))
        }
    }

    #[allow(clippy::too_many_arguments)]
    async fn build_redacted_request_with_history(
        &self,
        user_id: Uuid,
        model: &str,
        tier: ModelTier,
        purpose: QuotaPurpose,
        system: &str,
        context_block: Option<&str>,
        history: &[&CoachMessageRecord],
        raw_prompt: &str,
        goal_pillar: Option<&str>,
    ) -> Result<System2Request, AiOrchestratorError> {
        // Mandatory PII Redaction Middleware: nothing outbound leaves the
        // process without passing through `redact_prompt` (TASK-404 AC1).
        let mut messages = vec![System2Message::system(system)];
        if let Some(context) = context_block.filter(|block| !block.trim().is_empty()) {
            let redacted_context = redact_outbound(context);
            messages.push(System2Message::system(format!(
                "## LifeOS Context\n{redacted_context}"
            )));
        }
        for entry in history {
            let content = redact_outbound(&entry.content);
            if content.trim().is_empty() {
                continue;
            }
            messages.push(match entry.role {
                CoachRole::User => System2Message::user(content),
                CoachRole::Assistant => System2Message::assistant(content),
            });
        }
        let redacted_prompt = redact_outbound(raw_prompt);
        messages.push(System2Message::user(redacted_prompt));
        let tools = self
            .ports
            .registry
            .tools_for_goal(user_id, goal_pillar)
            .await?;
        Ok(System2Request {
            model: model.to_owned(),
            tier,
            purpose,
            messages,
            tools,
        })
    }

    async fn record_usage(
        &self,
        user_id: Uuid,
        purpose: QuotaPurpose,
        model: &str,
        tokens_in: u32,
        tokens_out: u32,
    ) -> Result<(), AiOrchestratorError> {
        self.ports
            .ledger
            .record_usage(user_id, purpose, model, tokens_in, tokens_out)
            .await
    }
}

fn redact_outbound(raw: &str) -> String {
    let (redacted, report) = redact_prompt(raw);
    if !report.is_clean() {
        tracing::info!(
            phones = report.phone_hits,
            cards = report.card_hits,
            addresses = report.address_hits,
            "redacted PII from an outbound System 2 prompt"
        );
    }
    redacted
}

fn normalize_pillar(raw: Option<&str>) -> Result<Option<String>, AiOrchestratorError> {
    let Some(value) = raw.map(str::trim).filter(|value| !value.is_empty()) else {
        return Ok(None);
    };
    let key = value.to_ascii_lowercase();
    PillarKey::parse(&key)
        .map(|pillar| Some(pillar.as_str().to_owned()))
        .ok_or_else(|| AiOrchestratorError::InvalidRequest(format!("unknown pillar: {value}")))
}

fn normalize_pillar_option(raw: Option<&str>) -> Result<Option<String>, AiOrchestratorError> {
    normalize_pillar(raw)
}

fn derive_title(message: &str) -> String {
    let collapsed = message.split_whitespace().collect::<Vec<_>>().join(" ");
    if collapsed.chars().count() <= MAX_TITLE_CHARS {
        collapsed
    } else {
        let truncated: String = collapsed.chars().take(MAX_TITLE_CHARS - 1).collect();
        format!("{}…", truncated.trim_end())
    }
}

fn synthetic_message(
    thread: &CoachThread,
    user_id: Uuid,
    role: CoachRole,
    content: String,
    client_message_id: Option<String>,
) -> CoachMessageRecord {
    let now = Utc::now();
    CoachMessageRecord {
        id: Uuid::new_v4(),
        thread_id: thread.id,
        user_id,
        role,
        content,
        cards: Vec::new(),
        client_message_id,
        tokens_in: 0,
        tokens_out: 0,
        created_at: now,
    }
}

fn prepare_cards_for_enrichment(cards: &mut [CoachCard]) {
    set_weekly_scorecard_week_start(cards, week_start_for(Utc::now()));
}

fn set_weekly_scorecard_week_start(cards: &mut [CoachCard], week_start: chrono::NaiveDate) {
    for card in cards {
        if let CoachCard::WeeklyScorecard {
            week_start: scorecard_week,
            ..
        } = card
        {
            if scorecard_week.is_none() {
                *scorecard_week = Some(week_start);
            }
        }
    }
}

/// Result counts of one off-peak scheduler tick.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct WeeklyReviewTick {
    /// Reviews generated and stored.
    pub executed: usize,
    /// Non-urgent jobs deferred above the 85% threshold.
    pub deferred: usize,
    /// Jobs that failed (logged, retried next tick).
    pub failed: usize,
}

/// Off-peak fan-out used by the apalis scheduler loop (TASK-404 AC2).
pub struct WeeklyReviewScheduler {
    service: Arc<OrchestratorService>,
}

impl WeeklyReviewScheduler {
    /// Wraps the orchestrator service.
    #[must_use]
    pub const fn new(service: Arc<OrchestratorService>) -> Self {
        Self { service }
    }

    /// Runs one tick for `users` at `now`: each review executes unless it
    /// defers automatically above 85% of the 5-hour window.
    pub async fn run_tick(
        &self,
        now: DateTime<Utc>,
        users: &[Uuid],
    ) -> Result<WeeklyReviewTick, AiOrchestratorError> {
        let mut tick = WeeklyReviewTick::default();
        for user_id in users {
            match self.service.run_weekly_review(*user_id, now).await {
                Ok(WeeklyReviewOutcome::Completed(_)) => tick.executed += 1,
                Ok(WeeklyReviewOutcome::Deferred(_)) => tick.deferred += 1,
                Err(error) => {
                    tick.failed += 1;
                    tracing::warn!(%error, %user_id, "weekly review tick failed for user");
                }
            }
        }
        Ok(tick)
    }
}

fn resolve_briefing_date(
    date: Option<NaiveDate>,
    now: DateTime<Utc>,
) -> Result<NaiveDate, AiOrchestratorError> {
    let today = now.date_naive();
    match date {
        Some(requested) if requested > today => Err(AiOrchestratorError::InvalidRequest(
            "the date cannot be in the future".to_owned(),
        )),
        Some(requested) => Ok(requested),
        None => Ok(today),
    }
}
