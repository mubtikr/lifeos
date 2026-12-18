//! Behavioural tests for the Daily Energy Readiness use case with in-memory
//! ports (TASK-302).
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::sync::{Arc, Mutex};

use async_trait::async_trait;
use chrono::{Duration, NaiveDate};
use lifeos_domain::health_habits::{
    AnomalySeverity, AnomalyTrigger, DailyHrv, DailyRhr, HabitLogStatus, HabitStage,
    ReadinessWindow, SleepNight,
};
use rust_decimal::Decimal;
use uuid::Uuid;

use super::ports::{
    DailyReadinessRepository, HabitActivationOutcome, HabitLogInsertOutcome, HabitLogRepository,
    HabitRepository, HabitRoutingPlan, HealthEvent, HealthEventPublisher, NewDailyReadiness,
    NewHabit, NewHabitLog, ReadinessWindowPort, RegimenCompliancePort, RegimenMiss, ScheduledHabit,
    StoredDailyReadiness, StoredHabit, UserHabitState,
};
use super::service::{
    HabitLogResult, HabitService, HabitSnapshot, NewHabitInput, ReadinessService,
};
use super::HealthError;
use lifeos_domain::health_habits::RoutingDecision;

const USER: Uuid = Uuid::from_u128(11);
const OTHER_USER: Uuid = Uuid::from_u128(12);

fn day(offset: i64) -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, 12, 15).unwrap() - Duration::days(offset)
}

#[derive(Clone, Default)]
struct FakeWindow {
    windows: Arc<Mutex<Vec<(Uuid, ReadinessWindow)>>>,
}

#[async_trait]
impl ReadinessWindowPort for FakeWindow {
    async fn load_window(
        &self,
        user_id: Uuid,
        _as_of: NaiveDate,
    ) -> Result<ReadinessWindow, HealthError> {
        let windows = self.windows.lock().unwrap();
        Ok(windows
            .iter()
            .find(|(owner, _)| *owner == user_id)
            .map(|(_, window)| window.clone())
            .unwrap_or_default())
    }
}

#[derive(Clone, Default)]
struct FakeRegimens {
    misses: Arc<Mutex<Vec<(Uuid, RegimenMiss)>>>,
}

#[async_trait]
impl RegimenCompliancePort for FakeRegimens {
    async fn missed_critical_regimens(
        &self,
        user_id: Uuid,
        _date: NaiveDate,
    ) -> Result<Vec<RegimenMiss>, HealthError> {
        let misses = self.misses.lock().unwrap();
        Ok(misses
            .iter()
            .filter(|(owner, _)| *owner == user_id)
            .map(|(_, miss)| miss.clone())
            .collect())
    }
}

#[derive(Clone, Default)]
struct FakeReadinessRepo {
    rows: Arc<Mutex<Vec<(Uuid, NewDailyReadiness)>>>,
}

impl FakeReadinessRepo {
    fn rows_for(&self, user_id: Uuid) -> Vec<NewDailyReadiness> {
        self.rows
            .lock()
            .unwrap()
            .iter()
            .filter(|(owner, _)| *owner == user_id)
            .map(|(_, row)| row.clone())
            .collect()
    }
}

#[async_trait]
impl DailyReadinessRepository for FakeReadinessRepo {
    async fn save(&self, user_id: Uuid, record: &NewDailyReadiness) -> Result<(), HealthError> {
        let mut rows = self.rows.lock().unwrap();
        rows.retain(|(owner, row)| !(*owner == user_id && row.date == record.date));
        rows.push((user_id, record.clone()));
        Ok(())
    }

