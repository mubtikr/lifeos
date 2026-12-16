//! The priority ranking use case (Doc 04 §4; TASK-403).
//!
//! Reads the tenant's pillar floor statuses, Active Season, Boss Fight titles
//! and the day's Energy Readiness through existing tenanted ports, then calls
//! the pure `lifeos_domain::priority` engine.

use std::sync::Arc;

use chrono::NaiveDate;
use lifeos_domain::health_habits::readiness::READINESS_SCALE_THRESHOLD;
use lifeos_domain::identity::HierarchyLevel;
use lifeos_domain::knowledge::relevance;
use lifeos_domain::priority::{
    floor_status_from_stored, rank, PillarFloors, PriorityAction, RankedAction,
};
use uuid::Uuid;

use crate::health_habits::ports::{DailyReadinessRepository, StoredDailyReadiness};
use crate::identity::ports::IdentityStore;

use super::error::PriorityError;
use super::ports::ActionCandidate;

/// Ranks candidate actions against the user's Floor Guards, Active Season and
/// Energy Readiness (Doc 04 §4; TASK-403).
pub struct PriorityService {
    identity: Arc<dyn IdentityStore>,
    readiness: Arc<dyn DailyReadinessRepository>,
}

impl PriorityService {
    /// Builds the use case over the existing identity and readiness ports.
    #[must_use]
    pub fn new(
        identity: Arc<dyn IdentityStore>,
        readiness: Arc<dyn DailyReadinessRepository>,
    ) -> Self {
        Self {
            identity,
            readiness,
        }
    }

    /// Scores and ranks `candidates` for `user_id` as of `as_of`.
    ///
    /// * Pillar floors come from `life_pillars.current_floor_status`
    ///   (missing/unknown values are green — decision D3).
    /// * An action without an explicit `goal_impact` derives it from the
    ///   Active Season and Boss Fight titles via `knowledge::relevance::score`
    ///   (decision D4).
    /// * A missing (or unset) readiness row contributes zero friction
    ///   (decision D8).
    ///
    /// # Errors
    ///
    /// Returns [`PriorityError::Validation`] when an action fails domain
    /// validation, or [`PriorityError::Store`] when a port read fails.
    pub async fn rank(
        &self,
        user_id: Uuid,
        as_of: NaiveDate,
        candidates: Vec<ActionCandidate>,
    ) -> Result<Vec<RankedAction>, PriorityError> {
        let pillars = self
            .identity
            .list_pillars(user_id)
            .await
            .map_err(PriorityError::store)?;
        let mut floors = PillarFloors::new();
        for pillar in pillars {
            let status = floor_status_from_stored(pillar.current_floor_status.as_deref());
            floors.set(pillar.pillar, status);
        }

        let profile = self
            .identity
            .find_profile(user_id)
            .await
            .map_err(PriorityError::store)?;
        let active_season = profile.and_then(|profile| profile.active_season_name);

        let goals = self
            .identity
            .list_season_goals(user_id)
            .await
            .map_err(PriorityError::store)?;
        let boss_fights: Vec<String> = goals
            .into_iter()
            .filter(|goal| goal.hierarchy_level == HierarchyLevel::BossFight1mo)
            .map(|goal| goal.title)
            .collect();

        let stored_readiness = self
            .readiness
            .find(user_id, as_of)
            .await
            .map_err(PriorityError::store)?;
        let readiness = stored_readiness
            .as_ref()
            .and_then(readiness_score)
            .unwrap_or(READINESS_SCALE_THRESHOLD);

        let actions = candidates
            .into_iter()
            .map(|candidate| resolve_action(candidate, active_season.as_deref(), &boss_fights))
            .collect::<Result<Vec<_>, _>>()?;

        Ok(rank(&actions, &floors, readiness))
    }
}

/// Maps the stored readiness score into the `0..=100` `u8` the engine reads;
/// `None` when the row has no score.
fn readiness_score(row: &StoredDailyReadiness) -> Option<u8> {
    let score = row.score?;
    let clamped = score.clamp(0, 100);
    Some(u8::try_from(clamped).unwrap_or(0))
}

/// Resolves the GoalImpact (explicit or season-derived) and validates the
/// candidate into a [`PriorityAction`].
fn resolve_action(
    candidate: ActionCandidate,
    active_season: Option<&str>,
    boss_fights: &[String],
) -> Result<PriorityAction, PriorityError> {
    let goal_impact = candidate.goal_impact.unwrap_or_else(|| {
        relevance::score(
            &candidate.title,
            &candidate.topics,
            active_season,
            boss_fights,
        )
    });
    PriorityAction::new(
        candidate.id,
        candidate.title,
        goal_impact,
        candidate.pillar_supports,
        candidate.cognitive_load,
    )
    .map_err(|error| PriorityError::Validation(error.to_string()))
}
