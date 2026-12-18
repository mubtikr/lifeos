//! SQLx-backed time/focus store (Doc 07 §2 Module 2 tables; every statement is
//! tenanted on `user_id`).

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use chrono_tz::Tz;
use lifeos_application::time_focus::ports::{
    HighlightRecord, HighlightUpdate, MemoryAnchorRecord, TimeFocusStore,
};
use lifeos_application::time_focus::TimeFocusError;
use lifeos_domain::time_focus::{
    HighlightCategory, HighlightDraft, HighlightStatus, MemoryAnchorDraft,
};
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed time/focus adapter (tenanted on every statement).
pub struct PgTimeFocusStore {
    pool: PgPool,
}

impl PgTimeFocusStore {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    /// Shared pool for the sibling telemetry/laser adapters (TASK-106).
    #[must_use]
    pub(super) const fn pool(&self) -> &PgPool {
        &self.pool
    }
}

#[derive(sqlx::FromRow)]
pub(super) struct HighlightRow {
    id: Uuid,
    date: NaiveDate,
    title: String,
    category: String,
    scheduled_start: Option<DateTime<Utc>>,
    scheduled_end: Option<DateTime<Utc>>,
    status: String,
    blocker_tag: Option<String>,
    version: i64,
    completed_at: Option<DateTime<Utc>>,
    updated_at: DateTime<Utc>,
}

impl TryFrom<HighlightRow> for HighlightRecord {
    type Error = TimeFocusError;

    fn try_from(row: HighlightRow) -> Result<Self, Self::Error> {
        let category = HighlightCategory::parse(&row.category)
            .ok_or_else(|| TimeFocusError::store(format!("unknown category: {}", row.category)))?;
        let status = HighlightStatus::parse(&row.status)
            .ok_or_else(|| TimeFocusError::store(format!("unknown status: {}", row.status)))?;
        Ok(Self {
            id: row.id,
            date: row.date,
            title: row.title,
            category,
            scheduled_start: row.scheduled_start,
            scheduled_end: row.scheduled_end,
            status,
            blocker_tag: row.blocker_tag,
            version: row.version,
            completed_at: row.completed_at,
            updated_at: row.updated_at,
        })
    }
}

#[derive(sqlx::FromRow)]
struct AnchorRow {
    id: Uuid,
    date: NaiveDate,
    sentence: String,
    photo_r2_key: Option<String>,
    energy_rating: Option<i16>,
    focus_rating: Option<i16>,
    version: i64,
    updated_at: DateTime<Utc>,
}

#[derive(sqlx::FromRow)]
struct AnchorWriteRow {
    #[sqlx(flatten)]
    anchor: AnchorRow,
    inserted: bool,
}

impl From<AnchorRow> for MemoryAnchorRecord {
    fn from(row: AnchorRow) -> Self {
        Self {
            id: row.id,
            date: row.date,
            sentence: row.sentence,
            photo_r2_key: row.photo_r2_key,
            energy_rating: row.energy_rating,
            focus_rating: row.focus_rating,
            version: row.version,
            updated_at: row.updated_at,
        }
    }
}

/// Columns returned for every Highlight read/write.
pub(super) const HIGHLIGHT_COLUMNS: &str =
    "id, date, title, category, scheduled_start, scheduled_end, \
                                 status, blocker_tag, version, completed_at, updated_at";

/// Columns returned for every Memory Anchor read/write.
const ANCHOR_COLUMNS: &str = "id, date, sentence, photo_r2_key, energy_rating, focus_rating, \
                              version, updated_at";

#[async_trait]
impl TimeFocusStore for PgTimeFocusStore {
    async fn today_in_user_timezone(&self, user_id: Uuid) -> Result<NaiveDate, TimeFocusError> {
        let timezone: Option<String> =
            sqlx::query_scalar("SELECT timezone FROM users WHERE id = $1::uuid")
                .bind(user_id)
                .fetch_optional(&self.pool)
                .await
                .map_err(TimeFocusError::store)?;
        let timezone = timezone.ok_or(TimeFocusError::NotFound("user"))?;
        let zone = timezone.parse::<Tz>().unwrap_or(chrono_tz::UTC);
        Ok(Utc::now().with_timezone(&zone).date_naive())
    }

