//! Priority use-case tests over hand-rolled fakes (house pattern
//! `identity/service.rs`): the three Doc 07 §4.3 fixtures end-to-end, stored
//! floor status strings, missing readiness, season-derived GoalImpact and
//! store-error mapping (TASK-403).

#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::sync::{Arc, Mutex};

use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::identity::{HierarchyLevel, PillarKey, WeeklyHours};
use lifeos_domain::priority::{CognitiveLoad, PillarSupport};
use rust_decimal::Decimal;
use serde_json::Value;
use uuid::Uuid;

use crate::health_habits::error::HealthError;
use crate::health_habits::ports::{
    DailyReadinessRepository, NewDailyReadiness, StoredDailyReadiness,
};
use crate::identity::error::IdentityError;
use crate::identity::ports::{
    GoalRecord, IdentityProfile, IdentityStore, NewGoalRecord, NewIdentityProfile, NewPillarFloor,
    PillarState,
};
use crate::priority::ports::ActionCandidate;
use crate::priority::service::PriorityService;
use crate::priority::PriorityError;

struct FakeIdentityStore {
    profile: Option<IdentityProfile>,
    pillars: Vec<PillarState>,
    goals: Vec<GoalRecord>,
    fail: bool,
    last_user: Mutex<Option<Uuid>>,
}

#[async_trait::async_trait]
impl IdentityStore for FakeIdentityStore {
    async fn find_profile(&self, user_id: Uuid) -> Result<Option<IdentityProfile>, IdentityError> {
        *self.last_user.lock().unwrap() = Some(user_id);
        if self.fail {
            return Err(IdentityError::Store("boom".to_owned()));
        }
        Ok(self.profile.clone())
    }

    async fn upsert_profile(
        &self,
        _user_id: Uuid,
        _profile: NewIdentityProfile,
    ) -> Result<IdentityProfile, IdentityError> {
        Err(IdentityError::Store("unused".to_owned()))
    }

    async fn list_pillars(&self, user_id: Uuid) -> Result<Vec<PillarState>, IdentityError> {
        *self.last_user.lock().unwrap() = Some(user_id);
        if self.fail {
            return Err(IdentityError::Store("boom".to_owned()));
        }
        Ok(self.pillars.clone())
    }

    async fn upsert_pillars(
        &self,
        _user_id: Uuid,
        _floors: Vec<NewPillarFloor>,
    ) -> Result<Vec<PillarState>, IdentityError> {
        Err(IdentityError::Store("unused".to_owned()))
    }

    async fn replace_season_goals(
        &self,
        _user_id: Uuid,
        _goals: Vec<NewGoalRecord>,
    ) -> Result<Vec<GoalRecord>, IdentityError> {
        Err(IdentityError::Store("unused".to_owned()))
    }

    async fn list_season_goals(&self, user_id: Uuid) -> Result<Vec<GoalRecord>, IdentityError> {
        *self.last_user.lock().unwrap() = Some(user_id);
        if self.fail {
            return Err(IdentityError::Store("boom".to_owned()));
        }
        Ok(self.goals.clone())
    }

    async fn onboarding_completed_at(
        &self,
        _user_id: Uuid,
    ) -> Result<Option<DateTime<Utc>>, IdentityError> {
        Ok(None)
    }

    async fn stamp_onboarding_complete(
        &self,
        _user_id: Uuid,
        at: DateTime<Utc>,
    ) -> Result<DateTime<Utc>, IdentityError> {
        Ok(at)
    }
}

struct FakeReadinessRepository {
    row: Option<StoredDailyReadiness>,
    fail: bool,
    last_user_and_date: Mutex<Option<(Uuid, NaiveDate)>>,
}

#[async_trait::async_trait]
impl DailyReadinessRepository for FakeReadinessRepository {
    async fn save(&self, _user_id: Uuid, _record: &NewDailyReadiness) -> Result<(), HealthError> {
        Ok(())
    }

    async fn find(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<StoredDailyReadiness>, HealthError> {
        *self.last_user_and_date.lock().unwrap() = Some((user_id, date));
        if self.fail {
            return Err(HealthError::Store("boom".to_owned()));
        }
        Ok(self.row.clone())
    }
}

fn day() -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, 12, 16).unwrap()
}

fn pillar(pillar: PillarKey, status: Option<&str>) -> PillarState {
    PillarState {
        id: Uuid::new_v4(),
        pillar,
        weekly_floor: WeeklyHours::new(Decimal::from(10)).unwrap(),
        current_floor_status: status.map(str::to_owned),
    }
}

fn green_pillars() -> Vec<PillarState> {
    vec![
        pillar(PillarKey::Deen, Some("green")),
        pillar(PillarKey::Health, Some("green")),
        pillar(PillarKey::Family, Some("green")),
        pillar(PillarKey::Career, Some("green")),
    ]
}

