//! Ports (traits) the notification orchestrator depends on (Doc 06 §2.2).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_domain::notifications::{CooldownUpdate, NotificationCategory, Tier};
use serde_json::Value;
use uuid::Uuid;

use super::error::NotificationError;

/// Stored lifecycle state of one notification row.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum NotificationStatus {
    /// Tier 0: database only, never pushed.
    SilentLog,
    /// Held until the Laser session ends.
    Queued,
    /// A push is in flight; never treated as a Laser-queued row.
    Dispatching,
    /// Pushed (or persisted for a user with no registered device).
    Delivered,
    /// Demoted into the next Evening Digest.
    DemotedDigest,
    /// A native Tier 1 event batched into the next Evening Digest.
    DigestBatched,
    /// Suppressed silently because the nudge type is cooling down.
    SuppressedCooldown,
    /// Muted until Sleep Hours end.
    DeferredQuiet,
    /// Dispatch failed after retries.
    Failed,
}

impl NotificationStatus {
    /// Stable wire string used by the `notifications.status` column.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::SilentLog => "silent_log",
            Self::Queued => "queued",
            Self::Dispatching => "dispatching",
            Self::Delivered => "delivered",
            Self::DemotedDigest => "demoted_digest",
            Self::DigestBatched => "digest_batched",
            Self::SuppressedCooldown => "suppressed_cooldown",
            Self::DeferredQuiet => "deferred_quiet",
            Self::Failed => "failed",
        }
    }

    /// Parses a stored status.
    #[must_use]
    pub fn from_wire(value: &str) -> Option<Self> {
        Some(match value {
            "silent_log" => Self::SilentLog,
            "queued" => Self::Queued,
            "dispatching" => Self::Dispatching,
            "delivered" => Self::Delivered,
            "demoted_digest" => Self::DemotedDigest,
            "digest_batched" => Self::DigestBatched,
            "suppressed_cooldown" => Self::SuppressedCooldown,
            "deferred_quiet" => Self::DeferredQuiet,
            "failed" => Self::Failed,
            _ => return None,
        })
    }
}

/// A notification row to persist.
#[derive(Debug, Clone)]
pub struct NewNotification {
    /// Tenant.
    pub user_id: Uuid,
    /// Producer-assigned idempotency key.
    pub idempotency_key: String,
    /// Event name (Doc 07 §3.3).
    pub event_name: String,
    /// Interruption tier.
    pub tier: Tier,
    /// Anti-nagging category.
    pub category: NotificationCategory,
    /// Rendered title.
    pub title: String,
    /// Rendered body.
    pub body: String,
    /// Event payload snapshot.
    pub payload: Value,
    /// Lifecycle status.
    pub status: NotificationStatus,
    /// When a held notification becomes due.
    pub deliver_at: Option<DateTime<Utc>>,
}

/// A persisted notification row.
#[derive(Debug, Clone)]
pub struct NotificationRecord {
    /// Row id.
    pub id: Uuid,
    /// Tenant.
    pub user_id: Uuid,
    /// Event name.
    pub event_name: String,
    /// Interruption tier.
    pub tier: Tier,
    /// Anti-nagging category.
    pub category: NotificationCategory,
    /// Rendered title.
    pub title: String,
    /// Rendered body.
    pub body: String,
    /// Event payload snapshot.
    pub payload: Value,
    /// Lifecycle status.
    pub status: NotificationStatus,
    /// When a held notification becomes due.
    pub deliver_at: Option<DateTime<Utc>>,
    /// Last lifecycle write.
    pub updated_at: DateTime<Utc>,
}

/// Per-nudge-type anti-nagging state.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct NudgeState {
    /// Consecutive dismissals.
    pub consecutive_dismissals: i16,
    /// Cooldown ladder stage (0 → 4h, 1 → 24h, 2 → 72h).
    pub cooldown_stage: i16,
    /// End of the active cooldown, when one is running.
    pub cooldown_until: Option<DateTime<Utc>>,
}

