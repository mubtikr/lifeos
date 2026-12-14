//! The 4-tier notification orchestrator use-case service (TASK-202).
//!
//! Routing decisions are pure (`lifeos_domain::notifications`); this service
//! loads the user context, persists the row, and dispatches pushes through the
//! ports. Every method takes `now` so tests are deterministic.

use std::sync::Arc;

use chrono::{DateTime, Utc};
use lifeos_domain::notifications::{
    self, guardrails, quiet_hours, render, ControlAction, EventPayload, NotificationEvent,
    RoutingContext, RoutingDecision, Tier,
};
use serde_json::json;
use uuid::Uuid;

use super::error::NotificationError;
use super::ports::{
    DeviceTokenReader, LaserStateProvider, NewNotification, NotificationRecord, NotificationStatus,
    NotificationStore, NudgeStateStore, PushDispatcher, PushRequest,
};

/// Result of handling one event.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum HandleOutcome {
    /// Pushed (or persisted silently for Tier 0).
    Dispatched {
        /// Tier the notification was delivered at.
        tier: Tier,
        /// Row id.
        notification_id: Uuid,
    },
    /// Held until the Laser session ends.
    Queued,
    /// Muted until Sleep Hours end.
    Deferred,
    /// Demoted into the next Evening Digest.
    Demoted,
    /// Suppressed by the dismissal cooldown.
    Suppressed,
    /// A control event changed orchestrator state.
    Control(ControlAction),
    /// The idempotency key already existed.
    Duplicate,
}

/// Summary of one maintenance tick.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct MaintenanceOutcome {
    /// Digest items delivered.
    pub digests: usize,
    /// Laser-queued rows flushed.
    pub laser_flushes: usize,
}

/// Orchestrates one notification from event to delivery.
pub struct NotificationOrchestratorService {
    store: Arc<dyn NotificationStore>,
    nudge: Arc<dyn NudgeStateStore>,
    laser: Arc<dyn LaserStateProvider>,
    tokens: Arc<dyn DeviceTokenReader>,
    push: Arc<dyn PushDispatcher>,
}

impl NotificationOrchestratorService {
    /// Wires the service with its ports.
    #[must_use]
    pub fn new(
        store: Arc<dyn NotificationStore>,
        nudge: Arc<dyn NudgeStateStore>,
        laser: Arc<dyn LaserStateProvider>,
        tokens: Arc<dyn DeviceTokenReader>,
        push: Arc<dyn PushDispatcher>,
    ) -> Self {
        Self {
            store,
            nudge,
            laser,
            tokens,
            push,
        }
    }

    /// Handles one domain event (Doc 04 §8).
    pub async fn handle_event(
        &self,
        now: DateTime<Utc>,
        event: NotificationEvent,
    ) -> Result<HandleOutcome, NotificationError> {
        match &event.payload {
            EventPayload::LaserStateChanged { active } => {
                if *active {
                    return Ok(HandleOutcome::Control(ControlAction::LaserStarted));
                }
                self.flush_laser_queue(now, event.user_id).await?;
                return Ok(HandleOutcome::Control(ControlAction::LaserEnded));
            }
            EventPayload::NotificationDismissed { nudge_type, .. } => {
                self.nudge
                    .record_dismissal(event.user_id, nudge_type, now)
                    .await?;
                return Ok(HandleOutcome::Control(ControlAction::Dismissal));
            }
            _ => {}
        }
        let tier = notifications::tier_for(&event.payload);
        let context = self.context_for(now, &event, tier).await?;
        let decision = notifications::route(&event, context);
        let rendered = render(&event.payload);
        let payload = serde_json::to_value(&event.payload)
            .map_err(|error| NotificationError::InvalidEvent(error.to_string()))?;
        let new = NewNotification {
            user_id: event.user_id,
            idempotency_key: event.event_id.clone(),
            event_name: event.name().as_str().to_owned(),
            tier,
            category: event.payload.category(),
            title: rendered.title,
            body: rendered.body,
            payload,
            status: NotificationStatus::Queued,
            deliver_at: None,
        };
        self.apply_decision(now, &new, decision).await
    }