    async fn find(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<StoredDailyReadiness>, HealthError> {
        let rows = self.rows.lock().unwrap();
        Ok(rows
            .iter()
            .find(|(owner, row)| *owner == user_id && row.date == date)
            .map(|(_, row)| StoredDailyReadiness {
                date: row.date,
                score: Some(row.score),
                is_calibrating: row.is_calibrating,
                subjective_score: Some(row.subjective_score),
                breakdown: Some(row.breakdown.clone()),
                sleep_hours: row.sleep_hours,
                computed_at: row.computed_at,
            }))
    }
}

#[derive(Clone, Default)]
struct FakePublisher {
    events: Arc<Mutex<Vec<(Uuid, HealthEvent)>>>,
}

impl FakePublisher {
    fn events_for(&self, user_id: Uuid) -> Vec<HealthEvent> {
        self.events
            .lock()
            .unwrap()
            .iter()
            .filter(|(owner, _)| *owner == user_id)
            .map(|(_, event)| event.clone())
            .collect()
    }
}

#[async_trait]
impl HealthEventPublisher for FakePublisher {
    async fn publish(&self, user_id: Uuid, event: HealthEvent) {
        self.events.lock().unwrap().push((user_id, event));
    }
}

fn full_window() -> ReadinessWindow {
    let mut window = ReadinessWindow::default();
    for offset in 0..=6 {
        let date = day(offset);
        window.nights.push(SleepNight {
            date,
            restorative_minutes: 450,
            deep_rem_minutes: 135,
            onset_minute: Some(1380),
            wake_minute: Some(420),
        });
        window.hrv.push(DailyHrv {
            date,
            rmssd_ms: 50.0,
        });
        window.rhr.push(DailyRhr { date, bpm: 60.0 });
    }
    window
}

fn service(
    window: ReadinessWindow,
    misses: Vec<RegimenMiss>,
) -> (ReadinessService, FakeReadinessRepo, FakePublisher) {
    let window_port = FakeWindow::default();
    window_port.windows.lock().unwrap().push((USER, window));
    let regimen_port = FakeRegimens::default();
    for miss in misses {
        regimen_port.misses.lock().unwrap().push((USER, miss));
    }
    let repo = FakeReadinessRepo::default();
    let publisher = FakePublisher::default();
    let service = ReadinessService::new(
        Arc::new(window_port),
        Arc::new(regimen_port),
        Arc::new(repo.clone()),
        Arc::new(publisher.clone()),
    );
    (service, repo, publisher)
}

#[tokio::test]
async fn compute_readiness_persists_record_and_publishes_readiness_computed() {
    let (service, repo, publisher) = service(full_window(), Vec::new());
    let outcome = service
        .compute_readiness(USER, day(0), 4, None)
        .await
        .unwrap();
    assert_eq!(outcome.score, 98);
    assert!(!outcome.is_calibrating);

    let rows = repo.rows_for(USER);
    assert_eq!(rows.len(), 1);
    assert_eq!(rows[0].score, 98);
    assert!(!rows[0].is_calibrating);
    assert_eq!(rows[0].subjective_score, 4);
    let breakdown: serde_json::Value = serde_json::from_str(&rows[0].breakdown).unwrap();
    assert_eq!(breakdown["mode"], "full");
    assert_eq!(breakdown["components"]["subjective"], 75);
    assert_eq!(breakdown["weights"]["sleep_duration"], 35);
    assert_eq!(breakdown["weights"]["subjective"], 10);
    assert_eq!(
        breakdown["highlight_scale_to_minutes"],
        serde_json::Value::Null
    );

    let events = publisher.events_for(USER);
    assert_eq!(
        events,
        vec![HealthEvent::ReadinessComputed {
            date: day(0),
            score: 98,
            is_calibrating: false,
            highlight_scale_to_minutes: None,
        }]
    );
    assert!(matches!(publisher.events_for(OTHER_USER).as_slice(), []));
}

#[tokio::test]
async fn compute_readiness_emits_biometric_anomaly_severe() {
    // AC2 fixture exactly as written: two consecutive nights <5h and
    // RHR +12 bpm over the 7-day baseline, every other input healthy.
    let mut window = full_window();
    window.nights.iter_mut().for_each(|night| {
        if night.date == day(0) || night.date == day(1) {
            night.restorative_minutes = 240;
            night.deep_rem_minutes = 60;
        }
    });
    window
        .rhr
        .iter_mut()
        .find(|d| d.date == day(0))
        .unwrap()
        .bpm = 72.0;

    let (service, repo, publisher) = service(window, Vec::new());
    let outcome = service
        .compute_readiness(USER, day(0), 4, None)
        .await
        .unwrap();

    assert!(outcome.score >= 55, "score was {}", outcome.score);
    assert_eq!(outcome.highlight_scale_to_minutes, Some(45));

    let events = publisher.events_for(USER);
    assert_eq!(events.len(), 2, "events were {events:?}");
    assert!(matches!(
        &events[0],
        HealthEvent::ReadinessComputed {
            score,
            highlight_scale_to_minutes: Some(45),
            ..
        } if *score == outcome.score
    ));
    // Tier 3 equivalence is guaranteed by the merged objective mapping in
    // domain/src/notifications/rules.rs:50–100 (AnomalySeverity::Severe → Urgent).
    match &events[1] {
        HealthEvent::BiometricAnomaly {
            date,
            triggers,
            severity,
        } => {
            assert_eq!(*date, day(0));
            assert_eq!(*severity, AnomalySeverity::Severe);
            assert!(triggers.iter().any(|t| matches!(
                t,
                AnomalyTrigger::SleepDeprivation {
                    consecutive_nights: 2
                }
            )));
            assert!(triggers
                .iter()
                .any(|t| matches!(t, AnomalyTrigger::RhrSpike { delta_bpm } if (*delta_bpm - 12.0).abs() < 1e-6)));
        }
        other => panic!("unexpected event {other:?}"),
    }

    let rows = repo.rows_for(USER);
    assert_eq!(rows.len(), 1);
    let breakdown: serde_json::Value = serde_json::from_str(&rows[0].breakdown).unwrap();
    assert_eq!(breakdown["highlight_scale_to_minutes"], 45);
    assert!(breakdown["anomalies"]
        .as_array()
        .unwrap()
        .iter()
        .any(|label| label == "sleep_deprivation"));
}

#[tokio::test]
async fn compute_readiness_zero_wearable_persists_calibrating_row() {
    // AC1: zero wearable samples, slider = 4/5.
    let (service, repo, publisher) = service(ReadinessWindow::default(), Vec::new());
    let outcome = service
        .compute_readiness(USER, day(0), 4, None)
        .await
        .unwrap();
    assert_eq!(outcome.score, 93);
    assert!(outcome.is_calibrating);

    let rows = repo.rows_for(USER);
    assert_eq!(rows.len(), 1);
    assert!(rows[0].is_calibrating);
    assert_eq!(rows[0].subjective_score, 4);
    assert_eq!(rows[0].score, 93);
    let breakdown: serde_json::Value = serde_json::from_str(&rows[0].breakdown).unwrap();
    assert_eq!(breakdown["mode"], "calibrating");
    assert_eq!(breakdown["weights"]["sleep_duration"], 70);
    assert_eq!(breakdown["weights"]["subjective"], 30);
    assert_eq!(breakdown["weights"]["hrv"], 0);
    assert_eq!(breakdown["calibrating_day"], 1);

    let events = publisher.events_for(USER);
    assert_eq!(
        events,
        vec![HealthEvent::ReadinessComputed {
            date: day(0),
            score: 93,
            is_calibrating: true,
            highlight_scale_to_minutes: None,
        }]
    );
}

#[tokio::test]
async fn compute_readiness_emits_missed_critical_regimen_anomaly() {
    let miss = RegimenMiss {
        regimen_id: Uuid::from_u128(77),
        name: "Levothyroxine".to_owned(),
    };
    let (service, _repo, publisher) = service(full_window(), vec![miss.clone()]);
    let outcome = service
        .compute_readiness(USER, day(0), 4, None)
        .await
        .unwrap();
    assert_eq!(
        outcome.anomalies,
        vec![AnomalyTrigger::MissedCriticalRegimen {
            regimen_id: miss.regimen_id
        }]
    );
    assert!(publisher.events_for(USER).iter().any(|event| matches!(
        event,
        HealthEvent::BiometricAnomaly {
            severity: AnomalySeverity::Severe,
            ..
        }
    )));
}

#[tokio::test]
async fn compute_readiness_rejects_slider_out_of_range() {
    let (service, repo, publisher) = service(ReadinessWindow::default(), Vec::new());
    for invalid in [0, 6] {
        let error = service
            .compute_readiness(USER, day(0), invalid, None)
            .await
            .unwrap_err();
        assert!(matches!(error, HealthError::Validation(_)));
    }
    for invalid in [-1.0, 25.0, f64::NAN] {
        let error = service
            .compute_readiness(USER, day(0), 3, Some(invalid))
            .await
            .unwrap_err();
        assert!(matches!(error, HealthError::Validation(_)));
    }
    assert!(matches!(repo.rows_for(USER).as_slice(), []));
    assert!(matches!(publisher.events_for(USER).as_slice(), []));
}

#[tokio::test]
async fn compute_readiness_upserts_same_day_without_duplicate_rows() {
    let (service, repo, publisher) = service(full_window(), Vec::new());
    service
        .compute_readiness(USER, day(0), 4, None)
        .await
        .unwrap();
    service
        .compute_readiness(USER, day(0), 1, None)
        .await
        .unwrap();
    let rows = repo.rows_for(USER);
    assert_eq!(rows.len(), 1);
    assert_eq!(rows[0].subjective_score, 1);
    assert_eq!(publisher.events_for(USER).len(), 2);
}

// ---------------------------------------------------------------------------
// TASK-303A — Gradual Habit Engine (Capacity Cap, Tiny Scaling & Momentum)
// ---------------------------------------------------------------------------

const PILLAR: Uuid = Uuid::from_u128(77);

#[derive(Clone, Default)]
struct FakeHabits {
    rows: Arc<Mutex<Vec<(Uuid, StoredHabit)>>>,
    /// Shared with the fake log repository so routing replays real history.
    log_rows: Arc<Mutex<Vec<(Uuid, NewHabitLog)>>>,
    /// Pillar / category ids owned by nobody (used by tenancy tests).
    foreign_ids: Arc<Mutex<Vec<Uuid>>>,
    /// Habits whose projection write fails inside the daily scan (isolation test).
    failing: Arc<Mutex<Vec<Uuid>>>,
}

impl FakeHabits {
    fn seed(&self, user_id: Uuid, habit: StoredHabit) {
        self.rows.lock().unwrap().push((user_id, habit));
    }