/// One registered APNs token.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DeviceToken {
    /// Device row id.
    pub device_id: Uuid,
    /// APNs device token.
    pub token: String,
}

/// One push to dispatch.
#[derive(Debug, Clone)]
pub struct PushRequest {
    /// Tenant.
    pub user_id: Uuid,
    /// Notification row (or digest batch) id.
    pub notification_id: Uuid,
    /// Interruption tier.
    pub tier: Tier,
    /// Push title.
    pub title: String,
    /// Push body.
    pub body: String,
    /// Structured payload.
    pub payload: Value,
    /// Target APNs token.
    pub token: String,
}

/// Tenanted notification persistence port.
#[async_trait]
pub trait NotificationStore: Send + Sync {
    /// Inserts one row; `None` means the idempotency key already existed.
    async fn insert(&self, new: &NewNotification) -> Result<Option<Uuid>, NotificationError>;

    /// The row written with `idempotency_key`, for retry recovery.
    async fn find_by_idempotency(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
    ) -> Result<Option<NotificationRecord>, NotificationError>;

    /// The user's stored timezone (`users.timezone`).
    async fn timezone(&self, user_id: Uuid) -> Result<String, NotificationError>;

    /// Capped Tier 2 nudges delivered on the user's current local day.
    async fn capped_nudges_sent_today(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<u32, NotificationError>;

    /// Digest items whose `deliver_at` has passed.
    async fn load_due_digest(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<Vec<NotificationRecord>, NotificationError>;

    /// Tier 2 rows still held by an active Laser session.
    async fn load_laser_queued(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<NotificationRecord>, NotificationError>;

    /// Atomically moves one Laser-queued row to `dispatching`; `false` when
    /// another worker already claimed it.
    async fn claim_queued(&self, user_id: Uuid, id: Uuid) -> Result<bool, NotificationError>;

    /// Atomically moves one due digest row to `dispatching`; `false` when
    /// another worker already claimed it.
    async fn claim_due(
        &self,
        user_id: Uuid,
        id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<bool, NotificationError>;

    /// Updates one row's lifecycle state (tenanted).
    async fn update_status(
        &self,
        user_id: Uuid,
        id: Uuid,
        status: NotificationStatus,
        deliver_at: Option<DateTime<Utc>>,
        delivered_at: Option<DateTime<Utc>>,
    ) -> Result<(), NotificationError>;

    /// Users with at least one due digest item.
    async fn users_with_due_digest(
        &self,
        now: DateTime<Utc>,
    ) -> Result<Vec<Uuid>, NotificationError>;

    /// Users with at least one Laser-queued row.
    async fn users_with_laser_queue(&self) -> Result<Vec<Uuid>, NotificationError>;
}

/// Anti-nagging state port.
#[async_trait]
pub trait NudgeStateStore: Send + Sync {
    /// Current state for one nudge type.
    async fn get(
        &self,
        user_id: Uuid,
        nudge_type: &str,
    ) -> Result<Option<NudgeState>, NotificationError>;

    /// Records one dismissal and returns the advanced cooldown.
    async fn record_dismissal(
        &self,
        user_id: Uuid,
        nudge_type: &str,
        now: DateTime<Utc>,
    ) -> Result<CooldownUpdate, NotificationError>;
}

/// Whether a Laser session is active for the user.
#[async_trait]
pub trait LaserStateProvider: Send + Sync {
    /// `true` while a session is running (`laser_sessions.ended_at IS NULL`).
    async fn is_active(&self, user_id: Uuid) -> Result<bool, NotificationError>;
}

/// Registered APNs tokens for a user.
#[async_trait]
pub trait DeviceTokenReader: Send + Sync {
    /// Every device token that can receive pushes.
    async fn tokens(&self, user_id: Uuid) -> Result<Vec<DeviceToken>, NotificationError>;
}

/// Direct APNs dispatch (Doc 06 §2.3 rule 6: timeouts and breakers).
#[async_trait]
pub trait PushDispatcher: Send + Sync {
    /// Delivers one push to one device.
    async fn dispatch(&self, request: &PushRequest) -> Result<(), NotificationError>;
}
