//! Identity use cases (TASK-101): profile submission, pillar floors with
//! Over-Constraint Protection, and the Active Season goal tree.

use std::collections::HashSet;
use std::sync::Arc;

use chrono::Utc;
use lifeos_domain::identity::{
    enforce_floors, season_changed, validate_season_plan, validate_vision, ActiveSeason,
    BossFightDraft, ChronotypePreset, DailyLeverDraft, HierarchyLevel, OnboardingCompletion,
    OverConstraintError, PillarKey, PillarVision, RealityAudit, WeeklyHours, WeeklyHoursError,
    HOURS_PER_WEEK,
};
use serde_json::{json, Value};
use uuid::Uuid;

use super::error::IdentityError;
use super::event::IdentityEvent;
use super::ports::{
    GoalRecord, IdentityEventPublisher, IdentityProfile, IdentityStore, NewGoalRecord,
    NewIdentityProfile, NewPillarFloor, PillarState,
};

/// Maximum characters in the Anti-Vision narrative (Stage 1).
pub const MAX_ANTI_VISION_CHARS: usize = 4000;
/// Maximum Identity Statements (Stage 1).
pub const MAX_IDENTITY_STATEMENTS: usize = 10;
/// Maximum characters in one Identity Statement.
pub const MAX_STATEMENT_CHARS: usize = 300;

/// The Stage 2 reality-audit payload as received from the client.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RealityAuditInput {
    /// Average weekly sleep, as a decimal string.
    pub sleep_hours: String,
    /// Fixed day-job hours.
    pub job_hours: String,
    /// Weekly commute time.
    pub commute_hours: String,
    /// Baseline physiology (meals, hygiene, wind-down).
    pub baseline_physiology_hours: String,
    /// Anchored non-negotiable hours, recorded but excluded from the formula.
    pub non_negotiables_hours: String,
    /// Free-text health baseline.
    pub health_baseline: Option<String>,
    /// Free-text non-negotiable anchors.
    pub non_negotiables: Vec<String>,
    /// Free-text fixed job schedule.
    pub fixed_job_schedule: Option<String>,
}

/// One `PUT /api/v1/identity/profile` command.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PutProfileCommand {
    /// The Anti-Vision narrative.
    pub anti_vision_narrative: String,
    /// The 3-Year Vision, one entry per pillar.
    pub vision: Vec<PillarVision>,
    /// Identity invariants.
    pub identity_statements: Vec<String>,
    /// The Active Season, once Stage 3 has named it.
    pub active_season_name: Option<String>,
    /// The chronotype preset.
    pub chronotype_preset: Option<ChronotypePreset>,
    /// The Stage 2 reality audit.
    pub reality_audit: RealityAuditInput,
}

/// One `PUT /api/v1/identity/goals` command.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PutGoalsCommand {
    /// 1–3 Boss Fights.
    pub boss_fights: Vec<BossFightDraft>,
    /// At most two starter micro-habits.
    pub daily_levers: Vec<DailyLeverDraft>,
}

/// Module 1 use-case service shared by the HTTP handlers.
pub struct IdentityService {
    store: Arc<dyn IdentityStore>,
    events: Arc<dyn IdentityEventPublisher>,
}

impl IdentityService {
    /// Builds the service from its ports.
    #[must_use]
    pub fn new(store: Arc<dyn IdentityStore>, events: Arc<dyn IdentityEventPublisher>) -> Self {
        Self { store, events }
    }

    /// The user's profile, when the wizard has submitted one.
    pub async fn profile(&self, user_id: Uuid) -> Result<Option<IdentityProfile>, IdentityError> {
        self.store.find_profile(user_id).await
    }

