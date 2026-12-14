//! Behavioural tests for the orchestrator with in-memory ports.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{
    collections::HashMap,
    sync::{
        atomic::{AtomicBool, AtomicU32, AtomicU64, Ordering},
        Mutex,
    },
};

use async_trait::async_trait;
use chrono::{DateTime, TimeZone, Utc};
use lifeos_domain::notifications::{
    guardrails, AnomalySeverity, CooldownUpdate, EventPayload, NotificationEvent, Tier,
    TransactionRoute,
};
use serde_json::Value;
use uuid::Uuid;

use super::ports::{
    DeviceToken, DeviceTokenReader, LaserStateProvider, NewNotification, NotificationRecord,
    NotificationStatus, NotificationStore, NudgeState, NudgeStateStore, PushDispatcher,
    PushRequest,
};
use super::service::{HandleOutcome, NotificationOrchestratorService};

const USER: Uuid = Uuid::from_u128(7);

#[derive(Clone)]
struct Stored {
    id: Uuid,
    new: NewNotification,
    status: NotificationStatus,
    deliver_at: Option<DateTime<Utc>>,
    delivered_at: Option<DateTime<Utc>>,
    updated_at: DateTime<Utc>,
}

#[derive(Default)]
struct FakeStore {
    rows: Mutex<Vec<Stored>>,
    capped_today: AtomicU32,
    next_id: AtomicU64,
}

impl FakeStore {
    fn with_capped(capped: u32) -> Self {
        let store = Self::default();
        store.capped_today.store(capped, Ordering::SeqCst);
        store
    }

    fn rows(&self) -> Vec<Stored> {
        self.rows.lock().unwrap().clone()
    }

    fn record(row: &Stored) -> NotificationRecord {
        NotificationRecord {
            id: row.id,
            user_id: row.new.user_id,
            event_name: row.new.event_name.clone(),
            tier: row.new.tier,
            category: row.new.category,
            title: row.new.title.clone(),
            body: row.new.body.clone(),
            payload: row.new.payload.clone(),
            status: row.status,
            deliver_at: row.deliver_at,
            updated_at: row.updated_at,
        }
    }

    fn set_updated_at(&self, id: Uuid, updated_at: DateTime<Utc>) {
        let mut rows = self.rows.lock().unwrap();
        let row = rows.iter_mut().find(|row| row.id == id).unwrap();
        row.updated_at = updated_at;
    }
}

#[async_trait]
impl NotificationStore for FakeStore {
    async fn insert(
        &self,
        new: &NewNotification,
    ) -> Result<Option<Uuid>, super::NotificationError> {
        let mut rows = self.rows.lock().unwrap();
        if rows
            .iter()
            .any(|row| row.new.idempotency_key == new.idempotency_key)
        {
            return Ok(None);
        }
        let id = Uuid::from_u128(u128::from(self.next_id.fetch_add(1, Ordering::SeqCst) + 1));
        rows.push(Stored {
            id,
            new: new.clone(),
            status: new.status,
            deliver_at: new.deliver_at,
            delivered_at: None,
            updated_at: Utc.with_ymd_and_hms(2026, 12, 14, 6, 0, 0).unwrap(),
        });
        Ok(Some(id))
    }

    async fn find_by_idempotency(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
    ) -> Result<Option<NotificationRecord>, super::NotificationError> {
        Ok(self
            .rows()
            .into_iter()
            .find(|row| row.new.user_id == user_id && row.new.idempotency_key == idempotency_key)
            .map(|row| Self::record(&row)))
    }

    async fn timezone(&self, _user_id: Uuid) -> Result<String, super::NotificationError> {
        Ok("Africa/Cairo".to_owned())
    }

    async fn capped_nudges_sent_today(
        &self,
        _user_id: Uuid,
        _now: DateTime<Utc>,
    ) -> Result<u32, super::NotificationError> {
        Ok(self.capped_today.load(Ordering::SeqCst))
    }

