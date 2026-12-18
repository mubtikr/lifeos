//! Environment-resolved settings for the System 2 gateway adapters
//! (TASK-404; env slots in `deploy/lifeos.env.example` § System 2 gateway).
//!
//! Secrets are never printed: `OPENCODE_GO_API_KEY` lives only in the LiteLLM
//! proxy container, and the backend's `LITELLM_MASTER_KEY` is redacted by the
//! `Debug` impl (same discipline as `KnowledgeSettings`).

use std::time::Duration;

use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use lifeos_domain::ai_orchestrator::model::{validate_model, DEFAULT_SYSTEM2_MODEL};
use lifeos_domain::ai_orchestrator::quota::QuotaCaps;

/// Default LiteLLM proxy URL on the shared Coolify network (`lifeos-laya`
/// convention: compose DNS name, no public domain).
pub const DEFAULT_LITELLM_BASE_URL: &str = "http://lifeos-litellm:4000";
/// Default UTC hour for the off-peak Weekly Life Review (03:00 UTC, same
/// off-peak window as the memory consolidation runtime).
pub const DEFAULT_WEEKLY_REVIEW_HOUR_UTC: u32 = 3;
/// Default outbound timeout for one System 2 completion call.
pub const DEFAULT_SYSTEM2_TIMEOUT_MS: u64 = 30_000;
/// Default apalis retry attempts for weekly review jobs.
pub const DEFAULT_WEEKLY_REVIEW_RETRY_ATTEMPTS: u32 = 5;
/// Default scheduler tick interval (one hour).
pub const DEFAULT_TICK_INTERVAL_SECS: u64 = 3_600;
/// Default Valkey queue name for weekly review jobs.
pub const DEFAULT_QUEUE_NAME: &str = "ai-weekly-review";

/// Raw env slots (isolated for pure tests).
#[derive(Debug, Default)]
pub struct System2Env {
    /// `SYSTEM2_PROVIDER` (only `opencode-go` is accepted today).
    pub provider: Option<String>,
    /// `SYSTEM2_DEFAULT_MODEL` (default `subq-savant-1.4-free`, free OpenCode Go model).
    pub default_model: Option<String>,
    /// `LITELLM_BASE_URL` (default [`DEFAULT_LITELLM_BASE_URL`]).
    pub litellm_base_url: Option<String>,
    /// `LITELLM_MASTER_KEY` (backend → proxy bearer; redacted in Debug).
    pub litellm_master_key: Option<String>,
    /// `AI_WEEKLY_REVIEW_HOUR_UTC` (default 03:00 UTC off-peak).
    pub weekly_review_hour_utc: Option<String>,
    /// `SYSTEM2_FIVE_HOUR_TOKEN_CAP` (default 20,000).
    pub five_hour_token_cap: Option<String>,
    /// `SYSTEM2_WEEK_TOKEN_CAP` (default 50,000).
    pub week_token_cap: Option<String>,
    /// `SYSTEM2_MONTH_TOKEN_CAP` (default 100,000).
    pub month_token_cap: Option<String>,
}

impl System2Env {
    /// Reads the System 2 env vars from the process environment.
    #[must_use]
    pub fn from_env() -> Self {
        let get = |name: &str| std::env::var(name).ok();
        Self {
            provider: get("SYSTEM2_PROVIDER"),
            default_model: get("SYSTEM2_DEFAULT_MODEL"),
            litellm_base_url: get("LITELLM_BASE_URL"),
            litellm_master_key: get("LITELLM_MASTER_KEY"),
            weekly_review_hour_utc: get("AI_WEEKLY_REVIEW_HOUR_UTC"),
            five_hour_token_cap: get("SYSTEM2_FIVE_HOUR_TOKEN_CAP"),
            week_token_cap: get("SYSTEM2_WEEK_TOKEN_CAP"),
            month_token_cap: get("SYSTEM2_MONTH_TOKEN_CAP"),
        }
    }
}

