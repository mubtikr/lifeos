//! SQLx adapter for the TASK-107 Laser sync surfaces: the opt-in
//! `prayer_auto_pause` rule (`calendar_auto_rules`), the drift-banner
//! context (today's Highlight + Anti-Vision excerpt) and APNs device tokens.
//! Every statement is tenanted on `user_id` except the cross-tenant
//! auto-resume scan, which joins only by session row and emits per-owner.

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::time_focus::ports::{DriftContext, DuePrayerPause, LaserSyncStore};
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
        let rows = sqlx::query_as::<_, DuePrayerRow>(
            "SELECT s.user_id, s.id, s.highlight_id, s.mode FROM laser_sessions s \
             WHERE s.pause_kind = 'prayer' AND s.ended_at IS NOT NULL \
               AND s.ended_at + make_interval(mins => $2::int) <= $1 \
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
