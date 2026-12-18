//! SQLx adapter for the TASK-107 Laser sync surfaces: the opt-in
//! `prayer_auto_pause` rule (`calendar_auto_rules`), the drift-banner
//! context (today's Highlight + Anti-Vision excerpt) and APNs device tokens.
//! Every statement is tenanted on `user_id` except the cross-tenant
//! auto-resume scan, which joins only by session row and emits per-owner.

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::time_focus::ports::{
    BypassEventOutcome, BypassEventRecord, DriftContext, DriftEventOutcome, DriftEventRecord,
    DriftSettings, DuePrayerPause, LaserSyncStore, NewBypassEvent, NewDriftEvent,
    PrayerPauseCandidate,
};
use lifeos_application::time_focus::TimeFocusError;
use lifeos_domain::time_focus::HighlightStatus;
use uuid::Uuid;

use super::store::PgTimeFocusStore;

#[derive(sqlx::FromRow)]
struct DuePrayerRow {
    user_id: Uuid,
    id: Uuid,
    highlight_id: Option<Uuid>,
    mode: String,
}

#[derive(sqlx::FromRow)]
struct DriftSettingsRow {
    enabled: bool,
    sensitivity: String,
    grace_minutes: i32,
    updated_at: DateTime<Utc>,
}

impl From<DriftSettingsRow> for DriftSettings {
    fn from(row: DriftSettingsRow) -> Self {
        Self {
            enabled: row.enabled,
            sensitivity: row.sensitivity,
            grace_minutes: row.grace_minutes,
            updated_at: row.updated_at,
        }
    }
}

#[derive(sqlx::FromRow)]
struct BypassEventRow {
    id: Uuid,
    session_id: Option<Uuid>,
    client_event_id: String,
    channel: String,
    domain: Option<String>,
    statement: Option<String>,
    emergency_reason: Option<String>,
    occurred_at: DateTime<Utc>,
    created_at: DateTime<Utc>,
}

impl From<BypassEventRow> for BypassEventRecord {
    fn from(row: BypassEventRow) -> Self {
        Self {
            id: row.id,
            session_id: row.session_id,
            client_event_id: row.client_event_id,
            channel: row.channel,
            domain: row.domain,
            statement: row.statement,
            emergency_reason: row.emergency_reason,
            occurred_at: row.occurred_at,
            created_at: row.created_at,
        }
    }
}

const BYPASS_EVENT_COLUMNS: &str = "id, session_id, client_event_id, channel, domain, \
                                     statement, emergency_reason, occurred_at, created_at";

#[derive(sqlx::FromRow)]
struct DriftEventRow {
    id: Uuid,
    client_event_id: String,
    event_type: String,
    domain: Option<String>,
    drift_minutes: Option<f64>,
    occurred_at: DateTime<Utc>,
    created_at: DateTime<Utc>,
}

impl From<DriftEventRow> for DriftEventRecord {
    fn from(row: DriftEventRow) -> Self {
        Self {
            id: row.id,
            client_event_id: row.client_event_id,
            event_type: row.event_type,
            domain: row.domain,
            drift_minutes: row.drift_minutes,
            occurred_at: row.occurred_at,
            created_at: row.created_at,
        }
    }
}

#[derive(sqlx::FromRow)]
struct PrayerPauseCandidateRow {
    user_id: Uuid,
    latitude: f64,
    longitude: f64,
    utc_offset_seconds: i32,
    timezone: String,
    session_id: Uuid,
    mode: String,
    last_prayer_pause_at: Option<DateTime<Utc>>,
}

/// `calendar_auto_rules.rule_type` value for Prayer Auto-Pause.
pub const PRAYER_AUTO_PAUSE_RULE: &str = "prayer_auto_pause";

/// Maximum characters returned in the Anti-Vision excerpt.
pub const MAX_ANTI_VISION_EXCERPT_CHARS: usize = 280;

