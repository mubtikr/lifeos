//! Orchestrator service: the mandatory System 2 pipeline
//! **redact → quota gate → tool injection → gateway → card parse → ledger**
//! (TASK-404; Doc 04 §3.1, Doc 07 §5.4).

use std::sync::Arc;

use chrono::{DateTime, Duration, NaiveDate, Utc};
use lifeos_domain::ai_orchestrator::cards::CoachMessage;
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use lifeos_domain::ai_orchestrator::model::{validate_model, ModelTier, DEFAULT_SYSTEM2_MODEL};
use lifeos_domain::ai_orchestrator::quota::{
    bucket_exhausted, defer_needed, window_exhausted, QuotaPurpose, QuotaWindow,
};
use lifeos_domain::ai_orchestrator::redaction::redact_prompt;
use uuid::Uuid;

use super::briefing::{
    morning_briefing_prompt, week_start_for, weekly_review_prompt, BriefingRecord,
    DeferredWeeklyReview, WeeklyReviewOutcome, WeeklyReviewRecord, COACH_SYSTEM_PROMPT,
};
use super::ports::{QuotaLedger, System2Gateway, System2Message, System2Request, ToolRegistry};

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

/// One interactive coach chat command.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct ChatCommand {
    /// Raw user message (redacted before any outbound call).
    pub message: String,
    /// Optional ZDR model override; defaults to `deepseek-v4.1-flash`.
    pub model_override: Option<String>,
    /// Active goal pillar used to scope tool injection.
    pub goal_pillar: Option<String>,
}

/// System 2 use-case service shared by the HTTP routes and off-peak runtime.
pub struct OrchestratorService {
    ports: OrchestratorPorts,
}

impl OrchestratorService {
    /// Builds the service from its ports.
    #[must_use]
    pub const fn new(ports: OrchestratorPorts) -> Self {
        Self { ports }
    }

    /// Interactive coach chat (60% bucket; never deferred).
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
        let model = command
            .model_override
            .as_deref()
            .map(str::trim)
            .filter(|candidate| !candidate.is_empty())
            .map_or_else(|| DEFAULT_SYSTEM2_MODEL.to_owned(), str::to_owned);
        let tier = validate_model(&model)?;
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
        self.ensure_budget(user_id, QuotaPurpose::Interactive)
            .await?;
        let request = self
            .build_redacted_request(
                user_id,
                &model,
                tier,
                QuotaPurpose::Interactive,
                COACH_SYSTEM_PROMPT,
                message,
                command.goal_pillar.as_deref(),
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

    /// Fast-tier Morning Briefing generator (interactive/ritual bucket),
    /// always calling the gateway without consulting the daily cache.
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
        self.ensure_budget(user_id, QuotaPurpose::Interactive)
            .await?;
        let prompt = morning_briefing_prompt(display_name.unwrap_or("there"));
        let request = self
            .build_redacted_request(
                user_id,
                &model,
                tier,
                QuotaPurpose::Interactive,
                COACH_SYSTEM_PROMPT,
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
        let tier = validate_model(&model)?;
        let week_start = week_start_for(now);
        let prompt = weekly_review_prompt(week_start);
        let request = self
            .build_redacted_request(
                user_id,
                &model,
                tier,
                QuotaPurpose::WeeklyReview,
                COACH_SYSTEM_PROMPT,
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
        let record = WeeklyReviewRecord {
            week_start,
            message: response.text,
            cards: response.cards,
        };
        self.ports
            .ledger
            .save_weekly_review(user_id, &record)
            .await?;
        Ok(WeeklyReviewOutcome::Completed(record))
    }

    /// Latest stored Weekly Life Review for `user_id`.
    pub async fn latest_weekly_review(
        &self,
        user_id: Uuid,
    ) -> Result<Option<WeeklyReviewRecord>, AiOrchestratorError> {
        self.ports.ledger.latest_weekly_review(user_id).await
    }

    /// Reserve check for the 10% urgent escalation buffer (System 1
    /// escalations, Doc 04 §3.1-24).
    pub async fn ensure_escalation_budget(&self, user_id: Uuid) -> Result<(), AiOrchestratorError> {
        self.ensure_budget(user_id, QuotaPurpose::Escalation).await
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

    #[allow(clippy::too_many_arguments)]
    async fn build_redacted_request(
        &self,
        user_id: Uuid,
        model: &str,
        tier: ModelTier,
        purpose: QuotaPurpose,
        system: &str,
        raw_prompt: &str,
        goal_pillar: Option<&str>,
    ) -> Result<System2Request, AiOrchestratorError> {
        // Mandatory PII Redaction Middleware: nothing outbound leaves the
        // process without passing through `redact_prompt` (TASK-404 AC1).
        let (redacted, report) = redact_prompt(raw_prompt);
        if !report.is_clean() {
            tracing::info!(
                phones = report.phone_hits,
                cards = report.card_hits,
                addresses = report.address_hits,
                "redacted PII from an outbound System 2 prompt"
            );
        }
        let tools = self
            .ports
            .registry
            .tools_for_goal(user_id, goal_pillar)
            .await?;
        Ok(System2Request {
            model: model.to_owned(),
            tier,
            purpose,
            messages: vec![
                System2Message::system(system),
                System2Message::user(redacted),
            ],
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
