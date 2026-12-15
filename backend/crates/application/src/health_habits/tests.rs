//! Behavioural tests for the Daily Energy Readiness use case with in-memory
//! ports (TASK-302).
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::sync::{Arc, Mutex};

use async_trait::async_trait;
use chrono::{Duration, NaiveDate};
use lifeos_domain::health_habits::{
    AnomalySeverity, AnomalyTrigger, DailyHrv, DailyRhr, ReadinessWindow, SleepNight,
};
use uuid::Uuid;

use super::ports::{
    DailyReadinessRepository, HealthEvent, HealthEventPublisher, NewDailyReadiness,
    ReadinessWindowPort, RegimenCompliancePort, RegimenMiss, StoredDailyReadiness,
};
use super::service::ReadinessService;
use super::HealthError;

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
