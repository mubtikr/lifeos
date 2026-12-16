//! Module 3 micro-habit creator for the Experiment Converter option [B].
//! Delegates to the existing capacity-capped `HabitService::create_habit`
//! (`application/src/health_habits/service.rs`).

use std::sync::Arc;

use async_trait::async_trait;
use chrono::NaiveDate;
use lifeos_application::health_habits::service::NewHabitInput;
use lifeos_application::health_habits::HabitService;
use lifeos_application::knowledge::ports::HabitCreator;
use lifeos_domain::knowledge::KnowledgeError;
use sqlx::PgPool;
use uuid::Uuid;

/// Anchor event chosen for a converted reading/watching action.
const CONVERTED_ANCHOR_EVENT: &str = "After finishing a reading or watching session";
/// Two-minute Seed action for the converted micro-habit.
const CONVERTED_SEED_ACTION: &str = "Spend 2 minutes noting the one idea to apply";
/// Full target action for the converted micro-habit.
const CONVERTED_TARGET_ACTION: &str = "Apply the chapter's main idea in one real action";

/// Wraps the Gradual Habit Engine service and resolves the user's Growth
/// pillar (or their first owned pillar) for converted habits.
pub struct HabitServiceHabitCreator {
    habits: Arc<HabitService>,
    pool: PgPool,
}

impl HabitServiceHabitCreator {
    /// Builds the adapter over the shared habit service and pool.
    #[must_use]
    pub fn new(habits: Arc<HabitService>, pool: PgPool) -> Self {
        Self { habits, pool }
    }

    async fn resolve_pillar(&self, user_id: Uuid) -> Result<Uuid, KnowledgeError> {
        let pillar: Option<(Uuid,)> = sqlx::query_as(
            "SELECT id FROM life_pillars \
             WHERE user_id = $1::uuid \
             ORDER BY (pillar_key = 'growth') DESC, created_at ASC \
             LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        pillar.map(|(id,)| id).ok_or_else(|| {
            KnowledgeError::Validation(
                "no life pillars exist for this user; complete onboarding first".to_owned(),
            )
        })
    }
}

#[async_trait]
impl HabitCreator for HabitServiceHabitCreator {
    async fn create_micro_habit(
        &self,
        user_id: Uuid,
        title: String,
        today: NaiveDate,
    ) -> Result<Uuid, KnowledgeError> {
        let pillar_id = self.resolve_pillar(user_id).await?;
        let snapshot = self
            .habits
            .create_habit(
                user_id,
                NewHabitInput {
                    pillar_id,
                    primary_category_id: None,
                    title,
                    anchor_event: CONVERTED_ANCHOR_EVENT.to_owned(),
                    seed_action: CONVERTED_SEED_ACTION.to_owned(),
                    target_action: CONVERTED_TARGET_ACTION.to_owned(),
                },
                today,
            )
            .await
            .map_err(|error| {
                KnowledgeError::Validation(format!("micro-habit could not be created: {error}"))
            })?;
        Ok(snapshot.habit.id)
    }
}