    async fn find_highlight(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<HighlightRecord>, TimeFocusError> {
        let sql = format!(
            "SELECT {HIGHLIGHT_COLUMNS} FROM daily_highlights \
             WHERE user_id = $1::uuid AND date = $2"
        );
        let row = sqlx::query_as::<_, HighlightRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(date)
            .fetch_optional(&self.pool)
            .await
            .map_err(TimeFocusError::store)?;
        row.map(HighlightRecord::try_from).transpose()
    }

    async fn find_highlight_by_client_event(
        &self,
        user_id: Uuid,
        client_event_id: &str,
    ) -> Result<Option<HighlightRecord>, TimeFocusError> {
        let sql = format!(
            "SELECT {HIGHLIGHT_COLUMNS} FROM daily_highlights \
             WHERE user_id = $1::uuid AND client_event_id = $2"
        );
        let row = sqlx::query_as::<_, HighlightRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(client_event_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(TimeFocusError::store)?;
        row.map(HighlightRecord::try_from).transpose()
    }

    async fn lock_highlight(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        client_event_id: &str,
        draft: &HighlightDraft,
    ) -> Result<HighlightRecord, TimeFocusError> {
        let sql = format!(
            "INSERT INTO daily_highlights \
             (user_id, date, title, category, scheduled_start, scheduled_end, status, \
              blocker_tag, client_event_id, version, created_at, updated_at) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6, 'locked', $7, $8, 1, NOW(), NOW()) \
             ON CONFLICT (user_id, date) DO UPDATE SET \
               title = EXCLUDED.title, \
               category = EXCLUDED.category, \
               scheduled_start = EXCLUDED.scheduled_start, \
               scheduled_end = EXCLUDED.scheduled_end, \
               blocker_tag = EXCLUDED.blocker_tag, \
               client_event_id = EXCLUDED.client_event_id, \
               version = daily_highlights.version + 1, \
               updated_at = NOW() \
             RETURNING {HIGHLIGHT_COLUMNS}"
        );
        let row = sqlx::query_as::<_, HighlightRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(date)
            .bind(&draft.title)
            .bind(draft.category.as_str())
            .bind(draft.scheduled_start)
            .bind(draft.scheduled_end)
            .bind(draft.blocker_tag.as_deref())
            .bind(client_event_id)
            .fetch_one(&self.pool)
            .await
            .map_err(TimeFocusError::store)?;
        HighlightRecord::try_from(row)
    }

    async fn update_highlight(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        expected_version: i64,
        draft: &HighlightDraft,
        status: HighlightStatus,
    ) -> Result<HighlightUpdate, TimeFocusError> {
        let sql = format!(
            "UPDATE daily_highlights SET \
               title = $3, category = $4, scheduled_start = $5, scheduled_end = $6, \
               blocker_tag = $7, status = $8, \
               completed_at = CASE \
                 WHEN $8 = 'completed' AND completed_at IS NULL THEN NOW() \
                 ELSE completed_at END, \
               version = version + 1, updated_at = NOW() \
             WHERE user_id = $1::uuid AND date = $2 AND version = $9 \
             RETURNING {HIGHLIGHT_COLUMNS}"
        );
        let row = sqlx::query_as::<_, HighlightRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(date)
            .bind(&draft.title)
            .bind(draft.category.as_str())
            .bind(draft.scheduled_start)
            .bind(draft.scheduled_end)
            .bind(draft.blocker_tag.as_deref())
            .bind(status.as_str())
            .bind(expected_version)
            .fetch_optional(&self.pool)
            .await
            .map_err(TimeFocusError::store)?;
        if let Some(row) = row {
            return Ok(HighlightUpdate::Updated(HighlightRecord::try_from(row)?));
        }
        let latest = self
            .find_highlight(user_id, date)
            .await?
            .ok_or(TimeFocusError::NotFound("today's Highlight"))?;
        Ok(HighlightUpdate::Stale(latest))
    }

    async fn find_anchor_by_client_event(
        &self,
        user_id: Uuid,
        client_event_id: &str,
    ) -> Result<Option<MemoryAnchorRecord>, TimeFocusError> {
        let sql = format!(
            "SELECT {ANCHOR_COLUMNS} FROM memory_anchors \
             WHERE user_id = $1::uuid AND client_event_id = $2"
        );
        let row = sqlx::query_as::<_, AnchorRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(client_event_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(TimeFocusError::store)?;
        Ok(row.map(MemoryAnchorRecord::from))
    }

    async fn upsert_anchor(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        client_event_id: &str,
        draft: &MemoryAnchorDraft,
    ) -> Result<(MemoryAnchorRecord, bool), TimeFocusError> {
        let sql = format!(
            "INSERT INTO memory_anchors \
             (user_id, date, sentence, photo_r2_key, energy_rating, focus_rating, \
              client_event_id, version, created_at, updated_at) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6, $7, 1, NOW(), NOW()) \
             ON CONFLICT (user_id, date) DO UPDATE SET \
               sentence = EXCLUDED.sentence, \
               photo_r2_key = EXCLUDED.photo_r2_key, \
               energy_rating = EXCLUDED.energy_rating, \
               focus_rating = EXCLUDED.focus_rating, \
               client_event_id = EXCLUDED.client_event_id, \
               version = memory_anchors.version + 1, \
               updated_at = NOW() \
             RETURNING {ANCHOR_COLUMNS}, (xmax = 0) AS inserted"
        );
        let row = sqlx::query_as::<_, AnchorWriteRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(date)
            .bind(&draft.sentence)
            .bind(draft.photo_r2_key.as_deref())
            .bind(draft.energy_rating)
            .bind(draft.focus_rating)
            .bind(client_event_id)
            .fetch_one(&self.pool)
            .await
            .map_err(TimeFocusError::store)?;
        Ok((MemoryAnchorRecord::from(row.anchor), row.inserted))
    }

    async fn list_anchors(
        &self,
        user_id: Uuid,
        from: NaiveDate,
        to: NaiveDate,
    ) -> Result<Vec<MemoryAnchorRecord>, TimeFocusError> {
        let sql = format!(
            "SELECT {ANCHOR_COLUMNS} FROM memory_anchors \
             WHERE user_id = $1::uuid AND date BETWEEN $2 AND $3 ORDER BY date"
        );
        let rows = sqlx::query_as::<_, AnchorRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(from)
            .bind(to)
            .fetch_all(&self.pool)
            .await
            .map_err(TimeFocusError::store)?;
        Ok(rows.into_iter().map(MemoryAnchorRecord::from).collect())
    }

    async fn highlights_in_range(
        &self,
        user_id: Uuid,
        from: NaiveDate,
        to: NaiveDate,
    ) -> Result<Vec<HighlightRecord>, TimeFocusError> {
        let sql = format!(
            "SELECT {HIGHLIGHT_COLUMNS} FROM daily_highlights \
             WHERE user_id = $1::uuid AND date BETWEEN $2 AND $3 ORDER BY date"
        );
        let rows = sqlx::query_as::<_, HighlightRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(from)
            .bind(to)
            .fetch_all(&self.pool)
            .await
            .map_err(TimeFocusError::store)?;
        rows.into_iter().map(HighlightRecord::try_from).collect()
    }

    async fn find_anchor(
        &self,
        user_id: Uuid,
        anchor_id: Uuid,
    ) -> Result<Option<MemoryAnchorRecord>, TimeFocusError> {
        let sql = format!(
            "SELECT {ANCHOR_COLUMNS} FROM memory_anchors \
             WHERE user_id = $1::uuid AND id = $2::uuid"
        );
        let row = sqlx::query_as::<_, AnchorRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(anchor_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(TimeFocusError::store)?;
        Ok(row.map(MemoryAnchorRecord::from))
    }

    async fn find_anchor_by_date(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<MemoryAnchorRecord>, TimeFocusError> {
        let sql = format!(
            "SELECT {ANCHOR_COLUMNS} FROM memory_anchors \
             WHERE user_id = $1::uuid AND date = $2"
        );
        let row = sqlx::query_as::<_, AnchorRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(date)
            .fetch_optional(&self.pool)
            .await
            .map_err(TimeFocusError::store)?;
        Ok(row.map(MemoryAnchorRecord::from))
    }

    async fn update_anchor(
        &self,
        user_id: Uuid,
        anchor_id: Uuid,
        draft: &MemoryAnchorDraft,
    ) -> Result<Option<MemoryAnchorRecord>, TimeFocusError> {
        let sql = format!(
            "UPDATE memory_anchors SET \
               sentence = $3, photo_r2_key = $4, energy_rating = $5, focus_rating = $6, \
               version = version + 1, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2::uuid \
             RETURNING {ANCHOR_COLUMNS}"
        );
        let row = sqlx::query_as::<_, AnchorRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(anchor_id)
            .bind(&draft.sentence)
            .bind(draft.photo_r2_key.as_deref())
            .bind(draft.energy_rating)
            .bind(draft.focus_rating)
            .fetch_optional(&self.pool)
            .await
            .map_err(TimeFocusError::store)?;
        Ok(row.map(MemoryAnchorRecord::from))
    }

    async fn delete_anchor(&self, user_id: Uuid, anchor_id: Uuid) -> Result<bool, TimeFocusError> {
        let result =
            sqlx::query("DELETE FROM memory_anchors WHERE user_id = $1::uuid AND id = $2::uuid")
                .bind(user_id)
                .bind(anchor_id)
                .execute(&self.pool)
                .await
                .map_err(TimeFocusError::store)?;
        Ok(result.rows_affected() > 0)
    }
}
