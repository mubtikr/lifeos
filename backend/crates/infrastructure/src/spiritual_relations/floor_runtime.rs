//! Daily Silat al-Rahim Floor Guard runtime (TASK-401, AC1). Mirrors the
//! habit momentum runtime: a tokio interval that re-evaluates guarded ties so
//! `relationship.floor_dipped` fires even when the user never opens the app.

use std::sync::Arc;
use std::time::Duration;

use chrono::Utc;
use lifeos_application::spiritual_relations::SpiritualRelationsService;

/// Default scan cadence: once a day.
pub const DEFAULT_SPIRITUAL_SCAN_INTERVAL: Duration = Duration::from_secs(86_400);

/// Reads the scan cadence from `SPIRITUAL_SCAN_INTERVAL_SECS` (default daily).
#[must_use]
pub fn spiritual_scan_interval_from_env() -> Duration {
    std::env::var("SPIRITUAL_SCAN_INTERVAL_SECS")
        .ok()
        .and_then(|raw| raw.trim().parse::<u64>().ok())
        .filter(|seconds| *seconds > 0)
        .map_or(DEFAULT_SPIRITUAL_SCAN_INTERVAL, Duration::from_secs)
}

/// Spawns the daily Floor Guard scanner. Errors are logged, never fatal.
pub fn spawn_spiritual_floor_runtime(service: Arc<SpiritualRelationsService>, interval: Duration) {
    tokio::spawn(async move {
        let mut ticker = tokio::time::interval(interval);
        loop {
            ticker.tick().await;
            match service.run_daily_floor_check(Utc::now()).await {
                Ok(outcome) if outcome.dipped.is_empty() => {}
                Ok(outcome) => {
                    tracing::info!(
                        dipped = outcome.dipped.len(),
                        breached = outcome.breached.len(),
                        "spiritual relations floor check published events"
                    );
                }
                Err(error) => tracing::warn!(%error, "spiritual relations floor check failed"),
            }
        }
    });
}
