//! Read adapters feeding the readiness engine: the rolling biometric window
//! and `prescription_critical` regimen misses (TASK-302).
//!
//! Every statement filters on `user_id = $1` (Doc 08 §4 tenancy rule).

use async_trait::async_trait;
use chrono::{Duration, NaiveDate, NaiveTime, TimeZone, Utc};
use lifeos_application::health_habits::ports::{
    ReadinessWindowPort, RegimenCompliancePort, RegimenMiss,
};
use lifeos_application::health_habits::HealthError;
use lifeos_domain::health_habits::{
    DailyHrv, DailyRhr, ReadinessWindow, SleepNight, BASELINE_DAYS,
};
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed rolling-window adapter.
pub struct PgReadinessWindowRepository {
    pool: PgPool,
}

impl PgReadinessWindowRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct NightRow {
    night_date: NaiveDate,
    restorative_hours: f64,
    deep_rem_hours: f64,
    onset_minute: i32,
    wake_minute: i32,
}

#[derive(sqlx::FromRow)]
struct DailyMetricRow {
    day: NaiveDate,
    value: f64,
}

/// Converts a whole-hours quantity into rounded minutes (fit is bounded by 24h).
#[allow(clippy::cast_possible_truncation)]
fn hours_to_minutes(hours: f64) -> i32 {
    (hours * 60.0).round() as i32
}

/// Keeps rows inside the rolling seven-day window ending at `as_of`.
fn within_window(as_of: NaiveDate, date: NaiveDate) -> bool {
    let age = as_of.signed_duration_since(date).num_days();
    let limit = i64::try_from(BASELINE_DAYS).unwrap_or(7);
    (0..limit).contains(&age)
}

#[async_trait]
impl ReadinessWindowPort for PgReadinessWindowRepository {
    async fn load_window(
        &self,
        user_id: Uuid,
        as_of: NaiveDate,
    ) -> Result<ReadinessWindow, HealthError> {
        // Widen the timestamp range by a full timezone offset on each side;
        // the exact rolling window is enforced in Rust on local dates.
        let start = Utc.from_utc_datetime(&(as_of - Duration::days(9)).and_time(NaiveTime::MIN));
        let end = Utc.from_utc_datetime(&(as_of + Duration::days(2)).and_time(NaiveTime::MIN));

        let nights: Vec<NightRow> = sqlx::query_as(
            "WITH local_samples AS ( \
                 SELECT b.metric_type, b.value, \
                        (b.recorded_at AT TIME ZONE u.timezone) AS local_ts \
                 FROM biometric_samples b \
                 JOIN users u ON u.id = b.user_id \
                 WHERE b.user_id = $1::uuid \
                   AND b.metric_type IN ( \
                       'sleep_stage_core', 'sleep_stage_deep', \
                       'sleep_stage_rem', 'sleep_stage_awake') \
                   AND b.recorded_at >= $2::timestamptz \
                   AND b.recorded_at < $3::timestamptz \
             ) \
             SELECT \
                 (local_ts + CASE WHEN EXTRACT(HOUR FROM local_ts) >= 18 \
                     THEN INTERVAL '1 day' ELSE INTERVAL '0 days' END)::date AS night_date, \
                 COALESCE(SUM(CASE WHEN metric_type IN ( \
                     'sleep_stage_core', 'sleep_stage_deep', 'sleep_stage_rem') \
                     THEN value ELSE 0 END), 0)::double precision AS restorative_hours, \
                 COALESCE(SUM(CASE WHEN metric_type IN ( \
                     'sleep_stage_deep', 'sleep_stage_rem') \
                     THEN value ELSE 0 END), 0)::double precision AS deep_rem_hours, \
                 (EXTRACT(HOUR FROM MIN(local_ts)) * 60 \
                     + EXTRACT(MINUTE FROM MIN(local_ts)))::int AS onset_minute, \
                 (EXTRACT(HOUR FROM MAX(local_ts)) * 60 \
                     + EXTRACT(MINUTE FROM MAX(local_ts)))::int AS wake_minute \
             FROM local_samples \
             GROUP BY 1",
        )
        .bind(user_id)
        .bind(start)
        .bind(end)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;

        let hrv: Vec<DailyMetricRow> = sqlx::query_as(
            "SELECT ((b.recorded_at AT TIME ZONE u.timezone)::date) AS day, \
                    COALESCE(AVG(b.value), 0)::double precision AS value \
             FROM biometric_samples b \
             JOIN users u ON u.id = b.user_id \
             WHERE b.user_id = $1::uuid \
               AND b.metric_type = 'hrv_rmssd' \
               AND b.recorded_at >= $2::timestamptz \
               AND b.recorded_at < $3::timestamptz \
             GROUP BY 1",
        )
        .bind(user_id)
        .bind(start)
        .bind(end)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;

        let rhr: Vec<DailyMetricRow> = sqlx::query_as(
            "SELECT ((b.recorded_at AT TIME ZONE u.timezone)::date) AS day, \
                    COALESCE(AVG(b.value), 0)::double precision AS value \
             FROM biometric_samples b \
             JOIN users u ON u.id = b.user_id \
             WHERE b.user_id = $1::uuid \
               AND b.metric_type = 'resting_heart_rate' \
               AND b.recorded_at >= $2::timestamptz \
               AND b.recorded_at < $3::timestamptz \
             GROUP BY 1",
        )
        .bind(user_id)
        .bind(start)
        .bind(end)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;

        let nights = nights
            .into_iter()
            .filter(|row| within_window(as_of, row.night_date))
            .map(|row| SleepNight {
                date: row.night_date,
                restorative_minutes: hours_to_minutes(row.restorative_hours),
                deep_rem_minutes: hours_to_minutes(row.deep_rem_hours),
                onset_minute: i16::try_from(row.onset_minute).ok(),
                wake_minute: i16::try_from(row.wake_minute).ok(),
            })
            .collect();
        let hrv = hrv
            .into_iter()
            .filter(|row| within_window(as_of, row.day))
            .map(|row| DailyHrv {
                date: row.day,
                rmssd_ms: row.value,
            })
            .collect();
        let rhr = rhr
            .into_iter()
            .filter(|row| within_window(as_of, row.day))
            .map(|row| DailyRhr {
                date: row.day,
                bpm: row.value,
            })
            .collect();

        Ok(ReadinessWindow { nights, hrv, rhr })
    }