    async fn apply_decision(
        &self,
        now: DateTime<Utc>,
        new: &NewNotification,
        decision: RoutingDecision,
    ) -> Result<HandleOutcome, NotificationError> {
        match decision {
            RoutingDecision::Control(_) => Ok(HandleOutcome::Control(ControlAction::Dismissal)),
            RoutingDecision::SuppressCooldown => self
                .insert_with(new, NotificationStatus::SuppressedCooldown, None)
                .await
                .map(|inserted| {
                    if inserted.is_some() {
                        HandleOutcome::Suppressed
                    } else {
                        HandleOutcome::Duplicate
                    }
                }),
            RoutingDecision::QueueUntilLaserEnd => self
                .insert_with(new, NotificationStatus::Queued, None)
                .await
                .map(|inserted| {
                    if inserted.is_some() {
                        HandleOutcome::Queued
                    } else {
                        HandleOutcome::Duplicate
                    }
                }),
            RoutingDecision::DeferUntilQuietEnd => {
                let deliver_at = self.next_quiet_end(now, new.user_id).await?;
                self.insert_with(new, NotificationStatus::DeferredQuiet, Some(deliver_at))
                    .await
                    .map(|inserted| {
                        if inserted.is_some() {
                            HandleOutcome::Deferred
                        } else {
                            HandleOutcome::Duplicate
                        }
                    })
            }
            RoutingDecision::DemoteToEveningDigest => {
                let deliver_at = self.next_evening_digest(now, new.user_id).await?;
                self.insert_with(new, NotificationStatus::DemotedDigest, Some(deliver_at))
                    .await
                    .map(|inserted| {
                        if inserted.is_some() {
                            HandleOutcome::Demoted
                        } else {
                            HandleOutcome::Duplicate
                        }
                    })
            }
            RoutingDecision::Dispatch(Tier::Digest) => {
                let deliver_at = self.next_evening_digest(now, new.user_id).await?;
                self.insert_with(new, NotificationStatus::DigestBatched, Some(deliver_at))
                    .await
                    .map(|inserted| {
                        if inserted.is_some() {
                            HandleOutcome::Deferred
                        } else {
                            HandleOutcome::Duplicate
                        }
                    })
            }
            RoutingDecision::Dispatch(tier) => {
                if tier == Tier::SilentLog {
                    let Some(id) = self
                        .insert_with(new, NotificationStatus::SilentLog, None)
                        .await?
                    else {
                        return Ok(HandleOutcome::Duplicate);
                    };
                    return Ok(HandleOutcome::Dispatched {
                        tier,
                        notification_id: id,
                    });
                }
                let Some(id) = self
                    .insert_with(new, NotificationStatus::Dispatching, None)
                    .await?
                else {
                    return self.retry_failed_dispatch(now, new, tier).await;
                };
                self.push_row(now, new, id).await?;
                Ok(HandleOutcome::Dispatched {
                    tier,
                    notification_id: id,
                })
            }
        }
    }