    fn rows_for(&self, user_id: Uuid) -> Vec<StoredHabit> {
        self.rows
            .lock()
            .unwrap()
            .iter()
            .filter(|(owner, _)| *owner == user_id)
            .map(|(_, habit)| habit.clone())
            .collect()
    }

    fn state_for(&self, user_id: Uuid, replay_floor: NaiveDate) -> UserHabitState {
        let habits = self.rows_for(user_id);
        let log_rows = self.log_rows.lock().unwrap();
        let mut histories = Vec::new();
        for (owner, log) in log_rows.iter() {
            if *owner == user_id
                && log.date >= replay_floor
                && habits.iter().any(|habit| habit.id == log.habit_id)
            {
                histories.push((log.habit_id, log.date, log.status));
            }
        }
        histories.sort_by_key(|(habit_id, date, _)| (*habit_id, *date));
        UserHabitState { habits, histories }
    }
}

#[async_trait]
impl HabitRepository for FakeHabits {
    async fn pillar_owned(&self, _user_id: Uuid, pillar_id: Uuid) -> Result<bool, HealthError> {
        Ok(!self.foreign_ids.lock().unwrap().contains(&pillar_id))
    }

    async fn category_owned(&self, _user_id: Uuid, category_id: Uuid) -> Result<bool, HealthError> {
        Ok(!self.foreign_ids.lock().unwrap().contains(&category_id))
    }

    async fn create_routed(
        &self,
        user_id: Uuid,
        new: &NewHabit,
        replay_floor: NaiveDate,
        decide: &super::ports::RoutingDecider,
    ) -> Result<(StoredHabit, HabitRoutingPlan), HealthError> {
        let state = self.state_for(user_id, replay_floor);
        let plan = decide(&state);
        let routed_stage = match plan.decision {
            RoutingDecision::ActivateSeed => HabitStage::Seed,
            RoutingDecision::RouteToIncubator(_) => HabitStage::Incubator,
        };
        let stored = StoredHabit {
            id: Uuid::new_v4(),
            pillar_id: new.pillar_id,
            primary_category_id: new.primary_category_id,
            title: new.title.clone(),
            anchor_event: Some(new.anchor_event.clone()),
            seed_action: Some(new.seed_action.clone()),
            target_action: Some(new.target_action.clone()),
            stage: routed_stage,
            momentum_score: plan.momentum_score,
            created_on: day(0),
            missed_streak_notified_on: None,
            archived_at: None,
        };
        self.seed(user_id, stored.clone());
        Ok((stored, plan))
    }

    async fn activate_routed(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        replay_floor: NaiveDate,
        decide: &super::ports::RoutingDecider,
    ) -> Result<HabitActivationOutcome, HealthError> {
        let rows = self.rows.lock().unwrap();
        let Some(position) = rows
            .iter()
            .position(|(owner, habit)| *owner == user_id && habit.id == habit_id)
        else {
            return Err(HealthError::NotFound("habit"));
        };
        let current = rows[position].1.clone();
        if current.stage != HabitStage::Incubator {
            return Ok(HabitActivationOutcome {
                habit: current,
                activated: false,
                decision: None,
            });
        }
        drop(rows);
        let state = self.state_for(user_id, replay_floor);
        let plan = decide(&state);
        let mut rows = self.rows.lock().unwrap();
        match &plan.decision {
            RoutingDecision::ActivateSeed => {
                rows[position].1.stage = HabitStage::Seed;
                rows[position].1.momentum_score = plan.momentum_score;
                Ok(HabitActivationOutcome {
                    habit: rows[position].1.clone(),
                    activated: true,
                    decision: Some(RoutingDecision::ActivateSeed),
                })
            }
            RoutingDecision::RouteToIncubator(_) => Ok(HabitActivationOutcome {
                habit: rows[position].1.clone(),
                activated: false,
                decision: Some(plan.decision),
            }),
        }
    }