fn profile(season: Option<&str>) -> IdentityProfile {
    IdentityProfile {
        id: Uuid::new_v4(),
        anti_vision_narrative: None,
        vision_3yr: Value::Null,
        identity_statements: Vec::new(),
        active_season_name: season.map(str::to_owned),
        chronotype_preset: None,
        reality_audit: None,
        updated_at: Utc::now(),
    }
}

fn boss_fight(title: &str) -> GoalRecord {
    GoalRecord {
        id: Uuid::new_v4(),
        parent_id: None,
        pillar: PillarKey::Business,
        hierarchy_level: HierarchyLevel::BossFight1mo,
        title: title.to_owned(),
        metric_target: None,
        metric_current: None,
        metric_source_type: "manual".to_owned(),
        updated_at: Utc::now(),
    }
}

fn stored_readiness(score: Option<i16>) -> StoredDailyReadiness {
    StoredDailyReadiness {
        date: day(),
        score,
        is_calibrating: false,
        subjective_score: Some(3),
        breakdown: None,
        sleep_hours: None,
        computed_at: Utc::now(),
    }
}

struct Harness {
    service: PriorityService,
    identity: Arc<FakeIdentityStore>,
    readiness: Arc<FakeReadinessRepository>,
}

fn service_with(
    pillars: Vec<PillarState>,
    season: Option<&str>,
    goals: Vec<GoalRecord>,
    readiness: Option<StoredDailyReadiness>,
) -> Harness {
    let identity = Arc::new(FakeIdentityStore {
        profile: season
            .map(|season| profile(Some(season)))
            .or_else(|| Some(profile(None))),
        pillars,
        goals,
        fail: false,
        last_user: Mutex::new(None),
    });
    let readiness = Arc::new(FakeReadinessRepository {
        row: readiness,
        fail: false,
        last_user_and_date: Mutex::new(None),
    });
    let service = PriorityService::new(
        Arc::clone(&identity) as Arc<dyn IdentityStore>,
        Arc::clone(&readiness) as Arc<dyn DailyReadinessRepository>,
    );
    Harness {
        service,
        identity,
        readiness,
    }
}

fn candidate(
    id: &str,
    title: &str,
    goal_impact: Option<Decimal>,
    supports: Vec<(PillarKey, Decimal)>,
    load: CognitiveLoad,
) -> ActionCandidate {
    ActionCandidate {
        id: id.to_owned(),
        title: title.to_owned(),
        topics: Vec::new(),
        goal_impact,
        pillar_supports: supports
            .into_iter()
            .map(|(pillar, support)| PillarSupport::new(pillar, support).unwrap())
            .collect(),
        cognitive_load: load,
    }
}

#[tokio::test]
async fn three_canonical_fixtures_rank_through_the_service() {
    let user_id = Uuid::new_v4();

    // Case A — green floors: Business MVP (0.95) beats General History (0.20).
    let case_a = service_with(
        green_pillars(),
        Some("Build My Business"),
        Vec::new(),
        Some(stored_readiness(Some(86))),
    );
    let ranked = case_a
        .service
        .rank(
            user_id,
            day(),
            vec![
                candidate(
                    "history",
                    "Read General History Vol. 1",
                    Some(Decimal::new(20, 2)),
                    Vec::new(),
                    CognitiveLoad::Light,
                ),
                candidate(
                    "mvp",
                    "Build MVP checkout flow",
                    Some(Decimal::new(95, 2)),
                    Vec::new(),
                    CognitiveLoad::Light,
                ),
            ],
        )
        .await
        .unwrap();
    let ids: Vec<&str> = ranked.iter().map(|r| r.action.id.as_str()).collect();
    assert_eq!(ids, vec!["mvp", "history"]);
    assert_eq!(ranked[0].breakdown.total, Decimal::new(9500, 4));
    assert_eq!(*case_a.identity.last_user.lock().unwrap(), Some(user_id));
    assert_eq!(
        *case_a.readiness.last_user_and_date.lock().unwrap(),
        Some((user_id, day()))
    );

    // Case B — family breached: 10-min Family Call beats Business Admin.
    let mut breached = green_pillars();
    for state in &mut breached {
        if state.pillar == PillarKey::Family {
            state.current_floor_status = Some("breached".to_owned());
        }
    }
    let case_b = service_with(
        breached,
        Some("Build My Business"),
        Vec::new(),
        Some(stored_readiness(Some(86))),
    );
    let ranked = case_b
        .service
        .rank(
            user_id,
            day(),
            vec![
                candidate(
                    "business-admin",
                    "Business Admin inbox",
                    Some(Decimal::new(50, 2)),
                    Vec::new(),
                    CognitiveLoad::Light,
                ),
                candidate(
                    "family-call",
                    "10-min Family Call",
                    Some(Decimal::new(10, 2)),
                    vec![(PillarKey::Family, Decimal::ONE)],
                    CognitiveLoad::Light,
                ),
            ],
        )
        .await
        .unwrap();
    let ids: Vec<&str> = ranked.iter().map(|r| r.action.id.as_str()).collect();
    assert_eq!(ids, vec!["family-call", "business-admin"]);
    assert_eq!(ranked[0].breakdown.total, Decimal::new(31000, 4));
    assert!(ranked[0]
        .breakdown
        .explain()
        .contains("family floor breached"));

    // Case C — readiness 42%: heavy rewrite deferred below walk and admin.
    let case_c = service_with(
        green_pillars(),
        Some("Build My Business"),
        Vec::new(),
        Some(stored_readiness(Some(42))),
    );
    let ranked = case_c
        .service
        .rank(
            user_id,
            day(),
            vec![
                candidate(
                    "rewrite",
                    "Architecture Rewrite",
                    Some(Decimal::new(90, 2)),
                    Vec::new(),
                    CognitiveLoad::Heavy,
                ),
                candidate(
                    "walk",
                    "Recovery Walk",
                    Some(Decimal::new(10, 2)),
                    vec![(PillarKey::Health, Decimal::ONE)],
                    CognitiveLoad::Light,
                ),
                candidate(
                    "admin",
                    "Light Admin",
                    Some(Decimal::new(30, 2)),
                    Vec::new(),
                    CognitiveLoad::Light,
                ),
            ],
        )
        .await
        .unwrap();
    let ids: Vec<&str> = ranked.iter().map(|r| r.action.id.as_str()).collect();
    assert_eq!(ids, vec!["admin", "walk", "rewrite"]);
    assert_eq!(ranked[2].breakdown.total, Decimal::new(-2818, 4));
}

