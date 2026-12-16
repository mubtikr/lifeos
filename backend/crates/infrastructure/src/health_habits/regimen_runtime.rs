//! Daily missed-critical dose scan runtime for the smart medication protocol
//! engine (TASK-304A). Mirrors `momentum_runtime.rs`: a tokio interval calls
//! the service as of the last completed day so `regimen.missed_critical`
//! fires for silent missed critical doses.

use std::sync::Arc;
use std::time::Duration;

use chrono::Utc;
use lifeos_application::health_habits::RegimenService;

/// Default scan cadence: once a day.
pub const DEFAULT_REGIMEN_SCAN_INTERVAL: Duration = Duration::from_secs(86_400);

/// Reads the scan cadence from `REGIMEN_SCAN_INTERVAL_SECS` (default daily).
#[must_use]
pub fn regimen_scan_interval_from_env() -> Duration {
    std::env::var("REGIMEN_SCAN_INTERVAL_SECS")
        .ok()
        .and_then(|raw| raw.trim().parse::<u64>().ok())
        .filter(|seconds| *seconds > 0)
        .map_or(DEFAULT_REGIMEN_SCAN_INTERVAL, Duration::from_secs)
}

/// Spawns the daily missed-critical scanner. Errors are logged, never fatal.
pub fn spawn_regimen_runtime(service: Arc<RegimenService>, interval: Duration) {
    tokio::spawn(async move {
        let mut ticker = tokio::time::interval(interval);
        loop {
            ticker.tick().await;
            match service
                .run_daily_regimen_scan(Utc::now().date_naive())
                .await
            {
                Ok(0) => {}
                Ok(count) => {
                    tracing::info!(count, "regimen missed-critical scan published events");
                }
                Err(error) => tracing::warn!(%error, "regimen missed-critical scan failed"),
            }
        }
    });
}