    /// Upserts the profile and emits `identity.season_changed` when the
    /// Active Season is first set or replaced.
    pub async fn submit_profile(
        &self,
        user_id: Uuid,
        command: PutProfileCommand,
    ) -> Result<IdentityProfile, IdentityError> {
        validate_stage1(&command)?;
        validate_vision(&command.vision)
            .map_err(|error| IdentityError::Validation(error.to_string()))?;
        let season = command
            .active_season_name
            .as_deref()
            .map(ActiveSeason::parse)
            .transpose()
            .map_err(|error| IdentityError::Validation(error.to_string()))?;
        let existing = self.store.find_profile(user_id).await?;
        // A Stage 2 resubmission omits the season; never let it erase a season
        // that Stage 3 already set (AC2 resume path).
        let effective_season = season
            .as_ref()
            .map(|season| season.as_str().to_owned())
            .or_else(|| {
                existing
                    .as_ref()
                    .and_then(|profile| profile.active_season_name.clone())
            });
        let (audit, document) = stage2_audit(&command.reality_audit)?;
        // An audit that cannot describe a real week is rejected at submit time.
        audit
            .discretionary_budget()
            .map_err(|error| IdentityError::Validation(error.to_string()))?;
        let stored = self
            .store
            .upsert_profile(
                user_id,
                NewIdentityProfile {
                    anti_vision_narrative: command.anti_vision_narrative.trim().to_owned(),
                    vision_3yr: vision_document(&command.vision),
                    identity_statements: command
                        .identity_statements
                        .iter()
                        .map(|statement| statement.trim().to_owned())
                        .collect(),
                    active_season_name: effective_season,
                    chronotype_preset: command
                        .chronotype_preset
                        .map(|preset| preset.as_str().to_owned()),
                    reality_audit: Some(document),
                },
            )
            .await?;
        if let Some(season) = season {
            let previous = existing
                .as_ref()
                .and_then(|profile| profile.active_season_name.as_deref());
            if season_changed(previous, season.as_str()) {
                self.events
                    .publish(
                        user_id,
                        IdentityEvent::SeasonChanged {
                            season_name: season.as_str().to_owned(),
                        },
                    )
                    .await;
            }
        }
        Ok(stored)
    }

    /// The user's pillar floors.
    pub async fn pillars(&self, user_id: Uuid) -> Result<Vec<PillarState>, IdentityError> {
        self.store.list_pillars(user_id).await
    }

    /// Upserts pillar floors, enforcing the Over-Constraint rule against the
    /// stored reality audit (AC1).
    pub async fn put_pillars(
        &self,
        user_id: Uuid,
        floors: Vec<(PillarKey, String)>,
    ) -> Result<Vec<PillarState>, IdentityError> {
        if floors.is_empty() {
            return Err(IdentityError::Validation(
                "at least one pillar floor is required".to_owned(),
            ));
        }
        let week = WeeklyHours::new(HOURS_PER_WEEK)
            .map_err(|error| IdentityError::Validation(error.to_string()))?;
        let mut seen = HashSet::new();
        let mut parsed = Vec::with_capacity(floors.len());
        for (pillar, raw) in floors {
            if !seen.insert(pillar) {
                return Err(IdentityError::Validation(format!(
                    "the {pillar} pillar floor was submitted twice"
                )));
            }
            let hours: WeeklyHours = raw.parse().map_err(|error: WeeklyHoursError| {
                IdentityError::Validation(format!("{pillar} weekly floor: {error}"))
            })?;
            if hours > week {
                return Err(IdentityError::Validation(format!(
                    "the {pillar} weekly floor exceeds the 168-hour week"
                )));
            }
            parsed.push(NewPillarFloor {
                pillar,
                weekly_floor: hours,
            });
        }
        let profile = self.store.find_profile(user_id).await?;
        let audit = profile
            .as_ref()
            .and_then(|profile| profile.reality_audit.as_ref())
            .ok_or_else(|| {
                IdentityError::Validation(
                    "submit the Stage 2 reality audit before pillar floors".to_owned(),
                )
            })
            .and_then(stored_audit)?;
        let budget = audit
            .discretionary_budget()
            .map_err(|error| IdentityError::Validation(error.to_string()))?;
        // Enforce on the *union* of stored and submitted floors: a partial PUT
        // must not be able to push the stored week over the audited budget.
        let stored = self.store.list_pillars(user_id).await?;
        let mut merged: std::collections::HashMap<PillarKey, WeeklyHours> = stored
            .iter()
            .map(|pillar| (pillar.pillar, pillar.weekly_floor))
            .collect();
        for floor in &parsed {
            merged.insert(floor.pillar, floor.weekly_floor);
        }
        let requested: Vec<WeeklyHours> = merged.values().copied().collect();
        enforce_floors(budget, &requested).map_err(over_constraint)?;
        self.store.upsert_pillars(user_id, parsed).await
    }

