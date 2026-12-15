//! Prayer Auto-Pause auto-resume job (TASK-107; Doc 02 §6.2: "paused for up
//! to 20 minutes"). Resumes prayer-paused sessions whose window elapsed and
//! that the user has not already resumed or ended.

use std::sync::Arc;
use std::time::Duration;

use chrono::{DateTime, Utc};
use lifeos_application::time_focus::ports::{LaserStore, LaserSyncStore};
use lifeos_application::time_focus::{
    TimeFocusError, TimeFocusEvent, TimeFocusEventPublisher, PRAYER_AUTO_PAUSE_MAX_MINUTES,
};

use super::store::PgTimeFocusStore;

/// Job tick interval.
pub const PRAYER_RESUME_TICK: Duration = Duration::from_secs(60);

/// Resumes every due prayer pause once; returns how many sessions resumed.
///
/// # Errors
///
/// Propagates storage failures from the scan or the start write.
pub async fn resume_prayer_pauses(
    store: &PgTimeFocusStore,
    events: &Arc<dyn TimeFocusEventPublisher>,
    now: DateTime<Utc>,
) -> Result<usize, TimeFocusError> {
    let due = store
        .prayer_pauses_due(now, PRAYER_AUTO_PAUSE_MAX_MINUTES)
        .await?;
    let mut resumed = 0_usize;
    for candidate in due {
        let Some(highlight_id) = candidate.highlight_id else {
            continue;
        };
        let key = format!("prayer-auto-resume-{}", candidate.session_id);
        let Some(session) = store
            .start_laser(candidate.user_id, highlight_id, &candidate.mode, &key)
            .await?
        else {
            continue;
        };
        events
            .publish(
                candidate.user_id,
                TimeFocusEvent::LaserStateChanged {
                    session_id: session.id,
                    active: true,
                    mode: session.mode.clone(),
                    pause_kind: None,
                },
            )
            .await;
        resumed += 1;
    }
    Ok(resumed)
}

/// Spawns the background ticker (60s). Errors are logged, never fatal.
pub fn spawn_prayer_resume_runtime(
    store: Arc<PgTimeFocusStore>,
    events: Arc<dyn TimeFocusEventPublisher>,
) {
    tokio::spawn(async move {
        let mut ticker = tokio::time::interval(PRAYER_RESUME_TICK);
        loop {
            ticker.tick().await;
            match resume_prayer_pauses(&store, &events, Utc::now()).await {
                Ok(0) => {}
                Ok(count) => tracing::info!(count, "prayer auto-pause resumed sessions"),
                Err(error) => tracing::warn!(%error, "prayer auto-resume tick failed"),
            }
        }
    });
}