    /// Flushes every Laser-queued row once the session has ended.
    pub async fn flush_laser_queue(
        &self,
        now: DateTime<Utc>,
        user_id: Uuid,
    ) -> Result<usize, NotificationError> {
        if self.laser.is_active(user_id).await? {
            return Ok(0);
        }
        let rows = self.store.load_laser_queued(user_id).await?;
        if rows.is_empty() {
            return Ok(0);
        }
        let timezone = self.store.timezone(user_id).await?;
        let local = quiet_hours::local_now(now, &timezone)?;
        let quiet = quiet_hours::is_quiet(local.time());
        let mut delivered = 0;
        for row in rows {
            let state = self
                .nudge
                .get(user_id, &row.event_name)
                .await?
                .unwrap_or_default();
            if state.cooldown_until.is_some_and(|until| until > now) {
                self.store
                    .update_status(
                        user_id,
                        row.id,
                        NotificationStatus::SuppressedCooldown,
                        None,
                        None,
                    )
                    .await?;
                continue;
            }
            if quiet {
                let deliver_at = quiet_hours::next_quiet_end(now, &timezone)?;
                self.store
                    .update_status(
                        user_id,
                        row.id,
                        NotificationStatus::DeferredQuiet,
                        Some(deliver_at),
                        None,
                    )
                    .await?;
                continue;
            }
            if guardrails::is_capped_nudge(row.tier, row.category) {
                let capped = self.store.capped_nudges_sent_today(user_id, now).await?;
                if guardrails::cap_demotes_to_digest(capped) {
                    let deliver_at = quiet_hours::next_evening_digest(now, &timezone)?;
                    self.store
                        .update_status(
                            user_id,
                            row.id,
                            NotificationStatus::DemotedDigest,
                            Some(deliver_at),
                            None,
                        )
                        .await?;
                    continue;
                }
            }
            if !self.store.claim_queued(user_id, row.id).await? {
                continue;
            }
            if let Err(error) = self.push_record(now, &row).await {
                // Release the claim so the retry / next tick re-attempts it.
                self.store
                    .update_status(user_id, row.id, NotificationStatus::Queued, None, None)
                    .await?;
                return Err(error);
            }
            delivered += 1;
        }
        Ok(delivered)
    }

    /// Delivers every due digest item for one user as one batch push.
    pub async fn deliver_due_digest(
        &self,
        now: DateTime<Utc>,
        user_id: Uuid,
    ) -> Result<usize, NotificationError> {
        let rows = self.store.load_due_digest(user_id, now).await?;
        let mut claimed = Vec::new();
        for row in rows {
            if self.store.claim_due(user_id, row.id, now).await? {
                claimed.push(row);
            }
        }
        if claimed.is_empty() {
            return Ok(0);
        }
        let tokens = self.tokens.tokens(user_id).await?;
        let titles: Vec<String> = claimed.iter().map(|row| row.title.clone()).collect();
        let body = titles.join(" • ");
        for token in &tokens {
            let request = PushRequest {
                user_id,
                notification_id: claimed[0].id,
                tier: Tier::Digest,
                title: "Evening digest".to_owned(),
                body: body.clone(),
                payload: json!({ "items": titles }),
                token: token.token.clone(),
            };
            if let Err(error) = self.push.dispatch(&request).await {
                // Release the claim so the next tick retries the batch.
                for row in &claimed {
                    self.store
                        .update_status(
                            user_id,
                            row.id,
                            NotificationStatus::DigestBatched,
                            row.deliver_at,
                            None,
                        )
                        .await?;
                }
                return Err(error);
            }
        }
        for row in &claimed {
            self.store
                .update_status(
                    user_id,
                    row.id,
                    NotificationStatus::Delivered,
                    None,
                    Some(now),
                )
                .await?;
        }
        Ok(claimed.len())
    }

    /// Periodic self-healing tick: due digests and stale Laser queues.
    pub async fn maintenance_tick(
        &self,
        now: DateTime<Utc>,
    ) -> Result<MaintenanceOutcome, NotificationError> {
        let mut outcome = MaintenanceOutcome::default();
        for user_id in self.store.users_with_due_digest(now).await? {
            outcome.digests += self.deliver_due_digest(now, user_id).await?;
        }
        for user_id in self.store.users_with_laser_queue().await? {
            if !self.laser.is_active(user_id).await? {
                outcome.laser_flushes += self.flush_laser_queue(now, user_id).await?;
            }
        }
        Ok(outcome)
    }