    /// The user's season goals (Boss Fights + Daily Levers).
    pub async fn goals(&self, user_id: Uuid) -> Result<Vec<GoalRecord>, IdentityError> {
        self.store.list_season_goals(user_id).await
    }

    /// Replaces the season goal tree atomically (idempotent completion sync).
    pub async fn put_goals(
        &self,
        user_id: Uuid,
        command: PutGoalsCommand,
    ) -> Result<Vec<GoalRecord>, IdentityError> {
        validate_season_plan(&command.boss_fights, &command.daily_levers)
            .map_err(|error| IdentityError::Validation(error.to_string()))?;
        let pillars = self.store.list_pillars(user_id).await?;
        let mut goals = Vec::with_capacity(command.boss_fights.len() + command.daily_levers.len());
        let mut fight_pillars = Vec::with_capacity(command.boss_fights.len());
        for fight in &command.boss_fights {
            let pillar = pillars
                .iter()
                .find(|state| state.pillar == fight.pillar)
                .ok_or_else(|| {
                    IdentityError::Validation(format!(
                        "the {} pillar has no floor configured",
                        fight.pillar
                    ))
                })?;
            fight_pillars.push(pillar.id);
            goals.push(NewGoalRecord {
                id: fight.id,
                parent_id: None,
                pillar_id: pillar.id,
                hierarchy_level: HierarchyLevel::BossFight1mo,
                title: fight.title.trim().to_owned(),
                metric_target: None,
                metric_current: None,
            });
        }
        for lever in &command.daily_levers {
            let parent = command
                .boss_fights
                .iter()
                .position(|fight| fight.id == lever.parent_id)
                .ok_or_else(|| {
                    IdentityError::Validation(format!(
                        "daily lever {} has no Boss Fight in this season",
                        lever.id
                    ))
                })?;
            let pillar_id = fight_pillars.get(parent).copied().ok_or_else(|| {
                IdentityError::Validation("the lever's Boss Fight has no pillar".to_owned())
            })?;
            goals.push(NewGoalRecord {
                id: lever.id,
                parent_id: Some(lever.parent_id),
                pillar_id,
                hierarchy_level: HierarchyLevel::DailyLever,
                title: lever.title.trim().to_owned(),
                metric_target: None,
                metric_current: None,
            });
        }
        self.store.replace_season_goals(user_id, goals).await
    }

    /// The account's onboarding completion state (TASK-013: the server source
    /// of truth behind the router gate, so a reinstall or new device never
    /// replays the wizard for a completed account).
    ///
    /// Accounts that finished before the completion stamp existed derive as
    /// complete: a profile carrying its Stage 2 reality audit plus at least
    /// one pillar floor and at least one season goal is exactly what the
    /// three wizard stages persist.
    pub async fn onboarding_status(
        &self,
        user_id: Uuid,
    ) -> Result<OnboardingCompletion, IdentityError> {
        if let Some(stamp) = self.store.onboarding_completed_at(user_id).await? {
            return Ok(OnboardingCompletion::completed(Some(stamp)));
        }
        let profile = self.store.find_profile(user_id).await?;
        let has_profile = profile
            .as_ref()
            .is_some_and(|profile| profile.reality_audit.is_some());
        let pillars = self.store.list_pillars(user_id).await?;
        let goals = self.store.list_season_goals(user_id).await?;
        if has_profile && !pillars.is_empty() && !goals.is_empty() {
            return Ok(OnboardingCompletion::completed(None));
        }
        Ok(OnboardingCompletion::incomplete())
    }

    /// Stamps onboarding completion after proving all three stages are
    /// persisted server-side (TASK-013 AC2).
    ///
    /// Idempotent: a replay on an already-stamped account returns the
    /// original stamp unchanged. Missing stage artefacts are rejected with
    /// [`IdentityError::OnboardingIncomplete`] instead of stamping early.
    pub async fn complete_onboarding(
        &self,
        user_id: Uuid,
    ) -> Result<OnboardingCompletion, IdentityError> {
        if let Some(stamp) = self.store.onboarding_completed_at(user_id).await? {
            return Ok(OnboardingCompletion::completed(Some(stamp)));
        }
        let profile = self.store.find_profile(user_id).await?;
        let has_profile = profile
            .as_ref()
            .is_some_and(|profile| profile.reality_audit.is_some());
        if !has_profile {
            return Err(IdentityError::OnboardingIncomplete("the identity profile"));
        }
        if self.store.list_pillars(user_id).await?.is_empty() {
            return Err(IdentityError::OnboardingIncomplete("the pillar floors"));
        }
        if self.store.list_season_goals(user_id).await?.is_empty() {
            return Err(IdentityError::OnboardingIncomplete("the season goals"));
        }
        let stamp = self
            .store
            .stamp_onboarding_complete(user_id, Utc::now())
            .await?;
        Ok(OnboardingCompletion::completed(Some(stamp)))
    }
}