    async fn find(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
    ) -> Result<Option<StoredHabit>, HealthError> {
        Ok(self
            .rows
            .lock()
            .unwrap()
            .iter()
            .find(|(owner, habit)| *owner == user_id && habit.id == habit_id)
            .map(|(_, habit)| habit.clone()))
    }

    async fn list(&self, user_id: Uuid) -> Result<Vec<StoredHabit>, HealthError> {
        Ok(self.rows_for(user_id))
    }

    async fn list_scheduled_page(
        &self,
        after: Option<(Uuid, Uuid)>,
        limit: usize,
    ) -> Result<Vec<(Uuid, Uuid)>, HealthError> {
        let mut pairs: Vec<(Uuid, Uuid)> = self
            .rows
            .lock()
            .unwrap()
            .iter()
            .filter(|(_, habit)| habit.stage != HabitStage::Incubator)
            .map(|(owner, habit)| (*owner, habit.id))
            .collect();
        pairs.sort();
        pairs.retain(|pair| after.is_none_or(|cursor| *pair > cursor));
        pairs.truncate(limit);
        Ok(pairs)
    }

    async fn load_scheduled_page(
        &self,
        pairs: &[(Uuid, Uuid)],
        replay_floor: NaiveDate,
    ) -> Result<Vec<ScheduledHabit>, HealthError> {
        let mut scheduled = Vec::new();
        for (user_id, habit_id) in pairs {
            let UserHabitState { habits, histories } = self.state_for(*user_id, replay_floor);
            let Some(habit) = habits.into_iter().find(|habit| habit.id == *habit_id) else {
                continue;
            };
            let history = histories
                .into_iter()
                .filter(|(id, _, _)| *id == *habit_id)
                .map(|(_, date, status)| (date, status))
                .collect();
            scheduled.push(ScheduledHabit {
                user_id: *user_id,
                habit,
                history,
            });
        }
        Ok(scheduled)
    }

    async fn claim_missed_streak(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        streak_date: NaiveDate,
    ) -> Result<bool, HealthError> {
        let mut rows = self.rows.lock().unwrap();
        let Some((_, habit)) = rows
            .iter_mut()
            .find(|(owner, habit)| *owner == user_id && habit.id == habit_id)
        else {
            return Ok(false);
        };
        if habit.missed_streak_notified_on == Some(streak_date) {
            return Ok(false);
        }
        habit.missed_streak_notified_on = Some(streak_date);
        Ok(true)
    }

    async fn update_projection(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        stage: HabitStage,
        momentum_score: Decimal,
    ) -> Result<(), HealthError> {
        if self.failing.lock().unwrap().contains(&habit_id) {
            return Err(HealthError::Store("simulated store failure".to_owned()));
        }
        let mut rows = self.rows.lock().unwrap();
        let Some((_, habit)) = rows
            .iter_mut()
            .find(|(owner, habit)| *owner == user_id && habit.id == habit_id)
        else {
            return Err(HealthError::NotFound("habit"));
        };
        habit.stage = stage;
        habit.momentum_score = momentum_score;
        Ok(())
    }
}

#[derive(Clone, Default)]
struct FakeHabitLogs {
    rows: Arc<Mutex<Vec<(Uuid, NewHabitLog)>>>,
}

#[async_trait]
impl HabitLogRepository for FakeHabitLogs {
    async fn insert(
        &self,
        user_id: Uuid,
        log: &NewHabitLog,
    ) -> Result<HabitLogInsertOutcome, HealthError> {
        let mut rows = self.rows.lock().unwrap();
        if rows
            .iter()
            .any(|(owner, row)| *owner == user_id && row.client_event_id == log.client_event_id)
        {
            return Ok(HabitLogInsertOutcome { persisted: false });
        }
        rows.push((user_id, log.clone()));
        Ok(HabitLogInsertOutcome { persisted: true })
    }