    async fn context_for(
        &self,
        now: DateTime<Utc>,
        event: &NotificationEvent,
        tier: Tier,
    ) -> Result<RoutingContext, NotificationError> {
        if tier != Tier::Nudge {
            return Ok(RoutingContext::default());
        }
        let timezone = self.store.timezone(event.user_id).await?;
        let local = quiet_hours::local_now(now, &timezone)?;
        let laser_active = self.laser.is_active(event.user_id).await?;
        let state = self
            .nudge
            .get(event.user_id, event.name().as_str())
            .await?
            .unwrap_or_default();
        let in_cooldown = state.cooldown_until.is_some_and(|until| until > now);
        let capped = self
            .store
            .capped_nudges_sent_today(event.user_id, now)
            .await?;
        Ok(RoutingContext {
            laser_active,
            quiet_hours_active: quiet_hours::is_quiet(local.time()),
            capped_nudges_sent_today: capped,
            in_cooldown,
        })
    }

    /// Re-attempts a previously failed (or stale in-flight) push.
    async fn retry_failed_dispatch(
        &self,
        now: DateTime<Utc>,
        new: &NewNotification,
        tier: Tier,
    ) -> Result<HandleOutcome, NotificationError> {
        let Some(row) = self
            .store
            .find_by_idempotency(new.user_id, &new.idempotency_key)
            .await?
        else {
            return Ok(HandleOutcome::Duplicate);
        };
        let stale_dispatching = row.status == NotificationStatus::Dispatching
            && now.signed_duration_since(row.updated_at) > chrono::Duration::minutes(5);
        if row.status != NotificationStatus::Failed && !stale_dispatching {
            return Ok(HandleOutcome::Duplicate);
        }
        self.push_record(now, &row).await?;
        Ok(HandleOutcome::Dispatched {
            tier,
            notification_id: row.id,
        })
    }

    async fn insert_with(
        &self,
        new: &NewNotification,
        status: NotificationStatus,
        deliver_at: Option<DateTime<Utc>>,
    ) -> Result<Option<Uuid>, NotificationError> {
        let mut row = new.clone();
        row.status = status;
        row.deliver_at = deliver_at;
        self.store.insert(&row).await
    }

    async fn push_row(
        &self,
        now: DateTime<Utc>,
        new: &NewNotification,
        id: Uuid,
    ) -> Result<(), NotificationError> {
        let record = NotificationRecord {
            id,
            user_id: new.user_id,
            event_name: new.event_name.clone(),
            tier: new.tier,
            category: new.category,
            title: new.title.clone(),
            body: new.body.clone(),
            payload: new.payload.clone(),
            status: NotificationStatus::Queued,
            deliver_at: None,
            updated_at: now,
        };
        self.push_record(now, &record).await
    }

    async fn push_record(
        &self,
        now: DateTime<Utc>,
        record: &NotificationRecord,
    ) -> Result<(), NotificationError> {
        let tokens = self.tokens.tokens(record.user_id).await?;
        for token in &tokens {
            let request = PushRequest {
                user_id: record.user_id,
                notification_id: record.id,
                tier: record.tier,
                title: record.title.clone(),
                body: record.body.clone(),
                payload: record.payload.clone(),
                token: token.token.clone(),
            };
            if let Err(error) = self.push.dispatch(&request).await {
                self.store
                    .update_status(
                        record.user_id,
                        record.id,
                        NotificationStatus::Failed,
                        None,
                        None,
                    )
                    .await?;
                return Err(error);
            }
        }
        self.store
            .update_status(
                record.user_id,
                record.id,
                NotificationStatus::Delivered,
                None,
                Some(now),
            )
            .await?;
        Ok(())
    }

    async fn next_quiet_end(
        &self,
        now: DateTime<Utc>,
        user_id: Uuid,
    ) -> Result<DateTime<Utc>, NotificationError> {
        let timezone = self.store.timezone(user_id).await?;
        Ok(quiet_hours::next_quiet_end(now, &timezone)?)
    }

    async fn next_evening_digest(
        &self,
        now: DateTime<Utc>,
        user_id: Uuid,
    ) -> Result<DateTime<Utc>, NotificationError> {
        let timezone = self.store.timezone(user_id).await?;
        Ok(quiet_hours::next_evening_digest(now, &timezone)?)
    }
}
