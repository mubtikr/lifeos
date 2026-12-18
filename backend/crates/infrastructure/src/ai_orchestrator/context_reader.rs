//! PostgreSQL coach context reader (T-P2-01): tier-1 core memory, active
//! season/profile, goals, latest weekly review, memory anchors and knowledge
//! snapshot. Every query is tenant scoped by `user_id`.

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::ai_orchestrator::coach::{
    CoachContextReader, CoachContextSnapshot, CoachGoalSummary, CoachKnowledgeSummary,
    CoachMemoryAnchorSummary, CoachWeeklyReviewSummary,
};
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use sqlx::{FromRow, PgPool};
use uuid::Uuid;

#[derive(Debug, FromRow)]
struct IdentityRow {
    active_season_name: Option<String>,
    anti_vision_narrative: Option<String>,
    identity_statements: Option<Vec<String>>,
}

#[derive(Debug, FromRow)]
struct GoalRow {
    title: String,
    pillar_key: String,
    hierarchy_level: i16,
    metric_target: Option<String>,
    metric_current: Option<String>,
}

#[derive(Debug, FromRow)]
struct ReviewRow {
    week_start: NaiveDate,
    message: Option<String>,
}

#[derive(Debug, FromRow)]
struct AnchorRow {
    date: NaiveDate,
    sentence: String,
    energy_rating: Option<i16>,
    focus_rating: Option<i16>,
}

#[derive(Debug, FromRow)]
struct KnowledgeRow {
    title: String,
    item_type: String,
    progress_pct: Option<String>,
    topics: Vec<String>,
}

/// PostgreSQL-backed coach context reader.
pub struct PgCoachContextReader {
    pool: PgPool,
}

impl PgCoachContextReader {
    /// Wraps a connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

fn store_error(error: impl std::fmt::Display) -> AiOrchestratorError {
    AiOrchestratorError::Store(error.to_string())
}

#[async_trait]
impl CoachContextReader for PgCoachContextReader {
    #[allow(clippy::too_many_lines)] // one snapshot of five context sources
    async fn load_coach_context(
        &self,
        user_id: Uuid,
        _now: DateTime<Utc>,
    ) -> Result<CoachContextSnapshot, AiOrchestratorError> {
        let core_block: Option<String> = sqlx::query_scalar(
            "SELECT content_md FROM memory_core_blocks \
             WHERE user_id = $1 ORDER BY updated_at DESC, created_at DESC LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?;
        let identity = sqlx::query_as::<_, IdentityRow>(
            "SELECT active_season_name, anti_vision_narrative, identity_statements \
             FROM identity_profiles WHERE user_id = $1 \
             ORDER BY updated_at DESC LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?;
        let goals = sqlx::query_as::<_, GoalRow>(
            "SELECT g.title, p.pillar_key, g.hierarchy_level, \
                    g.metric_target::TEXT AS metric_target, \
                    g.metric_current::TEXT AS metric_current \
             FROM goals g \
             JOIN life_pillars p ON p.id = g.pillar_id AND p.user_id = g.user_id \
             WHERE g.user_id = $1 \
             ORDER BY g.hierarchy_level ASC, g.created_at ASC LIMIT 20",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(store_error)?;
        let latest_weekly_review = sqlx::query_as::<_, ReviewRow>(
            "SELECT week_start, payload->>'message' AS message \
             FROM ai_weekly_reviews WHERE user_id = $1 \
             ORDER BY week_start DESC LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?
        .map(|row| CoachWeeklyReviewSummary {
            week_start: row.week_start,
            message: row.message.unwrap_or_default(),
        });
        let mut anchors = sqlx::query_as::<_, AnchorRow>(
            "SELECT date, sentence, energy_rating, focus_rating \
             FROM memory_anchors WHERE user_id = $1 \
             ORDER BY date DESC, created_at DESC LIMIT 7",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(store_error)?;
        anchors.reverse();
        let knowledge = sqlx::query_as::<_, KnowledgeRow>(
            "SELECT title, item_type, progress_pct::TEXT AS progress_pct, topics \
             FROM knowledge_items WHERE user_id = $1 \
             ORDER BY updated_at DESC LIMIT 10",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(store_error)?;
        let (active_season, anti_vision, identity_statements) = identity.map_or_else(
            || (None, None, Vec::new()),
            |row| {
                (
                    row.active_season_name,
                    row.anti_vision_narrative,
                    row.identity_statements.unwrap_or_default(),
                )
            },
        );
        Ok(CoachContextSnapshot {
            core_block,
            active_season,
            anti_vision,
            identity_statements,
            goals: goals
                .into_iter()
                .map(|row| CoachGoalSummary {
                    title: row.title,
                    pillar_key: row.pillar_key,
                    hierarchy_level: row.hierarchy_level,
                    metric_target: row.metric_target,
                    metric_current: row.metric_current,
                })
                .collect(),
            latest_weekly_review,
            memory_anchors: anchors
                .into_iter()
                .map(|row| CoachMemoryAnchorSummary {
                    date: row.date,
                    sentence: row.sentence,
                    energy_rating: row.energy_rating,
                    focus_rating: row.focus_rating,
                })
                .collect(),
            knowledge_items: knowledge
                .into_iter()
                .map(|row| CoachKnowledgeSummary {
                    title: row.title,
                    item_type: row.item_type,
                    progress_pct: row.progress_pct,
                    topics: row.topics,
                })
                .collect(),
        })
    }
}