    async fn load_due_digest(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<Vec<NotificationRecord>, super::NotificationError> {
        Ok(self
            .rows()
            .into_iter()
            .filter(|row| {
                row.new.user_id == user_id
                    && matches!(
                        row.status,
                        NotificationStatus::DemotedDigest
                            | NotificationStatus::DeferredQuiet
                            | NotificationStatus::DigestBatched
                    )
                    && row.deliver_at.is_some_and(|due| due <= now)
            })
            .map(|row| Self::record(&row))
            .collect())
    }

    async fn load_laser_queued(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<NotificationRecord>, super::NotificationError> {
        Ok(self
            .rows()
            .into_iter()
            .filter(|row| {
                row.new.user_id == user_id
                    && row.status == NotificationStatus::Queued
                    && row.deliver_at.is_none()
            })
            .map(|row| Self::record(&row))
            .collect())
    }

    async fn claim_queued(
        &self,
        user_id: Uuid,
        id: Uuid,
    ) -> Result<bool, super::NotificationError> {
        let mut rows = self.rows.lock().unwrap();
        let Some(row) = rows
            .iter_mut()
            .find(|row| row.id == id && row.new.user_id == user_id)
        else {
            return Ok(false);
        };
        if row.status != NotificationStatus::Queued || row.deliver_at.is_some() {
            return Ok(false);
        }
        row.status = NotificationStatus::Dispatching;
        Ok(true)
    }

    async fn claim_due(
        &self,
        user_id: Uuid,
        id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<bool, super::NotificationError> {
        let mut rows = self.rows.lock().unwrap();
        let Some(row) = rows
            .iter_mut()
            .find(|row| row.id == id && row.new.user_id == user_id)
        else {
            return Ok(false);
        };
        let claimable = matches!(
            row.status,
            NotificationStatus::DemotedDigest
                | NotificationStatus::DeferredQuiet
                | NotificationStatus::DigestBatched
        ) && row.deliver_at.is_some_and(|due| due <= now);
        if !claimable {
            return Ok(false);
        }
        row.status = NotificationStatus::Dispatching;
        Ok(true)
    }

    async fn update_status(
        &self,
        _user_id: Uuid,
        id: Uuid,
        status: NotificationStatus,
        deliver_at: Option<DateTime<Utc>>,
        delivered_at: Option<DateTime<Utc>>,
    ) -> Result<(), super::NotificationError> {
        let mut rows = self.rows.lock().unwrap();
        let row = rows.iter_mut().find(|row| row.id == id).unwrap();
        row.status = status;
        row.deliver_at = deliver_at;
        row.delivered_at = delivered_at;
        row.updated_at = Utc::now();
        Ok(())
    }

    async fn users_with_due_digest(
        &self,
        now: DateTime<Utc>,
    ) -> Result<Vec<Uuid>, super::NotificationError> {
        Ok(self
            .rows()
            .into_iter()
            .filter(|row| {
                matches!(
                    row.status,
                    NotificationStatus::DemotedDigest | NotificationStatus::DeferredQuiet
                ) && row.deliver_at.is_some_and(|due| due <= now)
            })
            .map(|row| row.new.user_id)
            .collect())
    }

    async fn users_with_laser_queue(&self) -> Result<Vec<Uuid>, super::NotificationError> {
        Ok(self
            .rows()
            .into_iter()
            .filter(|row| row.status == NotificationStatus::Queued && row.deliver_at.is_none())
            .map(|row| row.new.user_id)
            .collect())
    }
}

#[derive(Default)]
struct FakeNudge {
    states: Mutex<HashMap<String, NudgeState>>,
}

#[async_trait]
impl NudgeStateStore for FakeNudge {
    async fn get(
        &self,
        _user_id: Uuid,
        nudge_type: &str,
    ) -> Result<Option<NudgeState>, super::NotificationError> {
        Ok(self.states.lock().unwrap().get(nudge_type).copied())
    }

    async fn record_dismissal(
        &self,
        _user_id: Uuid,
        nudge_type: &str,
        now: DateTime<Utc>,
    ) -> Result<CooldownUpdate, super::NotificationError> {
        let current = self
            .states
            .lock()
            .unwrap()
            .get(nudge_type)
            .copied()
            .unwrap_or_default();
        let update =
            guardrails::advance_cooldown(current.consecutive_dismissals, current.cooldown_stage);
        let cooldown_until = update
            .cooldown_hours
            .map(|hours| now + chrono::Duration::hours(hours))
            .or(current.cooldown_until);
        self.states.lock().unwrap().insert(
            nudge_type.to_owned(),
            NudgeState {
                consecutive_dismissals: update.consecutive_dismissals,
                cooldown_stage: update.cooldown_stage,
                cooldown_until,
            },
        );
        Ok(update)
    }
}

struct FakeLaser {
    active: AtomicBool,
}

impl FakeLaser {
    fn new(active: bool) -> Self {
        Self {
            active: AtomicBool::new(active),
        }
    }
}

#[async_trait]
impl LaserStateProvider for FakeLaser {
    async fn is_active(&self, _user_id: Uuid) -> Result<bool, super::NotificationError> {
        Ok(self.active.load(Ordering::SeqCst))
    }
}

struct FakeTokens {
    tokens: Vec<DeviceToken>,
}

impl FakeTokens {
    fn one() -> Self {
        Self {
            tokens: vec![DeviceToken {
                device_id: Uuid::from_u128(99),
                token: "apns-token".to_owned(),
            }],
        }
    }
}

#[async_trait]
impl DeviceTokenReader for FakeTokens {
    async fn tokens(&self, _user_id: Uuid) -> Result<Vec<DeviceToken>, super::NotificationError> {
        Ok(self.tokens.clone())
    }
}

#[derive(Default)]
struct RecordingPush {
    requests: Mutex<Vec<PushRequest>>,
}

impl RecordingPush {
    fn requests(&self) -> Vec<PushRequest> {
        self.requests.lock().unwrap().clone()
    }
}

#[async_trait]
impl PushDispatcher for RecordingPush {
    async fn dispatch(&self, request: &PushRequest) -> Result<(), super::NotificationError> {
        self.requests.lock().unwrap().push(request.clone());
        Ok(())
    }
}

struct FlakyPush {
    remaining_failures: AtomicU32,
    inner: RecordingPush,
}

impl FlakyPush {
    fn fail_once() -> Self {
        Self {
            remaining_failures: AtomicU32::new(1),
            inner: RecordingPush::default(),
        }
    }
}

#[async_trait]
impl PushDispatcher for FlakyPush {
    async fn dispatch(&self, request: &PushRequest) -> Result<(), super::NotificationError> {
        if self
            .remaining_failures
            .fetch_update(Ordering::SeqCst, Ordering::SeqCst, |value| {
                value.checked_sub(1)
            })
            .is_ok()
        {
            return Err(super::NotificationError::Push(
                "simulated APNs failure".to_owned(),
            ));
        }
        self.inner.dispatch(request).await
    }
}

struct Harness {
    store: std::sync::Arc<FakeStore>,
    nudge: std::sync::Arc<FakeNudge>,
    laser: std::sync::Arc<FakeLaser>,
    push: std::sync::Arc<RecordingPush>,
    service: NotificationOrchestratorService,
}

fn harness(capped_today: u32, laser_active: bool) -> Harness {
    let store = std::sync::Arc::new(FakeStore::with_capped(capped_today));
    let nudge = std::sync::Arc::new(FakeNudge::default());
    let laser = std::sync::Arc::new(FakeLaser::new(laser_active));
    let push = std::sync::Arc::new(RecordingPush::default());
    let service = NotificationOrchestratorService::new(
        store.clone(),
        nudge.clone(),
        laser.clone(),
        std::sync::Arc::new(FakeTokens::one()),
        push.clone(),
    );
    Harness {
        store,
        nudge,
        laser,
        push,
        service,
    }
}

fn at(hour: u32, minute: u32) -> DateTime<Utc> {
    Utc.with_ymd_and_hms(2026, 12, 14, hour, minute, 0).unwrap()
}

fn event(event_id: &str, payload: EventPayload) -> NotificationEvent {
    NotificationEvent {
        event_id: event_id.to_owned(),
        user_id: USER,
        occurred_at: at(10, 0),
        payload,
    }
}

fn habit() -> NotificationEvent {
    event(
        "evt-habit",
        EventPayload::HabitMissed {
            habit_title: "Evening walk".to_owned(),
            days: 2,
        },
    )
}

fn relative_reminder() -> NotificationEvent {
    event(
        "evt-relative",
        EventPayload::CommitmentCreated {
            description: "Call your uncle".to_owned(),
        },
    )
}

fn severe_anomaly() -> NotificationEvent {
    event(
        "evt-anomaly",
        EventPayload::BiometricAnomaly {
            severity: AnomalySeverity::Severe,
            summary: "RHR +12 bpm for three nights".to_owned(),
        },
    )
}

#[tokio::test]
async fn acceptance_one_demotes_the_fourth_nudge_into_the_evening_digest() {
    let harness = harness(3, false);
    let now = at(10, 0); // 12:00 Cairo
    let outcome = harness.service.handle_event(now, habit()).await.unwrap();
    assert_eq!(outcome, HandleOutcome::Demoted);
    assert!(harness.push.requests().is_empty(), "no push for a demotion");
    let rows = harness.store.rows();
    assert_eq!(rows.len(), 1);
    assert_eq!(rows[0].status, NotificationStatus::DemotedDigest);
    assert_eq!(
        rows[0].deliver_at,
        Some(Utc.with_ymd_and_hms(2026, 12, 14, 18, 0, 0).unwrap()),
        "next 20:00 Cairo == 18:00 UTC"
    );
}

#[tokio::test]
async fn acceptance_two_laser_bypasses_urgent_and_queues_gentle_nudges() {
    let harness = harness(0, true);
    let now = at(10, 0);
    let urgent = harness
        .service
        .handle_event(now, severe_anomaly())
        .await
        .unwrap();
    assert!(matches!(
        urgent,
        HandleOutcome::Dispatched {
            tier: Tier::Urgent,
            ..
        }
    ));
    assert_eq!(
        harness.push.requests().len(),
        1,
        "Tier 3 pushed immediately"
    );

    let queued = harness
        .service
        .handle_event(now, relative_reminder())
        .await
        .unwrap();
    assert_eq!(queued, HandleOutcome::Queued);
    assert_eq!(harness.push.requests().len(), 1, "Tier 2 held");

    harness.laser.active.store(false, Ordering::SeqCst);
    let flushed = harness.service.flush_laser_queue(now, USER).await.unwrap();
    assert_eq!(flushed, 1);
    assert_eq!(harness.push.requests().len(), 2, "delivered on Laser end");
    let rows = harness.store.rows();
    let queued_row = rows
        .iter()
        .find(|row| row.new.idempotency_key == "evt-relative")
        .unwrap();
    assert_eq!(queued_row.status, NotificationStatus::Delivered);
}

#[tokio::test]
async fn duplicate_events_never_double_send() {
    let harness = harness(0, false);
    let now = at(10, 0);
    assert!(matches!(
        harness.service.handle_event(now, habit()).await.unwrap(),
        HandleOutcome::Dispatched { .. }
    ));
    assert_eq!(
        harness.service.handle_event(now, habit()).await.unwrap(),
        HandleOutcome::Duplicate
    );
    assert_eq!(harness.store.rows().len(), 1);
    assert_eq!(harness.push.requests().len(), 1);
}

#[tokio::test]
async fn retried_job_redelivers_a_previously_failed_push() {
    let harness = harness(0, false);
    let now = at(10, 0);
    let event = habit();
    let outcome = harness
        .service
        .handle_event(now, event.clone())
        .await
        .unwrap();
    assert!(matches!(outcome, HandleOutcome::Dispatched { .. }));
    let id = harness.store.rows()[0].id;
    harness
        .store
        .update_status(USER, id, NotificationStatus::Failed, None, None)
        .await
        .unwrap();
    let outcome = harness.service.handle_event(now, event).await.unwrap();
    assert!(matches!(outcome, HandleOutcome::Dispatched { .. }));
    assert_eq!(harness.push.requests().len(), 2, "the retry re-dispatches");
    assert_eq!(
        harness.store.rows()[0].status,
        NotificationStatus::Delivered
    );
}

#[tokio::test]
async fn two_dismissals_open_the_cooldown_and_suppress_the_next_nudge() {
    let harness = harness(0, false);
    let now = at(10, 0);
    let dismissal = |id: &str| {
        event(
            id,
            EventPayload::NotificationDismissed {
                notification_id: Uuid::from_u128(1),
                nudge_type: "habit.missed_consecutive".to_owned(),
            },
        )
    };
    // Real flow: deliver a nudge, dismiss it, deliver the next, dismiss it.
    for (nudge_id, dismissal_id) in [("evt-nudge-1", "evt-d1"), ("evt-nudge-2", "evt-d2")] {
        let outcome = harness
            .service
            .handle_event(
                now,
                event(
                    nudge_id,
                    EventPayload::HabitMissed {
                        habit_title: "Evening walk".to_owned(),
                        days: 2,
                    },
                ),
            )
            .await
            .unwrap();
        assert!(matches!(outcome, HandleOutcome::Dispatched { .. }));
        harness
            .service
            .handle_event(now, dismissal(dismissal_id))
            .await
            .unwrap();
    }
    let state = harness
        .nudge
        .get(USER, "habit.missed_consecutive")
        .await
        .unwrap()
        .unwrap();
    assert_eq!(state.consecutive_dismissals, 2);
    assert_eq!(state.cooldown_stage, 0);
    assert_eq!(
        state.cooldown_until,
        Some(now + chrono::Duration::hours(4)),
        "two consecutive dismissals open the 4h rung"
    );

    let outcome = harness.service.handle_event(now, habit()).await.unwrap();
    assert_eq!(outcome, HandleOutcome::Suppressed);
    assert_eq!(harness.push.requests().len(), 2, "only the two deliveries");
    let rows = harness.store.rows();
    assert_eq!(
        rows.last().unwrap().status,
        NotificationStatus::SuppressedCooldown
    );
}

#[tokio::test]
async fn quiet_hours_defer_tier_two_until_wake() {
    let harness = harness(0, false);
    let now = Utc.with_ymd_and_hms(2026, 12, 14, 21, 30, 0).unwrap(); // 23:30 Cairo
    let outcome = harness
        .service
        .handle_event(now, relative_reminder())
        .await
        .unwrap();
    assert_eq!(outcome, HandleOutcome::Deferred);
    assert!(harness.push.requests().is_empty());
    let rows = harness.store.rows();
    assert_eq!(rows[0].status, NotificationStatus::DeferredQuiet);
    assert_eq!(
        rows[0].deliver_at,
        Some(Utc.with_ymd_and_hms(2026, 12, 15, 5, 0, 0).unwrap())
    );
}

#[tokio::test]
async fn tier_zero_is_persisted_silently() {
    let harness = harness(0, false);
    let outcome = harness
        .service
        .handle_event(
            at(10, 0),
            event(
                "evt-readiness",
                EventPayload::ReadinessComputed { score: 62 },
            ),
        )
        .await
        .unwrap();
    assert!(matches!(
        outcome,
        HandleOutcome::Dispatched {
            tier: Tier::SilentLog,
            ..
        }
    ));
    assert!(harness.push.requests().is_empty());
    assert_eq!(
        harness.store.rows()[0].status,
        NotificationStatus::SilentLog
    );
}

#[tokio::test]
async fn transactional_review_is_never_demoted_by_the_cap() {
    let harness = harness(3, false);
    let outcome = harness
        .service
        .handle_event(
            at(10, 0),
            event(
                "evt-tx",
                EventPayload::TransactionCaptured {
                    route: TransactionRoute::Review,
                    fraud_flag: false,
                    summary: "Zayed Coffee 45.00 EGP".to_owned(),
                },
            ),
        )
        .await
        .unwrap();
    assert!(matches!(
        outcome,
        HandleOutcome::Dispatched {
            tier: Tier::Nudge,
            ..
        }
    ));
    assert_eq!(harness.push.requests().len(), 1);
}

#[tokio::test]
async fn tier_one_events_are_batched_into_the_evening_digest() {
    let harness = harness(0, false);
    let now = at(10, 0); // 12:00 Cairo
    let outcome = harness
        .service
        .handle_event(
            now,
            event(
                "evt-refill",
                EventPayload::RegimenRefillDue {
                    regimen_name: "Magnesium".to_owned(),
                    days_left: 5,
                },
            ),
        )
        .await
        .unwrap();
    assert_eq!(outcome, HandleOutcome::Deferred);
    assert!(
        harness.push.requests().is_empty(),
        "Tier 1 is always batched (Doc 04 §8)"
    );
    let rows = harness.store.rows();
    assert_eq!(rows[0].status, NotificationStatus::DigestBatched);
    assert_eq!(
        rows[0].deliver_at,
        Some(Utc.with_ymd_and_hms(2026, 12, 14, 18, 0, 0).unwrap())
    );
}

#[tokio::test]
async fn due_digest_is_batched_into_one_push() {
    let harness = harness(0, false);
    let now = at(19, 0); // 21:00 Cairo, past the 20:00 digest
    let row = NewNotification {
        user_id: USER,
        idempotency_key: "evt-digest".to_owned(),
        event_name: "habit.missed_consecutive".to_owned(),
        tier: Tier::Digest,
        category: lifeos_domain::notifications::NotificationCategory::Habit,
        title: "Still want this habit?".to_owned(),
        body: "Shrink it to two minutes?".to_owned(),
        payload: Value::Null,
        status: NotificationStatus::DemotedDigest,
        deliver_at: Some(at(18, 0)),
    };
    harness.store.insert(&row).await.unwrap();
    let delivered = harness.service.deliver_due_digest(now, USER).await.unwrap();
    assert_eq!(delivered, 1);
    assert_eq!(
        harness.service.deliver_due_digest(now, USER).await.unwrap(),
        0,
        "a claimed digest is never delivered twice"
    );
    let requests = harness.push.requests();
    assert_eq!(requests.len(), 1);
    assert_eq!(requests[0].title, "Evening digest");
    assert_eq!(requests[0].tier, Tier::Digest);
    assert_eq!(
        harness.store.rows()[0].status,
        NotificationStatus::Delivered
    );
}

#[tokio::test]
async fn a_failed_digest_batch_releases_its_claim_and_retries() {
    let harness = harness(0, false);
    let now = at(19, 0);
    let row = NewNotification {
        user_id: USER,
        idempotency_key: "evt-digest-fail".to_owned(),
        event_name: "habit.missed_consecutive".to_owned(),
        tier: Tier::Digest,
        category: lifeos_domain::notifications::NotificationCategory::Habit,
        title: "Digest item".to_owned(),
        body: "Batched".to_owned(),
        payload: Value::Null,
        status: NotificationStatus::DigestBatched,
        deliver_at: Some(at(18, 0)),
    };
    harness.store.insert(&row).await.unwrap();
    // No tokens means dispatch still succeeds, so force a failure through a
    // dispatcher that rejects the first call.
    let failing = std::sync::Arc::new(FlakyPush::fail_once());
    let service = NotificationOrchestratorService::new(
        harness.store.clone(),
        harness.nudge.clone(),
        harness.laser.clone(),
        std::sync::Arc::new(FakeTokens::one()),
        failing.clone(),
    );
    let error = service.deliver_due_digest(now, USER).await;
    assert!(error.is_err());
    let state = harness.store.rows();
    assert_eq!(
        state[0].status,
        NotificationStatus::DigestBatched,
        "a failed batch releases its claim for the next tick"
    );
    let delivered = service.deliver_due_digest(now, USER).await.unwrap();
    assert_eq!(delivered, 1);
    assert_eq!(
        harness.store.rows()[0].status,
        NotificationStatus::Delivered
    );
}

#[tokio::test]
async fn a_failed_laser_flush_releases_the_row_back_to_the_queue() {
    let harness = harness(0, true);
    let now = at(10, 0);
    harness
        .service
        .handle_event(now, relative_reminder())
        .await
        .unwrap();
    harness
        .laser
        .active
        .store(false, std::sync::atomic::Ordering::SeqCst);
    let failing = std::sync::Arc::new(FlakyPush::fail_once());
    let service = NotificationOrchestratorService::new(
        harness.store.clone(),
        harness.nudge.clone(),
        harness.laser.clone(),
        std::sync::Arc::new(FakeTokens::one()),
        failing,
    );
    assert!(service.flush_laser_queue(now, USER).await.is_err());
    assert_eq!(
        harness.store.rows()[0].status,
        NotificationStatus::Queued,
        "a transient failure releases the claim for the next flush"
    );
    let flushed = service.flush_laser_queue(now, USER).await.unwrap();
    assert_eq!(flushed, 1);
    assert_eq!(
        harness.store.rows()[0].status,
        NotificationStatus::Delivered
    );
}

#[tokio::test]
async fn a_stale_dispatching_row_is_retried() {
    let harness = harness(0, false);
    let now = at(10, 0);
    let event = habit();
    harness
        .service
        .handle_event(now, event.clone())
        .await
        .unwrap();
    let id = harness.store.rows()[0].id;
    harness
        .store
        .update_status(USER, id, NotificationStatus::Dispatching, None, None)
        .await
        .unwrap();
    harness
        .store
        .set_updated_at(id, now - chrono::Duration::minutes(10));
    let outcome = harness.service.handle_event(now, event).await.unwrap();
    assert!(matches!(outcome, HandleOutcome::Dispatched { .. }));
    assert_eq!(
        harness.store.rows()[0].status,
        NotificationStatus::Delivered
    );
}

#[tokio::test]
async fn laser_end_control_event_flushes_the_queue() {
    let harness = harness(0, true);
    let now = at(10, 0);
    harness
        .service
        .handle_event(now, relative_reminder())
        .await
        .unwrap();
    assert_eq!(harness.push.requests().len(), 0);
    harness.laser.active.store(false, Ordering::SeqCst);
    let outcome = harness
        .service
        .handle_event(
            now,
            event(
                "evt-laser",
                EventPayload::LaserStateChanged { active: false },
            ),
        )
        .await
        .unwrap();
    assert_eq!(
        outcome,
        HandleOutcome::Control(lifeos_domain::notifications::ControlAction::LaserEnded)
    );
    assert_eq!(harness.push.requests().len(), 1);
}

#[tokio::test]
async fn maintenance_tick_self_heals_missed_digests_and_laser_ends() {
    let harness = harness(0, true);
    let now = at(19, 0);
    harness
        .service
        .handle_event(at(10, 0), relative_reminder())
        .await
        .unwrap();
    let digest = NewNotification {
        user_id: USER,
        idempotency_key: "evt-digest-tick".to_owned(),
        event_name: "habit.missed_consecutive".to_owned(),
        tier: Tier::Digest,
        category: lifeos_domain::notifications::NotificationCategory::Habit,
        title: "Digest item".to_owned(),
        body: "Batched".to_owned(),
        payload: Value::Null,
        status: NotificationStatus::DemotedDigest,
        deliver_at: Some(at(18, 0)),
    };
    harness.store.insert(&digest).await.unwrap();
    harness.laser.active.store(false, Ordering::SeqCst);
    let outcome = harness.service.maintenance_tick(now).await.unwrap();
    assert_eq!(outcome.digests, 1);
    assert_eq!(outcome.laser_flushes, 1);
}
