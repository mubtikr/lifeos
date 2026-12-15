//! Server-side Adhan Prayer Auto-Pause job (TASK-107 AC2, review fix).
//!
//! Runs every 60s: for each user with an active Laser session, an enabled
//! `prayer_auto_pause` rule and stored prayer coordinates, it computes the
//! day's prayer times locally (Doc 02 §6.2), and when `now` falls just after
//! an Adhan it performs the same clean pause as `POST /api/v1/laser/prayer-pause`
//! (no bypass penalty, `pause_kind='prayer'`, `laser.sync` emitted). Because
//! it lives on the server, the pause fires even while the iPhone is locked.

use std::sync::Arc;
use std::time::Duration;

use chrono::{DateTime, NaiveDate, TimeZone, Utc};
use chrono_tz::Tz;
use lifeos_application::time_focus::ports::{LaserStore, LaserSyncStore};
use lifeos_application::time_focus::{TimeFocusError, TimeFocusEvent, TimeFocusEventPublisher};
use lifeos_domain::prayer::{
    CalculationMethod, Coordinates, PrayerSchedule, PrayerTimes, UtcOffsetSeconds,
};
use lifeos_domain::time_focus::PauseKind;

use super::store::PgTimeFocusStore;

/// Job tick interval.
pub const PRAYER_ADHAN_TICK: Duration = Duration::from_secs(60);

/// How long after an Adhan instant the job still pauses (covers one tick).
const ADHAN_CATCHUP_SECS: i64 = 90;

/// Dedupe window around an Adhan for a prior prayer pause.
const ADHAN_DEDUPE_SECS: i64 = 300;

/// Resumes every due prayer pause once; returns how many sessions resumed.
///
/// # Errors
///
/// Propagates storage failures from the scan or the pause write.
pub async fn auto_pause_at_adhan(
    store: &PgTimeFocusStore,
    events: &Arc<dyn TimeFocusEventPublisher>,
    now: DateTime<Utc>,
) -> Result<usize, TimeFocusError> {
    let candidates = store.prayer_pause_candidates().await?;
    let mut paused = 0_usize;
    for candidate in candidates {
        let Ok(coordinates) = Coordinates::new(candidate.latitude, candidate.longitude) else {
            continue;
        };
        let Ok(offset) = UtcOffsetSeconds::new(i64::from(candidate.utc_offset_seconds)) else {
            continue;
        };
        let zone = candidate.timezone.parse::<Tz>().unwrap_or(chrono_tz::UTC);
        let local_date = now.with_timezone(&zone).date_naive();
        let schedule = PrayerSchedule::for_date(local_date);
        let Ok(times) =
            schedule.times(coordinates, local_date, offset, CalculationMethod::Egyptian)
        else {
            continue;
        };
        let Some((prayer_name, adhan_utc)) =
            current_adhan(local_date, &times, candidate.utc_offset_seconds, now)
        else {
            continue;
        };
        if candidate
            .last_prayer_pause_at
            .is_some_and(|last| (last - adhan_utc).num_seconds().abs() < ADHAN_DEDUPE_SECS)
        {
            continue;
        }
        let key = format!("prayer-adhan-{local_date}-{prayer_name}");
        let Some(session) = store
            .pause_laser(
                candidate.user_id,
                candidate.session_id,
                &key,
                PauseKind::Prayer,
            )
            .await?
        else {
            continue;
        };
        events
            .publish(
                candidate.user_id,
                TimeFocusEvent::LaserStateChanged {
                    session_id: session.id,
                    active: false,
                    mode: session.mode.clone(),
                    pause_kind: Some(PauseKind::Prayer),
                },
            )
            .await;
        paused += 1;
    }
    Ok(paused)
}

/// Returns the prayer name + UTC Adhan instant when `now` is within the
/// catch-up window after one of the day's five prayers.
fn current_adhan(
    local_date: NaiveDate,
    times: &PrayerTimes,
    utc_offset_seconds: i32,
    now: DateTime<Utc>,
) -> Option<(&'static str, DateTime<Utc>)> {
    let midnight = local_date.and_hms_opt(0, 0, 0)?;
    let midnight_utc =
        Utc.from_utc_datetime(&midnight) - chrono::Duration::seconds(i64::from(utc_offset_seconds));
    let anchors: [(&'static str, u16); 5] = [
        ("fajr", times.fajr),
        ("dhuhr", times.dhuhr),
        ("asr", times.asr),
        ("maghrib", times.maghrib),
        ("isha", times.isha),
    ];
    anchors.into_iter().find_map(|(name, minutes)| {
        let adhan_utc = midnight_utc + chrono::Duration::minutes(i64::from(minutes));
        let delta = (now - adhan_utc).num_seconds();
        (0..=ADHAN_CATCHUP_SECS)
            .contains(&delta)
            .then_some((name, adhan_utc))
    })
}

/// Spawns the background Adhan ticker (60s). Errors are logged, never fatal.
pub fn spawn_prayer_auto_pause_runtime(
    store: Arc<PgTimeFocusStore>,
    events: Arc<dyn TimeFocusEventPublisher>,
) {
    tokio::spawn(async move {
        let mut ticker = tokio::time::interval(PRAYER_ADHAN_TICK);
        loop {
            ticker.tick().await;
            match auto_pause_at_adhan(&store, &events, Utc::now()).await {
                Ok(0) => {}
                Ok(count) => tracing::info!(count, "prayer auto-pause paused sessions at Adhan"),
                Err(error) => tracing::warn!(%error, "prayer auto-pause tick failed"),
            }
        }
    });
}