    async fn user_timezone(&self, user_id: Uuid) -> Result<String, HealthError> {
        let timezone: Option<String> =
            sqlx::query_scalar("SELECT timezone FROM users WHERE id = $1::uuid")
                .bind(user_id)
                .fetch_optional(&self.pool)
                .await
                .map_err(HealthError::store)?;
        Ok(timezone
            .filter(|value| !value.trim().is_empty())
            .unwrap_or_else(|| "UTC".to_owned()))
    }
}

/// SQLx-backed miss reader for `prescription_critical` regimens.
pub struct PgRegimenComplianceRepository {
    pool: PgPool,
}

impl PgRegimenComplianceRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct RegimenMissRow {
    regimen_id: Uuid,
    name: String,
}

#[async_trait]
impl RegimenCompliancePort for PgRegimenComplianceRepository {
    async fn missed_critical_regimens(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Vec<RegimenMiss>, HealthError> {
        let rows: Vec<RegimenMissRow> = sqlx::query_as(
            "SELECT DISTINCT rl.regimen_id, r.name \
             FROM regimen_logs rl \
             JOIN health_regimens r \
               ON r.id = rl.regimen_id AND r.user_id = rl.user_id \
             JOIN users u ON u.id = rl.user_id \
             WHERE rl.user_id = $1::uuid \
               AND r.regimen_type = 'prescription_critical' \
               AND r.active = TRUE \
               AND rl.status = 'missed' \
               AND (rl.scheduled_for AT TIME ZONE u.timezone)::date = $2::date",
        )
        .bind(user_id)
        .bind(date)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(rows
            .into_iter()
            .map(|row| RegimenMiss {
                regimen_id: row.regimen_id,
                name: row.name,
            })
            .collect())
    }
}