    async fn histories(
        &self,
        user_id: Uuid,
        habit_ids: &[Uuid],
        from: NaiveDate,
    ) -> Result<Vec<(Uuid, NaiveDate, HabitLogStatus)>, HealthError> {
        let rows = self.rows.lock().unwrap();
        let mut by_key: std::collections::BTreeMap<(Uuid, NaiveDate), HabitLogStatus> =
            std::collections::BTreeMap::new();
        for (owner, log) in rows.iter() {
            if *owner == user_id && habit_ids.contains(&log.habit_id) && log.date >= from {
                by_key.insert((log.habit_id, log.date), log.status);
            }
        }
        Ok(by_key
            .into_iter()
            .map(|((habit_id, date), status)| (habit_id, date, status))
            .collect())
    }
}

fn stored_habit(id: Uuid, stage: HabitStage, momentum: u32, created_on: NaiveDate) -> StoredHabit {
    StoredHabit {
        id,
        pillar_id: PILLAR,
        primary_category_id: None,
        title: "Read 1 page".to_owned(),
        anchor_event: Some("after Fajr".to_owned()),
        seed_action: Some("read 1 page".to_owned()),
        target_action: Some("read 20 pages".to_owned()),
        stage,
        momentum_score: Decimal::from(momentum),
        created_on,
        missed_streak_notified_on: None,
        archived_at: None,
    }
}

fn new_habit_input() -> NewHabitInput {
    NewHabitInput {
        pillar_id: PILLAR,
        primary_category_id: None,
        title: "  Read 1 page  ".to_owned(),
        anchor_event: "after Fajr".to_owned(),
        seed_action: "read 1 page".to_owned(),
        target_action: "read 20 pages".to_owned(),
    }
}

fn habit_services() -> (HabitService, FakeHabits, FakeHabitLogs, FakePublisher) {
    let logs = FakeHabitLogs::default();
    let habits = FakeHabits {
        log_rows: logs.rows.clone(),
        ..FakeHabits::default()
    };
    let publisher = FakePublisher::default();
    let service = HabitService::new(
        Arc::new(habits.clone()),
        Arc::new(logs.clone()),
        Arc::new(publisher.clone()),
    );
    (service, habits, logs, publisher)
}

fn log(habit_id: Uuid, date: NaiveDate, status: HabitLogStatus, key: &str) -> NewHabitLog {
    NewHabitLog {
        habit_id,
        date,
        status,
        client_event_id: key.to_owned(),
    }
}

#[tokio::test]
async fn create_habit_activates_to_seed_when_capacity_available() {
    let (service, habits, _logs, publisher) = habit_services();
    let snapshot: HabitSnapshot = service
        .create_habit(USER, new_habit_input(), day(0))
        .await
        .unwrap();
    assert_eq!(snapshot.stage, HabitStage::Seed);
    assert!(snapshot.unlock_criteria.is_none());
    assert_eq!(snapshot.habit.title, "Read 1 page");
    assert_eq!(snapshot.habit.anchor_event.as_deref(), Some("after Fajr"));
    assert_eq!(snapshot.momentum_score, Decimal::ZERO);
    assert_eq!(snapshot.consecutive_misses, 0);
    assert_eq!(snapshot.progression.consistency_14d_pct, None);
    let rows = habits.rows_for(USER);
    assert_eq!(rows.len(), 1);
    assert_eq!(rows[0].stage, HabitStage::Seed);
    assert_eq!(publisher.events_for(USER).len(), 0);
}

#[tokio::test]
async fn create_third_habit_persists_incubator_stage_and_unlock_explanation() {
    let (service, habits, _logs, _publisher) = habit_services();
    let first = seed_active_habit_with_logs(&service, &habits, "first").await;
    let second = seed_active_habit_with_logs(&service, &habits, "second").await;
    let listed = service.list_habits(USER, day(2), day(2)).await.unwrap();
    for id in [first.id, second.id] {
        let momentum = listed
            .iter()
            .find(|snapshot| snapshot.habit.id == id)
            .map(|snapshot| snapshot.momentum_score)
            .unwrap();
        assert!(
            momentum > Decimal::from(60) && momentum < Decimal::from(70),
            "real replayed stability ~65%, got {momentum}"
        );
    }

    let snapshot = service
        .create_habit(USER, new_habit_input(), day(2))
        .await
        .unwrap();
    assert_eq!(snapshot.stage, HabitStage::Incubator);
    let unlock = snapshot.unlock_criteria.expect("unlock explanation");
    assert_eq!(unlock.active_building, 2);
    assert_eq!(unlock.stability_threshold_pct, 80);
    assert!(unlock.criteria.contains("80%"));
    let rows = habits.rows_for(USER);
    assert_eq!(rows.len(), 3);
    assert_eq!(rows[2].stage, HabitStage::Incubator);
}

async fn seed_active_habit_with_logs(
    service: &HabitService,
    habits: &FakeHabits,
    title: &str,
) -> StoredHabit {
    let habit = stored_habit(Uuid::new_v4(), HabitStage::Seed, 0, day(8));
    habits.seed(USER, habit.clone());
    // 5 done days -> replayed momentum 62.93% (~65%), below the 80% threshold.
    for offset in [7_i64, 6, 5, 4, 3] {
        service
            .log_habit(
                USER,
                habit.id,
                log(
                    habit.id,
                    day(offset),
                    HabitLogStatus::Done,
                    &format!("{title}-{offset}"),
                ),
                day(0),
            )
            .await
            .unwrap();
    }
    habit
}

#[tokio::test]
async fn log_habit_recomputes_persists_and_publishes_missed_consecutive_once() {
    let (service, habits, _logs, publisher) = habit_services();
    let habit = stored_habit(Uuid::new_v4(), HabitStage::Seed, 0, day(10));
    habits.seed(USER, habit.clone());
    for offset in (5..=9).rev() {
        service
            .log_habit(
                USER,
                habit.id,
                log(
                    habit.id,
                    day(offset),
                    HabitLogStatus::Done,
                    &format!("done-{offset}"),
                ),
                day(0),
            )
            .await
            .unwrap();
    }
    let before = habits.rows_for(USER)[0].momentum_score;

    let first_miss = service
        .log_habit(
            USER,
            habit.id,
            log(habit.id, day(4), HabitLogStatus::Skipped, "miss-1"),
            day(0),
        )
        .await
        .unwrap();
    assert!(first_miss.persisted);
    assert_eq!(first_miss.snapshot.consecutive_misses, 1);
    assert_eq!(
        before - first_miss.snapshot.momentum_score,
        Decimal::from(7)
    );
    assert_eq!(publisher.events_for(USER).len(), 0);

    let second_miss = service
        .log_habit(
            USER,
            habit.id,
            log(habit.id, day(3), HabitLogStatus::Skipped, "miss-2"),
            day(0),
        )
        .await
        .unwrap();
    assert_eq!(second_miss.snapshot.consecutive_misses, 2);
    assert_eq!(
        first_miss.snapshot.momentum_score - second_miss.snapshot.momentum_score,
        Decimal::from(14)
    );
    assert_eq!(
        habits.rows_for(USER)[0].momentum_score,
        second_miss.snapshot.momentum_score
    );
    let events = publisher.events_for(USER);
    assert_eq!(events.len(), 1);
    match &events[0] {
        HealthEvent::HabitMissedConsecutive {
            habit_id,
            habit_title,
            consecutive_days,
            date,
        } => {
            assert_eq!(*habit_id, habit.id);
            assert_eq!(habit_title, "Read 1 page");
            assert_eq!(*consecutive_days, 2);
            assert_eq!(*date, day(3));
        }
        other => panic!("unexpected event: {other:?}"),
    }

    // A third consecutive miss does not re-emit (run is already past day two).
    let third_miss: HabitLogResult = service
        .log_habit(
            USER,
            habit.id,
            log(habit.id, day(2), HabitLogStatus::Skipped, "miss-3"),
            day(0),
        )
        .await
        .unwrap();
    assert_eq!(third_miss.snapshot.consecutive_misses, 3);
    assert_eq!(publisher.events_for(USER).len(), 1);
}

#[tokio::test]
async fn log_habit_duplicate_client_event_id_is_idempotent_no_op() {
    let (service, habits, logs, publisher) = habit_services();
    let habit = stored_habit(Uuid::new_v4(), HabitStage::Seed, 0, day(2));
    habits.seed(USER, habit.clone());

    let first = service
        .log_habit(
            USER,
            habit.id,
            log(habit.id, day(0), HabitLogStatus::Done, "evt-1"),
            day(0),
        )
        .await
        .unwrap();
    assert!(first.persisted);
    let replay = service
        .log_habit(
            USER,
            habit.id,
            log(habit.id, day(0), HabitLogStatus::Grace, "evt-1"),
            day(0),
        )
        .await
        .unwrap();
    assert!(!replay.persisted);
    assert_eq!(
        replay.snapshot.momentum_score,
        first.snapshot.momentum_score
    );
    assert_eq!(logs.rows.lock().unwrap().len(), 1);
    assert_eq!(publisher.events_for(USER).len(), 0);
}

#[tokio::test]
async fn log_habit_rejects_future_date_blank_client_event_id_and_unknown_status() {
    let (service, habits, logs, _publisher) = habit_services();
    let habit = stored_habit(Uuid::new_v4(), HabitStage::Seed, 0, day(5));
    habits.seed(USER, habit.clone());

    let future = service
        .log_habit(
            USER,
            habit.id,
            log(habit.id, day(-1), HabitLogStatus::Done, "evt-1"),
            day(0),
        )
        .await
        .unwrap_err();
    assert!(matches!(future, HealthError::Validation(_)));

    let blank = service
        .log_habit(
            USER,
            habit.id,
            log(habit.id, day(0), HabitLogStatus::Done, "  "),
            day(0),
        )
        .await
        .unwrap_err();
    assert!(matches!(blank, HealthError::Validation(_)));

    let before_creation = service
        .log_habit(
            USER,
            habit.id,
            log(habit.id, day(6), HabitLogStatus::Done, "evt-2"),
            day(0),
        )
        .await
        .unwrap_err();
    assert!(matches!(before_creation, HealthError::Validation(_)));
    assert_eq!(logs.rows.lock().unwrap().len(), 0);

    let incubated = stored_habit(Uuid::new_v4(), HabitStage::Incubator, 0, day(5));
    habits.seed(USER, incubated.clone());
    let rejected = service
        .log_habit(
            USER,
            incubated.id,
            log(incubated.id, day(0), HabitLogStatus::Done, "evt-3"),
            day(0),
        )
        .await
        .unwrap_err();
    assert!(matches!(rejected, HealthError::Validation(_)));
}

#[tokio::test]
async fn activate_habit_promotes_incubator_to_seed_when_slot_free() {
    let (service, habits, _logs, _publisher) = habit_services();
    habits.seed(
        USER,
        stored_habit(Uuid::new_v4(), HabitStage::Seed, 65, day(0)),
    );
    let waiting = stored_habit(Uuid::new_v4(), HabitStage::Incubator, 0, day(1));
    habits.seed(USER, waiting.clone());

    let snapshot = service
        .activate_habit(USER, waiting.id, day(0), day(0))
        .await
        .unwrap();
    assert_eq!(snapshot.stage, HabitStage::Seed);
    assert!(snapshot.unlock_criteria.is_none());
    let stored = habits
        .rows_for(USER)
        .into_iter()
        .find(|habit| habit.id == waiting.id)
        .unwrap();
    assert_eq!(stored.stage, HabitStage::Seed);
}

#[tokio::test]
async fn activate_habit_returns_unlock_explanation_when_capacity_full() {
    let (service, habits, _logs, _publisher) = habit_services();
    habits.seed(
        USER,
        stored_habit(Uuid::new_v4(), HabitStage::Seed, 65, day(0)),
    );
    habits.seed(
        USER,
        stored_habit(Uuid::new_v4(), HabitStage::Rooted, 72, day(0)),
    );
    let waiting = stored_habit(Uuid::new_v4(), HabitStage::Incubator, 0, day(1));
    habits.seed(USER, waiting.clone());

    let snapshot = service
        .activate_habit(USER, waiting.id, day(0), day(0))
        .await
        .unwrap();
    assert_eq!(snapshot.stage, HabitStage::Incubator);
    let unlock = snapshot.unlock_criteria.expect("unlock explanation");
    assert_eq!(unlock.active_building, 2);
    let stored = habits
        .rows_for(USER)
        .into_iter()
        .find(|habit| habit.id == waiting.id)
        .unwrap();
    assert_eq!(stored.stage, HabitStage::Incubator);
}

#[tokio::test]
async fn list_and_get_return_fresh_snapshots_without_persisting_or_emitting() {
    let (service, habits, logs, publisher) = habit_services();
    let habit = stored_habit(Uuid::new_v4(), HabitStage::Seed, 0, day(5));
    habits.seed(USER, habit.clone());
    logs.insert(USER, &log(habit.id, day(1), HabitLogStatus::Done, "evt-a"))
        .await
        .unwrap();
    logs.insert(USER, &log(habit.id, day(0), HabitLogStatus::Done, "evt-b"))
        .await
        .unwrap();

    let listed = service.list_habits(USER, day(0), day(0)).await.unwrap();
    assert_eq!(listed.len(), 1);
    assert!(listed[0].momentum_score > Decimal::ZERO);
    let fetched = service
        .get_habit(USER, habit.id, day(0), day(0))
        .await
        .unwrap();
    assert_eq!(fetched.momentum_score, listed[0].momentum_score);
    // Projection in storage is untouched by reads and nothing is emitted.
    assert_eq!(habits.rows_for(USER)[0].momentum_score, Decimal::ZERO);
    assert_eq!(publisher.events_for(USER).len(), 0);

    let missing = service
        .get_habit(USER, Uuid::new_v4(), day(0), day(0))
        .await
        .unwrap_err();
    assert!(matches!(missing, HealthError::NotFound("habit")));
}

#[tokio::test]
async fn create_habit_rejects_foreign_pillar_and_category() {
    let (service, habits, _logs, _publisher) = habit_services();
    let foreign_pillar = Uuid::new_v4();
    habits.foreign_ids.lock().unwrap().push(foreign_pillar);
    let mut input = new_habit_input();
    input.pillar_id = foreign_pillar;
    let error = service.create_habit(USER, input, day(0)).await.unwrap_err();
    assert!(matches!(error, HealthError::Validation(_)));

    let foreign_category = Uuid::new_v4();
    habits.foreign_ids.lock().unwrap().push(foreign_category);
    let mut input = new_habit_input();
    input.primary_category_id = Some(foreign_category);
    let error = service.create_habit(USER, input, day(0)).await.unwrap_err();
    assert!(matches!(error, HealthError::Validation(_)));
    assert_eq!(habits.rows_for(USER).len(), 0);
}

#[tokio::test]
async fn list_and_get_reject_future_as_of() {
    let (service, _habits, _logs, _publisher) = habit_services();
    let future = day(0) + Duration::days(1);
    let error = service.list_habits(USER, future, day(0)).await.unwrap_err();
    assert!(matches!(error, HealthError::Validation(_)));
    let error = service
        .get_habit(USER, Uuid::new_v4(), future, day(0))
        .await
        .unwrap_err();
    assert!(matches!(error, HealthError::Validation(_)));
}

#[tokio::test]
async fn log_habit_emits_when_silent_gap_crosses_second_miss() {
    let (service, habits, _logs, publisher) = habit_services();
    let habit = stored_habit(Uuid::new_v4(), HabitStage::Seed, 0, day(10));
    habits.seed(USER, habit.clone());
    for offset in [9_i64, 8, 7, 6] {
        service
            .log_habit(
                USER,
                habit.id,
                log(
                    habit.id,
                    day(offset),
                    HabitLogStatus::Done,
                    &format!("done-{offset}"),
                ),
                day(0),
            )
            .await
            .unwrap();
    }
    // Day 5 skipped: run of one, no event.
    service
        .log_habit(
            USER,
            habit.id,
            log(habit.id, day(5), HabitLogStatus::Skipped, "skip-5"),
            day(0),
        )
        .await
        .unwrap();
    assert_eq!(publisher.events_for(USER).len(), 0);

    // Day 3 skipped with day 4 silent: the streak reached two on day 4, so
    // the event emits once even though the run at day 3 is three days long.
    service
        .log_habit(
            USER,
            habit.id,
            log(habit.id, day(3), HabitLogStatus::Skipped, "skip-3"),
            day(0),
        )
        .await
        .unwrap();
    let events = publisher.events_for(USER);
    assert_eq!(events.len(), 1);
    match &events[0] {
        HealthEvent::HabitMissedConsecutive {
            habit_id,
            consecutive_days,
            date,
            ..
        } => {
            assert_eq!(*habit_id, habit.id);
            assert_eq!(*consecutive_days, 2);
            assert_eq!(*date, day(4));
        }
        other => panic!("unexpected event: {other:?}"),
    }

    // A later grace write never re-emits for the same streak.
    service
        .log_habit(
            USER,
            habit.id,
            log(habit.id, day(2), HabitLogStatus::Grace, "grace-2"),
            day(0),
        )
        .await
        .unwrap();
    assert_eq!(publisher.events_for(USER).len(), 1);
}

#[tokio::test]
async fn daily_scan_emits_for_two_silent_missed_days_without_a_write() {
    let (service, habits, _logs, publisher) = habit_services();
    let habit = stored_habit(Uuid::new_v4(), HabitStage::Seed, 0, day(10));
    habits.seed(USER, habit.clone());
    // Done days end on day(5); day(4) and day(3) pass with no log at all.
    for offset in [9_i64, 8, 7, 6, 5] {
        service
            .log_habit(
                USER,
                habit.id,
                log(
                    habit.id,
                    day(offset),
                    HabitLogStatus::Done,
                    &format!("done-{offset}"),
                ),
                day(2),
            )
            .await
            .unwrap();
    }
    assert_eq!(publisher.events_for(USER).len(), 0);

    // On day(2) the last completed day is day(3): the second silent miss.
    let emitted_count = service.run_daily_missed_scan(day(2)).await.unwrap();
    assert_eq!(emitted_count, 1, "silent day two emits without any write");
    let events = publisher.events_for(USER);
    assert_eq!(events.len(), 1);
    match &events[0] {
        HealthEvent::HabitMissedConsecutive {
            habit_id,
            consecutive_days,
            date,
            ..
        } => {
            assert_eq!(*habit_id, habit.id);
            assert_eq!(*consecutive_days, 2);
            assert_eq!(*date, day(3));
        }
        other => panic!("unexpected event: {other:?}"),
    }
    // The persisted projection was refreshed by the scan as well.
    let stored = habits
        .rows_for(USER)
        .into_iter()
        .find(|row| row.id == habit.id)
        .unwrap();
    assert!(stored.momentum_score < Decimal::from(50));

    // Re-running the same day's scan never double-emits.
    assert_eq!(service.run_daily_missed_scan(day(2)).await.unwrap(), 0);
    assert_eq!(publisher.events_for(USER).len(), 1);

    // A habit with no log history never reports silent misses.
    let fresh = stored_habit(Uuid::new_v4(), HabitStage::Seed, 0, day(3));
    habits.seed(USER, fresh.clone());
    assert_eq!(service.run_daily_missed_scan(day(2)).await.unwrap(), 0);
    assert_eq!(publisher.events_for(USER).len(), 1);
}

#[tokio::test]
async fn create_habit_without_history_reports_zero_misses() {
    let (service, _habits, _logs, _publisher) = habit_services();
    let snapshot = service
        .create_habit(USER, new_habit_input(), day(0))
        .await
        .unwrap();
    assert_eq!(snapshot.stage, HabitStage::Seed);
    assert_eq!(snapshot.consecutive_misses, 0);
    assert_eq!(snapshot.progression.consistency_14d_pct, None);

    // A seeded habit that is read on a day with no log yet does not count the
    // still-in-progress day as a miss either.
    let listed = service.list_habits(USER, day(0), day(0)).await.unwrap();
    assert_eq!(listed.len(), 1);
    assert_eq!(listed[0].consecutive_misses, 0);
    assert_eq!(listed[0].momentum_score, Decimal::ZERO);
}

#[tokio::test]
async fn daily_scan_catches_up_after_downtime_and_survives_restart() {
    let (service, habits, logs, publisher) = habit_services();
    let habit = stored_habit(Uuid::new_v4(), HabitStage::Seed, 0, day(12));
    habits.seed(USER, habit.clone());
    for offset in [11_i64, 10, 9, 8, 7] {
        service
            .log_habit(
                USER,
                habit.id,
                log(
                    habit.id,
                    day(offset),
                    HabitLogStatus::Done,
                    &format!("d-{offset}"),
                ),
                day(0),
            )
            .await
            .unwrap();
    }
    // Silent days start at day(6) and day(5) (day-two = day(5)); the scan does
    // not run until day(0), several days late.
    let emitted = service.run_daily_missed_scan(day(0)).await.unwrap();
    assert_eq!(emitted, 1, "late scan catches up the missed day-two streak");
    let events = publisher.events_for(USER);
    assert_eq!(events.len(), 1);
    match &events[0] {
        HealthEvent::HabitMissedConsecutive {
            consecutive_days,
            date,
            ..
        } => {
            assert_eq!(*consecutive_days, 2);
            assert_eq!(*date, day(5), "event carries the day-two date");
        }
        other => panic!("unexpected event: {other:?}"),
    }

    // A fresh service instance (process restart / second replica) re-running
    // the same scan never re-emits because the marker is persisted.
    let restarted = HabitService::new(
        Arc::new(habits.clone()),
        Arc::new(logs.clone()),
        Arc::new(publisher.clone()),
    );
    assert_eq!(restarted.run_daily_missed_scan(day(0)).await.unwrap(), 0);
    assert_eq!(publisher.events_for(USER).len(), 1);
}

#[tokio::test]
async fn daily_scan_isolates_per_habit_store_errors() {
    let (service, habits, _logs, publisher) = habit_services();
    let healthy = stored_habit(Uuid::new_v4(), HabitStage::Seed, 0, day(10));
    let broken = stored_habit(Uuid::new_v4(), HabitStage::Seed, 0, day(10));
    habits.seed(USER, healthy.clone());
    habits.seed(USER, broken.clone());
    for (habit, prefix) in [(&healthy, "healthy"), (&broken, "broken")] {
        for offset in [9_i64, 8, 7, 6, 5] {
            service
                .log_habit(
                    USER,
                    habit.id,
                    log(
                        habit.id,
                        day(offset),
                        HabitLogStatus::Done,
                        &format!("{prefix}-{offset}"),
                    ),
                    day(2),
                )
                .await
                .unwrap();
        }
    }
    habits.failing.lock().unwrap().push(broken.id);

    let emitted = service.run_daily_missed_scan(day(2)).await.unwrap();
    assert_eq!(emitted, 1, "one failing habit never aborts the scan");
    let events = publisher.events_for(USER);
    assert_eq!(events.len(), 1);
    match &events[0] {
        HealthEvent::HabitMissedConsecutive { habit_id, .. } => {
            assert_eq!(*habit_id, healthy.id);
        }
        other => panic!("unexpected event: {other:?}"),
    }
    let broken_row = habits
        .rows_for(USER)
        .into_iter()
        .find(|row| row.id == broken.id)
        .unwrap();
    assert_eq!(broken_row.missed_streak_notified_on, None);

    // Once the store recovers, the next scan publishes the skipped habit.
    habits.failing.lock().unwrap().clear();
    let emitted = service.run_daily_missed_scan(day(2)).await.unwrap();
    assert_eq!(emitted, 1);
    assert_eq!(publisher.events_for(USER).len(), 2);
}

#[tokio::test]
async fn daily_scan_never_reemits_a_run_older_than_the_momentum_horizon() {
    let (service, habits, logs, publisher) = habit_services();
    let habit = stored_habit(Uuid::new_v4(), HabitStage::Seed, 0, day(60));
    habits.seed(USER, habit.clone());
    // Done days day(59)..=day(30), then silence from day(29): the miss run
    // started well before the 21-day momentum horizon.
    for offset in (30..=59).rev() {
        logs.insert(
            USER,
            &log(
                habit.id,
                day(offset),
                HabitLogStatus::Done,
                &format!("long-{offset}"),
            ),
        )
        .await
        .unwrap();
    }
    let first = service.run_daily_missed_scan(day(0)).await.unwrap();
    assert_eq!(
        first, 1,
        "the long run emits exactly once on the first scan"
    );
    let events = publisher.events_for(USER);
    assert_eq!(events.len(), 1);
    match &events[0] {
        HealthEvent::HabitMissedConsecutive { date, .. } => {
            assert_eq!(*date, day(28), "day-two date of the run that began day(29)");
        }
        other => panic!("unexpected event: {other:?}"),
    }

    // Subsequent daily scans slide the horizon forward but the day-two date
    // stays day(28), so the persisted claim blocks any re-emission.
    for offset in [-1_i64, -2, -3] {
        let today = day(offset);
        assert_eq!(
            service.run_daily_missed_scan(today).await.unwrap(),
            0,
            "daily scan on {today} must not re-emit the same streak"
        );
    }
    assert_eq!(publisher.events_for(USER).len(), 1);
}