#[async_trait]
impl LaserSyncStore for PgTimeFocusStore {
    async fn prayer_auto_pause_enabled(&self, user_id: Uuid) -> Result<bool, TimeFocusError> {
        let enabled: Option<bool> = sqlx::query_scalar(
            "SELECT enabled FROM calendar_auto_rules \
             WHERE user_id = $1::uuid AND rule_type = $2 \
             ORDER BY updated_at DESC LIMIT 1",
        )
        .bind(user_id)
        .bind(PRAYER_AUTO_PAUSE_RULE)
        .fetch_optional(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        Ok(enabled.unwrap_or(false))
    }

    async fn set_prayer_auto_pause(
        &self,
        user_id: Uuid,
        enabled: bool,
    ) -> Result<bool, TimeFocusError> {
        sqlx::query(
            "WITH updated AS ( \
                 UPDATE calendar_auto_rules SET enabled = $2, updated_at = NOW() \
                 WHERE id = ( \
                     SELECT id FROM calendar_auto_rules \
                     WHERE user_id = $1::uuid AND rule_type = $3 \
                     ORDER BY updated_at DESC LIMIT 1 \
                 ) \
                 RETURNING id \
             ) \
             INSERT INTO calendar_auto_rules (user_id, rule_type, enabled, buffer_minutes) \
             SELECT $1::uuid, $3, $2, 0 \
             WHERE NOT EXISTS (SELECT 1 FROM updated)",
        )
        .bind(user_id)
        .bind(enabled)
        .bind(PRAYER_AUTO_PAUSE_RULE)
        .execute(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        Ok(enabled)
    }

    async fn drift_context(
        &self,
        user_id: Uuid,
        today: NaiveDate,
    ) -> Result<DriftContext, TimeFocusError> {
        let highlight: Option<(String, String, Option<DateTime<Utc>>)> = sqlx::query_as(
            "SELECT title, status, scheduled_end FROM daily_highlights \
             WHERE user_id = $1::uuid AND date = $2 LIMIT 1",
        )
        .bind(user_id)
        .bind(today)
        .fetch_optional(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        let narrative: Option<String> = sqlx::query_scalar::<_, Option<String>>(
            "SELECT anti_vision_narrative FROM identity_profiles \
             WHERE user_id = $1::uuid LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(self.pool())
        .await
        .map_err(TimeFocusError::store)?
        .flatten();
        let (highlight_title, highlight_incomplete, highlight_scheduled_end) = match highlight {
            Some((title, status, scheduled_end)) => {
                let incomplete = HighlightStatus::parse(&status) == Some(HighlightStatus::Locked);
                (Some(title), incomplete, scheduled_end)
            }
            None => (None, false, None),
        };
        let drift_secs: i64 = sqlx::query_scalar(
            "SELECT COALESCE(SUM(a.duration_sec), 0)::bigint FROM activity_sessions a \
             JOIN users u ON u.id = a.user_id \
             WHERE a.user_id = $1::uuid AND a.focus_class = 'drift' \
               AND (a.started_at AT TIME ZONE u.timezone)::date = $2::date",
        )
        .bind(user_id)
        .bind(today)
        .fetch_one(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        let sanitized_domain: Option<String> = sqlx::query_scalar(
            "SELECT sanitized_domain FROM activity_sessions \
             WHERE user_id = $1::uuid AND sanitized_domain IS NOT NULL \
               AND sanitized_domain <> '' \
             ORDER BY started_at DESC LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        let active_laser_mode: Option<String> = sqlx::query_scalar(
            "SELECT mode FROM laser_sessions \
             WHERE user_id = $1::uuid AND ended_at IS NULL \
             ORDER BY started_at DESC LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        Ok(DriftContext {
            highlight_title,
            highlight_incomplete,
            highlight_scheduled_end,
            anti_vision_excerpt: narrative.as_deref().and_then(excerpt),
            drift_minutes: drift_secs / 60,
            sanitized_domain,
            laser_active: active_laser_mode.is_some(),
            mode: active_laser_mode,
            generated_at: Utc::now(),
        })
    }

    async fn apns_tokens(&self, user_id: Uuid) -> Result<Vec<String>, TimeFocusError> {
        sqlx::query_scalar(
            "SELECT apns_token FROM devices \
             WHERE user_id = $1::uuid AND platform = 'ios' \
               AND apns_token IS NOT NULL AND apns_token <> '' \
             ORDER BY last_seen_at DESC NULLS LAST LIMIT 5",
        )
        .bind(user_id)
        .fetch_all(self.pool())
        .await
        .map_err(TimeFocusError::store)
    }

    async fn prayer_pauses_due(
        &self,
        now: DateTime<Utc>,
        max_pause_minutes: i64,
    ) -> Result<Vec<DuePrayerPause>, TimeFocusError> {
        let minutes = i32::try_from(max_pause_minutes).unwrap_or(20);
        // Review fix: only resume when today's Highlight is still locked in
        // the user's timezone and Prayer Auto-Pause is still enabled.
        let rows = sqlx::query_as::<_, DuePrayerRow>(
            "SELECT s.user_id, s.id, s.highlight_id, s.mode FROM laser_sessions s \
             JOIN daily_highlights h \
               ON h.id = s.highlight_id AND h.user_id = s.user_id \
             JOIN users u ON u.id = s.user_id \
             WHERE s.pause_kind = 'prayer' AND s.ended_at IS NOT NULL \
               AND s.ended_at + make_interval(mins => $2::int) <= $1 \
               AND h.status = 'locked' \
               AND h.date = ($1 AT TIME ZONE u.timezone)::date \
               AND EXISTS ( \
                   SELECT 1 FROM calendar_auto_rules r \
                   WHERE r.user_id = s.user_id \
                     AND r.rule_type = 'prayer_auto_pause' \
                     AND r.enabled \
               ) \
               AND NOT EXISTS ( \
                   SELECT 1 FROM laser_sessions newer \
                   WHERE newer.user_id = s.user_id \
                     AND (newer.started_at > s.started_at \
                          OR (newer.started_at = s.started_at AND newer.id <> s.id)) \
               ) \
             ORDER BY s.ended_at ASC",
        )
        .bind(now)
        .bind(minutes)
        .fetch_all(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        Ok(rows
            .into_iter()
            .map(|row| DuePrayerPause {
                user_id: row.user_id,
                session_id: row.id,
                highlight_id: row.highlight_id,
                mode: row.mode,
            })
            .collect())
    }

    async fn set_prayer_location(
        &self,
        user_id: Uuid,
        latitude: f64,
        longitude: f64,
        utc_offset_seconds: i32,
    ) -> Result<(), TimeFocusError> {
        sqlx::query(
            "WITH updated AS ( \
                 UPDATE calendar_auto_rules \
                 SET latitude = $2, longitude = $3, utc_offset_seconds = $4, \
                     updated_at = NOW() \
                 WHERE id = ( \
                     SELECT id FROM calendar_auto_rules \
                     WHERE user_id = $1::uuid AND rule_type = $5 \
                     ORDER BY updated_at DESC LIMIT 1 \
                 ) \
                 RETURNING id \
             ) \
             INSERT INTO calendar_auto_rules \
                 (user_id, rule_type, enabled, buffer_minutes, \
                  latitude, longitude, utc_offset_seconds) \
             SELECT $1::uuid, $5, FALSE, 0, $2, $3, $4 \
             WHERE NOT EXISTS (SELECT 1 FROM updated)",
        )
        .bind(user_id)
        .bind(latitude)
        .bind(longitude)
        .bind(utc_offset_seconds)
        .bind(PRAYER_AUTO_PAUSE_RULE)
        .execute(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        Ok(())
    }

    async fn prayer_location_consent(&self, user_id: Uuid) -> Result<Option<bool>, TimeFocusError> {
        sqlx::query_scalar("SELECT location_consent FROM prayer_settings WHERE user_id = $1::uuid")
            .bind(user_id)
            .fetch_optional(self.pool())
            .await
            .map_err(TimeFocusError::store)
    }

    async fn drift_settings(&self, user_id: Uuid) -> Result<DriftSettings, TimeFocusError> {
        if let Some(row) = sqlx::query_as::<_, DriftSettingsRow>(
            "SELECT enabled, sensitivity, grace_minutes, updated_at \
             FROM laser_drift_settings WHERE user_id = $1::uuid",
        )
        .bind(user_id)
        .fetch_optional(self.pool())
        .await
        .map_err(TimeFocusError::store)?
        {
            return Ok(row.into());
        }
        sqlx::query(
            "INSERT INTO laser_drift_settings (user_id) VALUES ($1::uuid) \
             ON CONFLICT (user_id) DO NOTHING",
        )
        .bind(user_id)
        .execute(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        let row = sqlx::query_as::<_, DriftSettingsRow>(
            "SELECT enabled, sensitivity, grace_minutes, updated_at \
             FROM laser_drift_settings WHERE user_id = $1::uuid",
        )
        .bind(user_id)
        .fetch_one(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        Ok(row.into())
    }

    async fn set_drift_settings(
        &self,
        user_id: Uuid,
        enabled: bool,
        sensitivity: &str,
        grace_minutes: i32,
    ) -> Result<DriftSettings, TimeFocusError> {
        let row = sqlx::query_as::<_, DriftSettingsRow>(
            "INSERT INTO laser_drift_settings \
                 (user_id, enabled, sensitivity, grace_minutes, updated_at) \
             VALUES ($1::uuid, $2, $3, $4, NOW()) \
             ON CONFLICT (user_id) DO UPDATE SET \
                 enabled = EXCLUDED.enabled, \
                 sensitivity = EXCLUDED.sensitivity, \
                 grace_minutes = EXCLUDED.grace_minutes, \
                 updated_at = NOW() \
             RETURNING enabled, sensitivity, grace_minutes, updated_at",
        )
        .bind(user_id)
        .bind(enabled)
        .bind(sensitivity)
        .bind(grace_minutes)
        .fetch_one(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        Ok(row.into())
    }

    async fn record_bypass_event(
        &self,
        user_id: Uuid,
        new: &NewBypassEvent,
    ) -> Result<BypassEventOutcome, TimeFocusError> {
        if let Some(existing) =
            find_bypass_event(self.pool(), user_id, &new.client_event_id).await?
        {
            return Ok(BypassEventOutcome {
                event: existing,
                persisted: false,
            });
        }
        let session_id: Option<Uuid> = sqlx::query_scalar(
            "SELECT id FROM laser_sessions \
             WHERE user_id = $1::uuid AND ended_at IS NULL \
             ORDER BY started_at DESC LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        let id = Uuid::new_v4();
        let sql = format!(
            "INSERT INTO laser_bypass_events \
                 (id, user_id, session_id, client_event_id, channel, domain, \
                  statement, emergency_reason, occurred_at, created_at) \
             VALUES ($1::uuid, $2::uuid, $3::uuid, $4, $5, $6, $7, $8, $9, NOW()) \
             ON CONFLICT (user_id, client_event_id) DO NOTHING \
             RETURNING {BYPASS_EVENT_COLUMNS}"
        );
        let inserted = sqlx::query_as::<_, BypassEventRow>(sqlx::AssertSqlSafe(sql))
            .bind(id)
            .bind(user_id)
            .bind(session_id)
            .bind(&new.client_event_id)
            .bind(&new.channel)
            .bind(new.domain.as_deref())
            .bind(new.statement.as_deref())
            .bind(new.emergency_reason.as_deref())
            .bind(new.occurred_at)
            .fetch_optional(self.pool())
            .await
            .map_err(TimeFocusError::store)?;
        if let Some(row) = inserted {
            return Ok(BypassEventOutcome {
                event: row.into(),
                persisted: true,
            });
        }
        let existing = find_bypass_event(self.pool(), user_id, &new.client_event_id)
            .await?
            .ok_or_else(|| TimeFocusError::store("bypass event vanished after conflict"))?;
        Ok(BypassEventOutcome {
            event: existing,
            persisted: false,
        })
    }

    async fn list_bypass_events(
        &self,
        user_id: Uuid,
        from: DateTime<Utc>,
        to: DateTime<Utc>,
    ) -> Result<Vec<BypassEventRecord>, TimeFocusError> {
        let sql = format!(
            "SELECT {BYPASS_EVENT_COLUMNS} FROM laser_bypass_events \
             WHERE user_id = $1::uuid AND occurred_at >= $2 AND occurred_at <= $3 \
             ORDER BY occurred_at DESC, created_at DESC"
        );
        let rows = sqlx::query_as::<_, BypassEventRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(from)
            .bind(to)
            .fetch_all(self.pool())
            .await
            .map_err(TimeFocusError::store)?;
        Ok(rows.into_iter().map(BypassEventRecord::from).collect())
    }

    async fn record_drift_event(
        &self,
        user_id: Uuid,
        new: &NewDriftEvent,
    ) -> Result<DriftEventOutcome, TimeFocusError> {
        if let Some(existing) = find_drift_event(self.pool(), user_id, &new.client_event_id).await?
        {
            return Ok(DriftEventOutcome {
                event: existing,
                persisted: false,
            });
        }
        let inserted = sqlx::query_as::<_, DriftEventRow>(
            "INSERT INTO laser_drift_events \
                 (id, user_id, client_event_id, event_type, domain, drift_minutes, \
                  occurred_at, created_at) \
             VALUES ($1::uuid, $2::uuid, $3, $4, $5, $6, $7, NOW()) \
             ON CONFLICT (user_id, client_event_id) DO NOTHING \
             RETURNING id, client_event_id, event_type, domain, drift_minutes, \
                       occurred_at, created_at",
        )
        .bind(Uuid::new_v4())
        .bind(user_id)
        .bind(&new.client_event_id)
        .bind(&new.event_type)
        .bind(new.domain.as_deref())
        .bind(new.drift_minutes)
        .bind(new.occurred_at)
        .fetch_optional(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        if let Some(row) = inserted {
            return Ok(DriftEventOutcome {
                event: row.into(),
                persisted: true,
            });
        }
        let existing = find_drift_event(self.pool(), user_id, &new.client_event_id)
            .await?
            .ok_or_else(|| TimeFocusError::store("drift event vanished after conflict"))?;
        Ok(DriftEventOutcome {
            event: existing,
            persisted: false,
        })
    }

    async fn prayer_pause_candidates(&self) -> Result<Vec<PrayerPauseCandidate>, TimeFocusError> {
        let rows = sqlx::query_as::<_, PrayerPauseCandidateRow>(
            "SELECT s.user_id, r.latitude, r.longitude, r.utc_offset_seconds, \
                    u.timezone, s.id AS session_id, s.mode, \
                    (SELECT MAX(p.ended_at) FROM laser_sessions p \
                     WHERE p.user_id = s.user_id AND p.pause_kind = 'prayer') \
                        AS last_prayer_pause_at \
             FROM laser_sessions s \
             JOIN users u ON u.id = s.user_id \
             JOIN calendar_auto_rules r \
               ON r.user_id = s.user_id \
              AND r.rule_type = $1 AND r.enabled \
             WHERE s.ended_at IS NULL \
               AND r.latitude IS NOT NULL \
               AND r.longitude IS NOT NULL \
               AND r.utc_offset_seconds IS NOT NULL",
        )
        .bind(PRAYER_AUTO_PAUSE_RULE)
        .fetch_all(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        Ok(rows
            .into_iter()
            .map(|row| PrayerPauseCandidate {
                user_id: row.user_id,
                latitude: row.latitude,
                longitude: row.longitude,
                utc_offset_seconds: row.utc_offset_seconds,
                timezone: row.timezone,
                session_id: row.session_id,
                mode: row.mode,
                last_prayer_pause_at: row.last_prayer_pause_at,
            })
            .collect())
    }
}

async fn find_bypass_event(
    pool: &sqlx::PgPool,
    user_id: Uuid,
    client_event_id: &str,
) -> Result<Option<BypassEventRecord>, TimeFocusError> {
    let sql = format!(
        "SELECT {BYPASS_EVENT_COLUMNS} FROM laser_bypass_events \
         WHERE user_id = $1::uuid AND client_event_id = $2"
    );
    let row = sqlx::query_as::<_, BypassEventRow>(sqlx::AssertSqlSafe(sql))
        .bind(user_id)
        .bind(client_event_id)
        .fetch_optional(pool)
        .await
        .map_err(TimeFocusError::store)?;
    Ok(row.map(BypassEventRecord::from))
}

async fn find_drift_event(
    pool: &sqlx::PgPool,
    user_id: Uuid,
    client_event_id: &str,
) -> Result<Option<DriftEventRecord>, TimeFocusError> {
    let row = sqlx::query_as::<_, DriftEventRow>(
        "SELECT id, client_event_id, event_type, domain, drift_minutes, \
                occurred_at, created_at \
         FROM laser_drift_events WHERE user_id = $1::uuid AND client_event_id = $2",
    )
    .bind(user_id)
    .bind(client_event_id)
    .fetch_optional(pool)
    .await
    .map_err(TimeFocusError::store)?;
    Ok(row.map(DriftEventRecord::from))
}

/// Collapses whitespace and truncates to the banner excerpt budget.
fn excerpt(raw: &str) -> Option<String> {
    let collapsed = raw.split_whitespace().collect::<Vec<_>>().join(" ");
    if collapsed.is_empty() {
        return None;
    }
    let excerpt: String = collapsed
        .chars()
        .take(MAX_ANTI_VISION_EXCERPT_CHARS)
        .collect();
    Some(excerpt)
}