#[tokio::test]
async fn missing_readiness_row_never_adds_friction() {
    let user_id = Uuid::new_v4();
    let harness = service_with(green_pillars(), Some("Build My Business"), Vec::new(), None);
    let ranked = harness
        .service
        .rank(
            user_id,
            day(),
            vec![candidate(
                "rewrite",
                "Architecture Rewrite",
                Some(Decimal::new(90, 2)),
                Vec::new(),
                CognitiveLoad::Heavy,
            )],
        )
        .await
        .unwrap();
    assert_eq!(ranked[0].breakdown.friction_cost, Decimal::ZERO);
    assert_eq!(ranked[0].breakdown.total, Decimal::new(9000, 4));

    // A hand-seeded row without a score behaves the same way.
    let hand_seeded = service_with(
        green_pillars(),
        Some("Build My Business"),
        Vec::new(),
        Some(stored_readiness(None)),
    );
    let ranked = hand_seeded
        .service
        .rank(
            user_id,
            day(),
            vec![candidate(
                "rewrite",
                "Architecture Rewrite",
                Some(Decimal::new(90, 2)),
                Vec::new(),
                CognitiveLoad::Heavy,
            )],
        )
        .await
        .unwrap();
    assert_eq!(ranked[0].breakdown.friction_cost, Decimal::ZERO);
}

#[tokio::test]
async fn stored_floor_status_strings_drive_penalties() {
    let user_id = Uuid::new_v4();
    let pillars = vec![
        pillar(PillarKey::Family, Some("breached")),
        pillar(PillarKey::Health, None),
        pillar(PillarKey::Career, Some("amber")),
        pillar(PillarKey::Deen, Some("weird")),
    ];
    let harness = service_with(
        pillars,
        Some("Build My Business"),
        Vec::new(),
        Some(stored_readiness(Some(86))),
    );
    let ranked = harness
        .service
        .rank(
            user_id,
            day(),
            vec![
                candidate(
                    "family-call",
                    "10-min Family Call",
                    Some(Decimal::new(10, 2)),
                    vec![(PillarKey::Family, Decimal::ONE)],
                    CognitiveLoad::Light,
                ),
                candidate(
                    "career-admin",
                    "Career admin",
                    Some(Decimal::new(30, 2)),
                    vec![(PillarKey::Career, Decimal::new(5, 1))],
                    CognitiveLoad::Light,
                ),
                candidate(
                    "walk",
                    "Recovery Walk",
                    Some(Decimal::new(10, 2)),
                    vec![(PillarKey::Health, Decimal::ONE)],
                    CognitiveLoad::Light,
                ),
                candidate(
                    "deen-reading",
                    "Deen reading",
                    Some(Decimal::new(10, 2)),
                    vec![(PillarKey::Deen, Decimal::ONE)],
                    CognitiveLoad::Light,
                ),
            ],
        )
        .await
        .unwrap();
    let totals: Vec<(String, Decimal)> = ranked
        .iter()
        .map(|r| (r.action.id.clone(), r.breakdown.total))
        .collect();
    assert!(totals.contains(&("family-call".to_owned(), Decimal::new(31000, 4))));
    assert!(totals.contains(&("career-admin".to_owned(), Decimal::new(5500, 4))));
    // None and unknown stored strings both parse to green.
    assert!(totals.contains(&("walk".to_owned(), Decimal::new(1000, 4))));
    assert!(totals.contains(&("deen-reading".to_owned(), Decimal::new(1000, 4))));
}

