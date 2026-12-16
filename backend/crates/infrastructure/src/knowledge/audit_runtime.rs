//! Daily 5-day pre-renewal unused subscription audit runtime
//! (Doc 03 §5.2-15, AC 2). Mirrors the habit momentum runtime: one
//! `tokio::time::interval` loop with env-overridable cadence; errors are
//! logged, never fatal.

use std::sync::Arc;
use std::time::Duration;

use chrono::Utc;
use lifeos_application::knowledge::KnowledgeService;

/// Default audit cadence: once a day.
pub const DEFAULT_KNOWLEDGE_AUDIT_INTERVAL: Duration = Duration::from_secs(86_400);

/// Reads the audit cadence from `KNOWLEDGE_AUDIT_INTERVAL_SECS` (default daily).
#[must_use]
pub fn knowledge_audit_interval_from_env() -> Duration {
    std::env::var("KNOWLEDGE_AUDIT_INTERVAL_SECS")
        .ok()
        .and_then(|raw| raw.trim().parse::<u64>().ok())
        .filter(|seconds| *seconds > 0)
        .map_or(DEFAULT_KNOWLEDGE_AUDIT_INTERVAL, Duration::from_secs)
}

/// Spawns the daily unused-subscription audit. Errors are logged, never fatal.
pub fn spawn_knowledge_audit_runtime(service: Arc<KnowledgeService>, interval: Duration) {
    tokio::spawn(async move {
        let mut ticker = tokio::time::interval(interval);
        loop {
            ticker.tick().await;
            match service.run_audit_tick(Utc::now().date_naive()).await {
                Ok(count) if count.warned > 0 => {
                    tracing::info!(
                        warned = count.warned,
                        users = count.users,
                        "knowledge renewal audit tick"
                    );
                }
                Ok(_) => {}
                Err(error) => tracing::warn!(%error, "knowledge renewal audit failed"),
            }
        }
    });
}
