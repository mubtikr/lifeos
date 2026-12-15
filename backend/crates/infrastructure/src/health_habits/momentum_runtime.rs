//! Daily missed-consecutive scan runtime for the Gradual Habit Engine
//! (TASK-303A, AC2). It re-evaluates active habits as of the last completed
//! day so `habit.missed_consecutive` fires for silent missed days even when
//! the user never writes another log.

use std::sync::Arc;
use std::time::Duration;

use chrono::Utc;
use lifeos_application::health_habits::HabitService;

/// Default scan cadence: once a day.
pub const DEFAULT_HABIT_SCAN_INTERVAL: Duration = Duration::from_secs(86_400);

/// Reads the scan cadence from `HABIT_SCAN_INTERVAL_SECS` (default daily).
#[must_use]
pub fn habit_scan_interval_from_env() -> Duration {
    std::env::var("HABIT_SCAN_INTERVAL_SECS")
        .ok()
        .and_then(|raw| raw.trim().parse::<u64>().ok())
        .filter(|seconds| *seconds > 0)
        .map_or(DEFAULT_HABIT_SCAN_INTERVAL, Duration::from_secs)
}

/// Spawns the daily silent-miss scanner. Errors are logged, never fatal.
pub fn spawn_habit_momentum_runtime(service: Arc<HabitService>, interval: Duration) {
    tokio::spawn(async move {
        let mut ticker = tokio::time::interval(interval);
        loop {
            ticker.tick().await;
            match service.run_daily_missed_scan(Utc::now().date_naive()).await {
                Ok(0) => {}
                Ok(count) => {
                    tracing::info!(count, "habit missed-consecutive scan published events");
                }
                Err(error) => tracing::warn!(%error, "habit missed-consecutive scan failed"),
            }
        }
    });
}
