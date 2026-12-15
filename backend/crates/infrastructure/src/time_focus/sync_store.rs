//! SQLx adapter for the TASK-107 Laser sync surfaces: the opt-in
//! `prayer_auto_pause` rule (`calendar_auto_rules`), the drift-banner
//! context (today's Highlight + Anti-Vision excerpt) and APNs device tokens.
//! Every statement is tenanted on `user_id` except the cross-tenant
//! auto-resume scan, which joins only by session row and emits per-owner.

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::time_focus::ports::{
    DriftContext, DuePrayerPause, LaserSyncStore, PrayerPauseCandidate,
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
        let highlight: Option<(String, String)> = sqlx::query_as(
            "SELECT title, status FROM daily_highlights \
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
        let (highlight_title, highlight_incomplete) = match highlight {
            Some((title, status)) => {
                let incomplete = HighlightStatus::parse(&status) == Some(HighlightStatus::Locked);
                (Some(title), incomplete)
            }
            None => (None, false),
        };
        Ok(DriftContext {
            highlight_title,
            highlight_incomplete,
            anti_vision_excerpt: narrative.as_deref().and_then(excerpt),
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