/// Settings for the System 2 adapters.
#[derive(Clone)]
pub struct System2Settings {
    /// `opencode-go` is the only supported provider.
    pub provider: String,
    /// Default fast-tier model for all System 2 calls.
    pub default_model: String,
    /// LiteLLM proxy origin (internal network name).
    pub litellm_base_url: String,
    /// Bearer sent to the LiteLLM proxy (`None` when unconfigured).
    pub litellm_master_key: Option<String>,
    /// Outbound timeout for completions.
    pub timeout: Duration,
    /// UTC hour of the off-peak weekly review.
    pub weekly_review_hour_utc: u32,
    /// apalis retry attempts.
    pub retry_attempts: u32,
    /// Scheduler tick interval.
    pub tick_interval: Duration,
    /// Valkey queue name.
    pub queue_name: String,
    /// Rolling-window token caps.
    pub caps: QuotaCaps,
}

impl std::fmt::Debug for System2Settings {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter
            .debug_struct("System2Settings")
            .field("provider", &self.provider)
            .field("default_model", &self.default_model)
            .field("litellm_base_url", &self.litellm_base_url)
            .field(
                "litellm_master_key",
                &self.litellm_master_key.as_ref().map(|_| "***"),
            )
            .field("timeout", &self.timeout)
            .field("weekly_review_hour_utc", &self.weekly_review_hour_utc)
            .field("retry_attempts", &self.retry_attempts)
            .field("tick_interval", &self.tick_interval)
            .field("queue_name", &self.queue_name)
            .field("caps", &self.caps)
            .finish()
    }
}

impl System2Settings {
    /// Resolves the settings from the process environment.
    pub fn from_env() -> Result<Self, AiOrchestratorError> {
        Self::from_values(&System2Env::from_env())
    }

    /// Pure constructor used by tests and [`Self::from_env`].
    pub fn from_values(env: &System2Env) -> Result<Self, AiOrchestratorError> {
        let clean = |value: Option<&str>| -> Option<String> {
            value
                .map(str::trim)
                .filter(|raw| !raw.is_empty())
                .map(str::to_owned)
        };
        let provider = clean(env.provider.as_deref()).unwrap_or_else(|| "opencode-go".to_owned());
        if provider != "opencode-go" {
            return Err(AiOrchestratorError::InvalidRequest(format!(
                "unsupported SYSTEM2_PROVIDER: {provider}"
            )));
        }
        let default_model =
            clean(env.default_model.as_deref()).unwrap_or_else(|| DEFAULT_SYSTEM2_MODEL.to_owned());
        validate_model(&default_model)?;
        let litellm_base_url = clean(env.litellm_base_url.as_deref())
            .unwrap_or_else(|| DEFAULT_LITELLM_BASE_URL.to_owned());
        let weekly_review_hour_utc = env
            .weekly_review_hour_utc
            .as_deref()
            .and_then(|raw| raw.trim().parse::<u32>().ok())
            .filter(|hour| *hour < 24)
            .unwrap_or(DEFAULT_WEEKLY_REVIEW_HOUR_UTC);
        let parse_cap = |raw: Option<&str>, default: u64| -> u64 {
            raw.and_then(|value| value.trim().parse::<u64>().ok())
                .filter(|cap| *cap > 0)
                .unwrap_or(default)
        };
        let defaults = QuotaCaps::default();
        let caps = QuotaCaps {
            five_hour_tokens: parse_cap(
                env.five_hour_token_cap.as_deref(),
                defaults.five_hour_tokens,
            ),
            week_tokens: parse_cap(env.week_token_cap.as_deref(), defaults.week_tokens),
            month_tokens: parse_cap(env.month_token_cap.as_deref(), defaults.month_tokens),
        };
        Ok(Self {
            provider,
            default_model,
            litellm_base_url,
            litellm_master_key: clean(env.litellm_master_key.as_deref()),
            timeout: Duration::from_millis(DEFAULT_SYSTEM2_TIMEOUT_MS),
            weekly_review_hour_utc,
            retry_attempts: DEFAULT_WEEKLY_REVIEW_RETRY_ATTEMPTS,
            tick_interval: Duration::from_secs(DEFAULT_TICK_INTERVAL_SECS),
            queue_name: DEFAULT_QUEUE_NAME.to_owned(),
            caps,
        })
    }

    /// True when a LiteLLM master key was configured.
    #[must_use]
    pub const fn has_master_key(&self) -> bool {
        self.litellm_master_key.is_some()
    }
}
