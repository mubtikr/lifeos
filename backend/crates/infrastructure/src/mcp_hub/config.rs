//! Environment-resolved settings for the MCP hub (Doc 06 §2.3-6).

use std::time::Duration;

use lifeos_application::mcp_hub::McpHubConfig;

/// Default per-tool timeout (Doc 03 §4.4-13).
pub const DEFAULT_TOOL_TIMEOUT_SECS: u64 = 15;
/// Default timeout for MCP Long-Running Tasks calls (Doc 03 §4.4-13).
pub const DEFAULT_TASKS_TIMEOUT_SECS: u64 = 60;
/// Default poller tick interval.
pub const DEFAULT_METRIC_POLL_TICK_SECS: u64 = 60;
/// Default bounded reconnect budget for `subscriptions/listen` (SEP-2575).
pub const DEFAULT_SUBSCRIPTION_MAX_RECONNECTS: u32 = 5;
/// Default number of semantically matched tools injected per System 2 call.
pub const DEFAULT_EMBED_TOP_K: i64 = 5;
/// Default pending-approval TTL.
pub const DEFAULT_APPROVAL_TTL_HOURS: i64 = 24;
/// Default apalis retry attempts for metric poll jobs.
pub const DEFAULT_RETRY_ATTEMPTS: u32 = 3;

/// Resolved MCP hub settings.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct McpHubSettings {
    /// Per-tool call timeout.
    pub tool_timeout_secs: u64,
    /// Long-running tasks timeout.
    pub tasks_timeout_secs: u64,
    /// Metric poller ticker interval.
    pub metric_poll_tick_secs: u64,
    /// Bounded reconnect budget for subscriptions/listen.
    pub subscription_max_reconnects: u32,
    /// Top-K semantic tool matches.
    pub embed_top_k: i64,
    /// Pending-approval TTL.
    pub approval_ttl_hours: i64,
    /// apalis retry attempts.
    pub retry_attempts: u32,
}

impl Default for McpHubSettings {
    fn default() -> Self {
        Self {
            tool_timeout_secs: DEFAULT_TOOL_TIMEOUT_SECS,
            tasks_timeout_secs: DEFAULT_TASKS_TIMEOUT_SECS,
            metric_poll_tick_secs: DEFAULT_METRIC_POLL_TICK_SECS,
            subscription_max_reconnects: DEFAULT_SUBSCRIPTION_MAX_RECONNECTS,
            embed_top_k: DEFAULT_EMBED_TOP_K,
            approval_ttl_hours: DEFAULT_APPROVAL_TTL_HOURS,
            retry_attempts: DEFAULT_RETRY_ATTEMPTS,
        }
    }
}

impl McpHubSettings {
    /// Resolves settings from process env, falling back to defaults.
    #[must_use]
    pub fn from_env() -> Self {
        let read = |key: &str| std::env::var(key).ok().and_then(|value| value.parse().ok());
        Self::from_values(
            read("MCP_TOOL_TIMEOUT_SECS"),
            read("MCP_TASKS_TIMEOUT_SECS"),
            read("MCP_METRIC_POLL_TICK_SECS"),
            read("MCP_SUBSCRIPTION_MAX_RECONNECTS")
                .and_then(|value: u64| u32::try_from(value).ok()),
            read("MCP_EMBED_TOP_K").and_then(|value: u64| i64::try_from(value).ok()),
            read("MCP_APPROVAL_TTL_HOURS").and_then(|value: u64| i64::try_from(value).ok()),
            read("MCP_RETRY_ATTEMPTS").and_then(|value: u64| u32::try_from(value).ok()),
        )
    }

    /// Pure constructor (testable).
    #[must_use]
    pub fn from_values(
        tool_timeout_secs: Option<u64>,
        tasks_timeout_secs: Option<u64>,
        metric_poll_tick_secs: Option<u64>,
        subscription_max_reconnects: Option<u32>,
        embed_top_k: Option<i64>,
        approval_ttl_hours: Option<i64>,
        retry_attempts: Option<u32>,
    ) -> Self {
        let defaults = Self::default();
        Self {
            tool_timeout_secs: tool_timeout_secs
                .filter(|value| *value >= 1)
                .unwrap_or(defaults.tool_timeout_secs),
            tasks_timeout_secs: tasks_timeout_secs
                .filter(|value| *value >= 1)
                .unwrap_or(defaults.tasks_timeout_secs),
            metric_poll_tick_secs: metric_poll_tick_secs
                .filter(|value| *value >= 1)
                .unwrap_or(defaults.metric_poll_tick_secs),
            subscription_max_reconnects: subscription_max_reconnects
                .unwrap_or(defaults.subscription_max_reconnects),
            embed_top_k: embed_top_k
                .filter(|value| *value >= 0)
                .unwrap_or(defaults.embed_top_k),
            approval_ttl_hours: approval_ttl_hours
                .filter(|value| *value >= 1)
                .unwrap_or(defaults.approval_ttl_hours),
            retry_attempts: retry_attempts
                .filter(|value| *value >= 1)
                .unwrap_or(defaults.retry_attempts),
        }
    }

    /// Per-tool timeout as a `Duration`.
    #[must_use]
    pub const fn tool_timeout(&self) -> Duration {
        Duration::from_secs(self.tool_timeout_secs)
    }

    /// Application-facing hub config slice.
    #[must_use]
    pub const fn hub_config(&self) -> McpHubConfig {
        McpHubConfig {
            tool_timeout_secs: self.tool_timeout_secs,
            approval_ttl_hours: self.approval_ttl_hours,
            embed_top_k: self.embed_top_k,
        }
    }

    /// Poller ticker interval as a `Duration`.
    #[must_use]
    pub const fn poll_tick(&self) -> Duration {
        Duration::from_secs(self.metric_poll_tick_secs)
    }
}
