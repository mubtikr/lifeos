//! Read-only adapters feeding the Context Assembler: the Module Snapshot
//! (identity profile + pillar floors) and recent conversation turns distilled
//! from meeting transcripts. Both tenanted and read-only.

use async_trait::async_trait;
use lifeos_application::memory::ports::{ModuleSnapshotReader, RecentTurnsReader};
use lifeos_domain::memory::MemoryError;
use sqlx::PgPool;
use uuid::Uuid;

/// Reads the user's profile + pillar floor statuses into markdown.
pub struct PgModuleSnapshotReader {
    pool: PgPool,
}

impl PgModuleSnapshotReader {
    /// Wraps a connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl ModuleSnapshotReader for PgModuleSnapshotReader {
    async fn module_snapshot(&self, user_id: Uuid) -> Result<String, MemoryError> {
        let profile: Option<(Option<String>, Option<String>, Option<Vec<String>>)> =
            sqlx::query_as(
                "SELECT active_season_name, anti_vision_narrative, identity_statements \
                 FROM identity_profiles WHERE user_id = $1::uuid \
                 ORDER BY created_at DESC, id DESC LIMIT 1",
            )
            .bind(user_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(MemoryError::store)?;
        let pillars: Vec<(String, Option<String>)> = sqlx::query_as(
            "SELECT pillar_key, current_floor_status FROM life_pillars \
             WHERE user_id = $1::uuid ORDER BY pillar_key ASC",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(MemoryError::store)?;
        let mut lines: Vec<String> = Vec::new();
        if let Some((season, anti_vision, statements)) = profile {
            if let Some(season) = season.filter(|value| !value.trim().is_empty()) {
                lines.push(format!("Active season: {season}"));
            }
            if let Some(anti_vision) = anti_vision.filter(|value| !value.trim().is_empty()) {
                lines.push(format!("Anti-vision: {anti_vision}"));
            }
            if let Some(statements) = statements {
                let joined = statements
                    .iter()
                    .map(|statement| statement.trim())
                    .filter(|statement| !statement.is_empty())
                    .collect::<Vec<_>>()
                    .join("; ");
                if !joined.is_empty() {
                    lines.push(format!("Identity: {joined}"));
                }
            }
        }
        if !pillars.is_empty() {
            let joined = pillars
                .iter()
                .map(|(key, status)| format!("{key}={}", status.as_deref().unwrap_or("ok")))
                .collect::<Vec<_>>()
                .join(", ");
            lines.push(format!("Pillars: {joined}"));
        }
        Ok(lines.join("\n"))
    }
}

/// Reads recent distilled meeting-transcript turns for the assembler.
pub struct PgRecentTurnsReader {
    pool: PgPool,
}

impl PgRecentTurnsReader {
    /// Wraps a connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl RecentTurnsReader for PgRecentTurnsReader {
    async fn recent_turns(&self, user_id: Uuid, limit: usize) -> Result<Vec<String>, MemoryError> {
        let cap = i64::try_from(limit).unwrap_or(0);
        let mut rows: Vec<(String,)> = sqlx::query_as(
            "SELECT LEFT(summary_json::text, 500) FROM meeting_transcripts \
             WHERE user_id = $1::uuid ORDER BY created_at DESC, id DESC LIMIT $2",
        )
        .bind(user_id)
        .bind(cap)
        .fetch_all(&self.pool)
        .await
        .map_err(MemoryError::store)?;
        rows.reverse();
        Ok(rows.into_iter().map(|(text,)| text).collect())
    }
}