fn validate_stage1(command: &PutProfileCommand) -> Result<(), IdentityError> {
    let narrative = command.anti_vision_narrative.trim();
    if narrative.is_empty() {
        return Err(IdentityError::Validation(
            "the Anti-Vision narrative cannot be blank".to_owned(),
        ));
    }
    if narrative.chars().count() > MAX_ANTI_VISION_CHARS {
        return Err(IdentityError::Validation(format!(
            "the Anti-Vision narrative must be at most {MAX_ANTI_VISION_CHARS} characters"
        )));
    }
    if command.identity_statements.is_empty() {
        return Err(IdentityError::Validation(
            "at least one Identity Statement is required".to_owned(),
        ));
    }
    if command.identity_statements.len() > MAX_IDENTITY_STATEMENTS {
        return Err(IdentityError::Validation(format!(
            "at most {MAX_IDENTITY_STATEMENTS} Identity Statements are allowed"
        )));
    }
    for statement in &command.identity_statements {
        let trimmed = statement.trim();
        if trimmed.is_empty() {
            return Err(IdentityError::Validation(
                "an Identity Statement cannot be blank".to_owned(),
            ));
        }
        if trimmed.chars().count() > MAX_STATEMENT_CHARS {
            return Err(IdentityError::Validation(format!(
                "an Identity Statement must be at most {MAX_STATEMENT_CHARS} characters"
            )));
        }
    }
    Ok(())
}

fn parse_hours(label: &str, raw: &str) -> Result<WeeklyHours, IdentityError> {
    raw.parse()
        .map_err(|error: WeeklyHoursError| IdentityError::Validation(format!("{label}: {error}")))
}

fn stage2_audit(input: &RealityAuditInput) -> Result<(RealityAudit, Value), IdentityError> {
    let audit = RealityAudit {
        sleep_hours: parse_hours("sleep_hours", &input.sleep_hours)?,
        job_hours: parse_hours("job_hours", &input.job_hours)?,
        commute_hours: parse_hours("commute_hours", &input.commute_hours)?,
        baseline_physiology_hours: parse_hours(
            "baseline_physiology_hours",
            &input.baseline_physiology_hours,
        )?,
        non_negotiables_hours: parse_hours("non_negotiables_hours", &input.non_negotiables_hours)?,
    };
    let document = json!({
        "sleep_hours": audit.sleep_hours.to_string(),
        "job_hours": audit.job_hours.to_string(),
        "commute_hours": audit.commute_hours.to_string(),
        "baseline_physiology_hours": audit.baseline_physiology_hours.to_string(),
        "non_negotiables_hours": audit.non_negotiables_hours.to_string(),
        "health_baseline": input.health_baseline.as_deref().map(str::trim),
        "fixed_job_schedule": input.fixed_job_schedule.as_deref().map(str::trim),
        "non_negotiables": input
            .non_negotiables
            .iter()
            .map(|item| item.trim())
            .collect::<Vec<_>>(),
    });
    Ok((audit, document))
}

fn stored_audit(document: &Value) -> Result<RealityAudit, IdentityError> {
    let field = |key: &str| -> Result<WeeklyHours, IdentityError> {
        let raw = document.get(key).and_then(Value::as_str).ok_or_else(|| {
            IdentityError::Validation(format!("the stored reality audit is missing {key}"))
        })?;
        parse_hours(&format!("stored {key}"), raw)
    };
    Ok(RealityAudit {
        sleep_hours: field("sleep_hours")?,
        job_hours: field("job_hours")?,
        commute_hours: field("commute_hours")?,
        baseline_physiology_hours: field("baseline_physiology_hours")?,
        non_negotiables_hours: field("non_negotiables_hours")?,
    })
}