#[tokio::test]
async fn goal_impact_is_derived_from_the_season_when_omitted() {
    let user_id = Uuid::new_v4();
    let harness = service_with(
        green_pillars(),
        Some("Build My Business"),
        vec![
            boss_fight("Launch B2B pricing and customer acquisition"),
            GoalRecord {
                id: Uuid::new_v4(),
                parent_id: None,
                pillar: PillarKey::Business,
                hierarchy_level: HierarchyLevel::DailyLever,
                title: "unrelated lever text".to_owned(),
                metric_target: None,
                metric_current: None,
                metric_source_type: "manual".to_owned(),
                updated_at: Utc::now(),
            },
        ],
        Some(stored_readiness(Some(86))),
    );
    let mut relevant = candidate(
        "book",
        "The Lean Startup",
        None,
        Vec::new(),
        CognitiveLoad::Light,
    );
    relevant.topics = vec!["pricing".to_owned(), "customer acquisition".to_owned()];
    let unrelated = candidate(
        "history",
        "General History Vol. 1",
        None,
        Vec::new(),
        CognitiveLoad::Light,
    );
    let explicit = candidate(
        "explicit",
        "Anything at all",
        Some(Decimal::new(95, 2)),
        Vec::new(),
        CognitiveLoad::Light,
    );
    let ranked = harness
        .service
        .rank(user_id, day(), vec![relevant, unrelated, explicit])
        .await
        .unwrap();
    let by_id = |id: &str| ranked.iter().find(|r| r.action.id == id).unwrap();
    assert!(
        by_id("book").breakdown.total >= Decimal::new(7, 1),
        "season-overlapping candidate must land in the 0.7–1.0 band"
    );
    assert_eq!(
        by_id("history").breakdown.total,
        Decimal::new(1, 1),
        "unrelated candidate must land at 0.1"
    );
    assert_eq!(
        by_id("explicit").breakdown.total,
        Decimal::new(9500, 4),
        "explicit GoalImpact must win over derivation"
    );
}

#[tokio::test]
async fn validation_and_store_failures_map_to_priority_errors() {
    let user_id = Uuid::new_v4();

    // Domain validation failure on an out-of-band explicit impact.
    let harness = service_with(
        green_pillars(),
        Some("Build My Business"),
        Vec::new(),
        Some(stored_readiness(Some(86))),
    );
    let error = harness
        .service
        .rank(
            user_id,
            day(),
            vec![candidate(
                "bad",
                "Bad band",
                Some(Decimal::new(15, 1)),
                Vec::new(),
                CognitiveLoad::Light,
            )],
        )
        .await
        .unwrap_err();
    assert!(matches!(error, PriorityError::Validation(_)));

    // Identity port failure → Store.
    let failing_identity = Arc::new(FakeIdentityStore {
        profile: None,
        pillars: Vec::new(),
        goals: Vec::new(),
        fail: true,
        last_user: Mutex::new(None),
    });
    let ok_readiness = Arc::new(FakeReadinessRepository {
        row: None,
        fail: false,
        last_user_and_date: Mutex::new(None),
    });
    let failing_identity_service = PriorityService::new(
        failing_identity as Arc<dyn IdentityStore>,
        ok_readiness as Arc<dyn DailyReadinessRepository>,
    );
    let error = failing_identity_service
        .rank(user_id, day(), Vec::new())
        .await
        .unwrap_err();
    assert!(matches!(error, PriorityError::Store(_)));

    // Readiness port failure → Store.
    let ok_identity = Arc::new(FakeIdentityStore {
        profile: None,
        pillars: green_pillars(),
        goals: Vec::new(),
        fail: false,
        last_user: Mutex::new(None),
    });
    let failing_readiness = Arc::new(FakeReadinessRepository {
        row: None,
        fail: true,
        last_user_and_date: Mutex::new(None),
    });
    let failing_readiness_service = PriorityService::new(
        ok_identity as Arc<dyn IdentityStore>,
        failing_readiness as Arc<dyn DailyReadinessRepository>,
    );
    let error = failing_readiness_service
        .rank(user_id, day(), Vec::new())
        .await
        .unwrap_err();
    assert!(matches!(error, PriorityError::Store(_)));
}
