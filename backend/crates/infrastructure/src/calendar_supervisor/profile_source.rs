//! Identity adapter for the Calendar Supervisor: reads the onboarding
//! chronotype preset and stored pillar floor statuses through the existing
//! `IdentityStore` (TASK-501; Doc 02 §2.4-11).

use async_trait::async_trait;
use lifeos_application::calendar_supervisor::ports::{SupervisorProfile, SupervisorProfilePort};
use lifeos_application::calendar_supervisor::SupervisorServiceError;
use lifeos_application::identity::ports::IdentityStore;
use uuid::Uuid;

use crate::identity::PgIdentityStore;

#[async_trait]
impl SupervisorProfilePort for PgIdentityStore {
    async fn load(&self, user_id: Uuid) -> Result<SupervisorProfile, SupervisorServiceError> {
        let profile = self
            .find_profile(user_id)
            .await
            .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        let pillars = self
            .list_pillars(user_id)
            .await
            .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        Ok(SupervisorProfile {
            chronotype_preset: profile.and_then(|stored| stored.chronotype_preset),
            pillar_floors: pillars
                .into_iter()
                .map(|pillar| (pillar.pillar, pillar.current_floor_status))
                .collect(),
        })
    }
}
