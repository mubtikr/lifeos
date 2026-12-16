//! Reads the Module 1 Active Season and Boss Fight titles for Goal Relevance
//! scoring (`identity_profiles.active_season_name`, `goals` Level 3).

use async_trait::async_trait;
use lifeos_application::knowledge::ports::{SeasonContext, SeasonReader};
use lifeos_domain::identity::goal::HierarchyLevel;
use lifeos_domain::knowledge::KnowledgeError;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed Active Season reader (tenanted on `user_id`).
pub struct PgSeasonReader {
    pool: PgPool,
}

impl PgSeasonReader {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl SeasonReader for PgSeasonReader {
    async fn season_context(&self, user_id: Uuid) -> Result<SeasonContext, KnowledgeError> {
        let profile: Option<(Option<String>,)> = sqlx::query_as(
            "SELECT active_season_name FROM identity_profiles WHERE user_id = $1::uuid LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        let boss_fights: Vec<(String,)> = sqlx::query_as(
            "SELECT title FROM goals \
             WHERE user_id = $1::uuid AND hierarchy_level = $2 \
             ORDER BY created_at ASC",
        )
        .bind(user_id)
        .bind(HierarchyLevel::BossFight1mo.as_i16())
        .fetch_all(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        Ok(SeasonContext {
            active_season: profile.and_then(|(season,)| season),
            boss_fights: boss_fights.into_iter().map(|(title,)| title).collect(),
        })
    }
}