fn vision_document(entries: &[PillarVision]) -> Value {
    Value::Array(
        entries
            .iter()
            .map(|entry| {
                json!({
                    "pillar": entry.pillar.as_str(),
                    "text": entry.text.trim(),
                })
            })
            .collect(),
    )
}

fn over_constraint(error: OverConstraintError) -> IdentityError {
    match error {
        OverConstraintError::Exceeded {
            requested,
            available,
            deficit,
        } => IdentityError::OverConstraint {
            requested,
            available,
            deficit,
        },
        OverConstraintError::Hours(error) => IdentityError::Validation(error.to_string()),
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::collections::HashMap;
    use std::sync::Mutex;

    use async_trait::async_trait;
    use chrono::Utc;
    use lifeos_domain::identity::ALL_PILLARS;

    use super::*;

    #[derive(Default)]
    struct FakeStore {
        profiles: Mutex<HashMap<Uuid, IdentityProfile>>,
        pillars: Mutex<HashMap<Uuid, Vec<PillarState>>>,
        goals: Mutex<HashMap<Uuid, Vec<GoalRecord>>>,
        onboarding_stamps: Mutex<HashMap<Uuid, chrono::DateTime<Utc>>>,
    }

    #[async_trait]
    impl IdentityStore for FakeStore {
        async fn find_profile(
            &self,
            user_id: Uuid,
        ) -> Result<Option<IdentityProfile>, IdentityError> {
            Ok(self.profiles.lock().unwrap().get(&user_id).cloned())
        }

        async fn upsert_profile(
            &self,
            user_id: Uuid,
            profile: NewIdentityProfile,
        ) -> Result<IdentityProfile, IdentityError> {
            let mut profiles = self.profiles.lock().unwrap();
            let id = profiles
                .get(&user_id)
                .map_or_else(Uuid::new_v4, |existing| existing.id);
            let stored = IdentityProfile {
                id,
                anti_vision_narrative: Some(profile.anti_vision_narrative),
                vision_3yr: profile.vision_3yr,
                identity_statements: profile.identity_statements,
                active_season_name: profile.active_season_name,
                chronotype_preset: profile.chronotype_preset,
                reality_audit: profile.reality_audit,
                updated_at: Utc::now(),
            };
            profiles.insert(user_id, stored.clone());
            Ok(stored)
        }

        async fn list_pillars(&self, user_id: Uuid) -> Result<Vec<PillarState>, IdentityError> {
            Ok(self
                .pillars
                .lock()
                .unwrap()
                .get(&user_id)
                .cloned()
                .unwrap_or_default())
        }

        async fn upsert_pillars(
            &self,
            user_id: Uuid,
            floors: Vec<NewPillarFloor>,
        ) -> Result<Vec<PillarState>, IdentityError> {
            let mut pillars = self.pillars.lock().unwrap();
            let rows = pillars.entry(user_id).or_default();
            for floor in floors {
                if let Some(row) = rows.iter_mut().find(|row| row.pillar == floor.pillar) {
                    row.weekly_floor = floor.weekly_floor;
                } else {
                    rows.push(PillarState {
                        id: Uuid::new_v4(),
                        pillar: floor.pillar,
                        weekly_floor: floor.weekly_floor,
                        current_floor_status: None,
                    });
                }
            }
            Ok(rows.clone())
        }

        async fn replace_season_goals(
            &self,
            user_id: Uuid,
            goals: Vec<NewGoalRecord>,
        ) -> Result<Vec<GoalRecord>, IdentityError> {
            let pillars = self
                .pillars
                .lock()
                .unwrap()
                .get(&user_id)
                .cloned()
                .unwrap_or_default();
            let mut stored = Vec::with_capacity(goals.len());
            for goal in goals {
                let pillar = pillars
                    .iter()
                    .find(|state| state.id == goal.pillar_id)
                    .map(|state| state.pillar)
                    .ok_or_else(|| IdentityError::Validation("unknown pillar id".to_owned()))?;
                stored.push(GoalRecord {
                    id: goal.id,
                    parent_id: goal.parent_id,
                    pillar,
                    hierarchy_level: goal.hierarchy_level,
                    title: goal.title,
                    metric_target: goal.metric_target,
                    metric_current: goal.metric_current,
                    metric_source_type: "manual".to_owned(),
                    updated_at: Utc::now(),
                });
            }
            self.goals.lock().unwrap().insert(user_id, stored.clone());
            Ok(stored)
        }

        async fn list_season_goals(&self, user_id: Uuid) -> Result<Vec<GoalRecord>, IdentityError> {
            Ok(self
                .goals
                .lock()
                .unwrap()
                .get(&user_id)
                .cloned()
                .unwrap_or_default())
        }

        async fn onboarding_completed_at(
            &self,
            user_id: Uuid,
        ) -> Result<Option<chrono::DateTime<Utc>>, IdentityError> {
            Ok(self
                .onboarding_stamps
                .lock()
                .unwrap()
                .get(&user_id)
                .copied())
        }

        async fn stamp_onboarding_complete(
            &self,
            user_id: Uuid,
            at: chrono::DateTime<Utc>,
        ) -> Result<chrono::DateTime<Utc>, IdentityError> {
            let mut stamps = self.onboarding_stamps.lock().unwrap();
            let stamp = *stamps.entry(user_id).or_insert(at);
            Ok(stamp)
        }
    }

    #[derive(Default)]
    struct RecordingPublisher {
        events: Mutex<Vec<(Uuid, IdentityEvent)>>,
    }

    #[async_trait]
    impl IdentityEventPublisher for RecordingPublisher {
        async fn publish(&self, user_id: Uuid, event: IdentityEvent) {
            self.events.lock().unwrap().push((user_id, event));
        }
    }

    fn service() -> (IdentityService, Arc<FakeStore>, Arc<RecordingPublisher>) {
        let store = Arc::new(FakeStore::default());
        let publisher = Arc::new(RecordingPublisher::default());
        (
            IdentityService::new(store.clone(), publisher.clone()),
            store,
            publisher,
        )
    }

    fn profile_command() -> PutProfileCommand {
        PutProfileCommand {
            anti_vision_narrative:
                "The unlived Tuesday at 41, scrolling while the work stays unshipped.".to_owned(),
            vision: ALL_PILLARS
                .iter()
                .map(|pillar| PillarVision {
                    pillar: *pillar,
                    text: format!("An ordinary Tuesday that honours {pillar}"),
                })
                .collect(),
            identity_statements: vec![
                "I am an engineer who ships verified code before consuming feeds".to_owned(),
            ],
            active_season_name: None,
            chronotype_preset: Some(ChronotypePreset::default()),
            reality_audit: RealityAuditInput {
                sleep_hours: "49".to_owned(),
                job_hours: "45".to_owned(),
                commute_hours: "5".to_owned(),
                baseline_physiology_hours: "21".to_owned(),
                non_negotiables_hours: "6".to_owned(),
                health_baseline: Some("No chronic conditions".to_owned()),
                non_negotiables: vec!["Fajr in jamaa".to_owned()],
                fixed_job_schedule: Some("Sun–Thu 09:00–18:00".to_owned()),
            },
        }
    }

    fn floors(pairs: &[(PillarKey, &str)]) -> Vec<(PillarKey, String)> {
        pairs
            .iter()
            .map(|(pillar, hours)| (*pillar, (*hours).to_owned()))
            .collect()
    }

    #[tokio::test]
    async fn profile_submission_persists_and_emits_first_season() {
        let (service, store, publisher) = service();
        let user = Uuid::new_v4();
        let mut command = profile_command();
        command.active_season_name = Some("Seed Capitalisation Sprint".to_owned());
        let stored = service
            .submit_profile(user, command)
            .await
            .expect("valid profile");
        assert_eq!(
            stored.active_season_name.as_deref(),
            Some("Seed Capitalisation Sprint")
        );
        assert!(
            store
                .find_profile(user)
                .await
                .expect("store read")
                .is_some(),
            "profile must persist"
        );
        assert_eq!(
            publisher.events.lock().unwrap().as_slice(),
            &[(
                user,
                IdentityEvent::SeasonChanged {
                    season_name: "Seed Capitalisation Sprint".to_owned(),
                }
            )]
        );
    }

    #[tokio::test]
    async fn an_unchanged_season_emits_no_event() {
        let (service, _store, publisher) = service();
        let user = Uuid::new_v4();
        let mut command = profile_command();
        command.active_season_name = Some("Relational Repair".to_owned());
        service
            .submit_profile(user, command.clone())
            .await
            .expect("first submission");
        service
            .submit_profile(user, command)
            .await
            .expect("idempotent resubmission");
        assert_eq!(
            publisher.events.lock().unwrap().len(),
            1,
            "the second identical submission must not emit again"
        );
    }

    #[tokio::test]
    async fn pillar_floors_over_the_audited_budget_are_rejected_with_the_exact_deficit() {
        let (service, _store, _publisher) = service();
        let user = Uuid::new_v4();
        // Sleep 49 + job 45 + commute 5 + baseline 21 = 120 committed → 48 free.
        service
            .submit_profile(user, profile_command())
            .await
            .expect("valid profile");
        let error = service
            .put_pillars(
                user,
                floors(&[(PillarKey::Health, "30"), (PillarKey::Deen, "20")]),
            )
            .await
            .expect_err("50 h of floors cannot fit 48 discretionary hours");
        match error {
            IdentityError::OverConstraint {
                requested,
                available,
                deficit,
            } => {
                assert_eq!(requested.to_string(), "50");
                assert_eq!(available.to_string(), "48");
                assert_eq!(deficit.to_string(), "2");
            }
            other => panic!("expected over-constraint, got {other:?}"),
        }
    }

    #[tokio::test]
    async fn pillar_floors_require_the_reality_audit() {
        let (service, _store, _publisher) = service();
        let user = Uuid::new_v4();
        let error = service
            .put_pillars(user, floors(&[(PillarKey::Health, "4")]))
            .await
            .expect_err("no audit yet");
        assert!(matches!(error, IdentityError::Validation(_)));
    }

    #[tokio::test]
    async fn floors_within_the_budget_persist() {
        let (service, _store, _publisher) = service();
        let user = Uuid::new_v4();
        service
            .submit_profile(user, profile_command())
            .await
            .expect("valid profile");
        let stored = service
            .put_pillars(
                user,
                floors(&[(PillarKey::Health, "10"), (PillarKey::Deen, "8.5")]),
            )
            .await
            .expect("within budget");
        assert_eq!(stored.len(), 2);
    }

    #[tokio::test]
    async fn goals_require_configured_pillars_and_the_capacity_cap() {
        let (service, _store, _publisher) = service();
        let user = Uuid::new_v4();
        service
            .submit_profile(user, profile_command())
            .await
            .expect("valid profile");
        service
            .put_pillars(user, floors(&[(PillarKey::Health, "10")]))
            .await
            .expect("within budget");

        let fight = |title: &str| BossFightDraft {
            id: Uuid::new_v4(),
            pillar: PillarKey::Health,
            title: title.to_owned(),
        };
        let too_many = service
            .put_goals(
                user,
                PutGoalsCommand {
                    boss_fights: vec![fight("A"), fight("B"), fight("C"), fight("D")],
                    daily_levers: Vec::new(),
                },
            )
            .await
            .expect_err("four fights exceed the cap");
        assert!(matches!(too_many, IdentityError::Validation(_)));

        let unconfigured = service
            .put_goals(
                user,
                PutGoalsCommand {
                    boss_fights: vec![BossFightDraft {
                        id: Uuid::new_v4(),
                        pillar: PillarKey::Finance,
                        title: "Save 20% this month".to_owned(),
                    }],
                    daily_levers: Vec::new(),
                },
            )
            .await
            .expect_err("finance has no floor yet");
        assert!(matches!(unconfigured, IdentityError::Validation(_)));
    }

    #[tokio::test]
    async fn season_goals_are_replaced_idempotently() {
        let (service, _store, _publisher) = service();
        let user = Uuid::new_v4();
        service
            .submit_profile(user, profile_command())
            .await
            .expect("valid profile");
        service
            .put_pillars(user, floors(&[(PillarKey::Health, "10")]))
            .await
            .expect("within budget");
        let parent = BossFightDraft {
            id: Uuid::new_v4(),
            pillar: PillarKey::Health,
            title: "Run 100 km".to_owned(),
        };
        let command = PutGoalsCommand {
            boss_fights: vec![parent.clone()],
            daily_levers: vec![DailyLeverDraft {
                id: Uuid::new_v4(),
                parent_id: parent.id,
                title: "10-minute walk after Dhuhr".to_owned(),
            }],
        };
        let first = service
            .put_goals(user, command.clone())
            .await
            .expect("valid season");
        let second = service
            .put_goals(user, command)
            .await
            .expect("idempotent replay");
        let stable = |goals: &[GoalRecord]| -> Vec<(Uuid, Option<Uuid>, String)> {
            goals
                .iter()
                .map(|goal| (goal.id, goal.parent_id, goal.title.clone()))
                .collect()
        };
        assert_eq!(
            stable(&first),
            stable(&second),
            "replace-set semantics must be idempotent"
        );
        assert_eq!(second.len(), 2);
        assert_eq!(
            stable(&service.goals(user).await.expect("read goals")),
            stable(&first),
            "no duplicates after replay"
        );
    }

    #[tokio::test]
    async fn onboarding_status_requires_all_three_stages_and_stamps_idempotently() {
        let (service, _store, _publisher) = service();
        let user = Uuid::new_v4();
        let fresh = service.onboarding_status(user).await.expect("status");
        assert!(!fresh.completed, "a brand-new account is not onboarded");
        assert!(fresh.completed_at.is_none());
        assert!(matches!(
            service.complete_onboarding(user).await,
            Err(IdentityError::OnboardingIncomplete("the identity profile"))
        ));

        service
            .submit_profile(user, profile_command())
            .await
            .expect("valid profile");
        assert!(
            !service
                .onboarding_status(user)
                .await
                .expect("status")
                .completed,
            "profile alone does not complete the wizard"
        );
        assert!(matches!(
            service.complete_onboarding(user).await,
            Err(IdentityError::OnboardingIncomplete("the pillar floors"))
        ));

        service
            .put_pillars(user, floors(&[(PillarKey::Health, "10")]))
            .await
            .expect("within budget");
        assert!(matches!(
            service.complete_onboarding(user).await,
            Err(IdentityError::OnboardingIncomplete("the season goals"))
        ));

        service
            .put_goals(
                user,
                PutGoalsCommand {
                    boss_fights: vec![BossFightDraft {
                        id: Uuid::new_v4(),
                        pillar: PillarKey::Health,
                        title: "Run 100 km".to_owned(),
                    }],
                    daily_levers: Vec::new(),
                },
            )
            .await
            .expect("valid season");

        // Accounts that finished before the stamp existed derive as complete.
        let derived = service.onboarding_status(user).await.expect("status");
        assert!(derived.completed);
        assert!(
            derived.completed_at.is_none(),
            "a derived completion carries no stamp"
        );

        let first = service.complete_onboarding(user).await.expect("stamp");
        assert!(first.completed);
        let stamp = first.completed_at.expect("stamping records a time");
        let replay = service
            .complete_onboarding(user)
            .await
            .expect("idempotent replay");
        assert_eq!(replay.completed_at, Some(stamp), "replay keeps the stamp");
        assert_eq!(
            service.onboarding_status(user).await.expect("status"),
            first
        );
    }

    #[tokio::test]
    async fn onboarding_completion_is_tenanted_per_account() {
        let (service, _store, _publisher) = service();
        let completed = Uuid::new_v4();
        let other = Uuid::new_v4();
        service
            .submit_profile(completed, profile_command())
            .await
            .expect("valid profile");
        service
            .put_pillars(completed, floors(&[(PillarKey::Health, "10")]))
            .await
            .expect("within budget");
        service
            .put_goals(
                completed,
                PutGoalsCommand {
                    boss_fights: vec![BossFightDraft {
                        id: Uuid::new_v4(),
                        pillar: PillarKey::Health,
                        title: "Run 100 km".to_owned(),
                    }],
                    daily_levers: Vec::new(),
                },
            )
            .await
            .expect("valid season");
        service.complete_onboarding(completed).await.expect("stamp");

        assert!(
            service
                .onboarding_status(completed)
                .await
                .expect("status")
                .completed
        );
        assert!(
            !service
                .onboarding_status(other)
                .await
                .expect("status")
                .completed,
            "another account never inherits completion"
        );
    }
}
