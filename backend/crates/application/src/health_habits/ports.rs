//! Repository ports and the domain-event publisher for Module 3
//! (Doc 06 §2.2 hexagonal boundaries).

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::health_habits::{
    AnomalySeverity, AnomalyTrigger, HabitLogStatus, HabitStage, HealthCondition, MetricType,
    ReadinessWindow, RoutingDecision,
};
use rust_decimal::Decimal;
use uuid::Uuid;

use super::error::HealthError;

/// One normalised sample ready for a batch insert.
#[derive(Debug, Clone, PartialEq)]
pub struct NewBiometricSample {
    /// Producer-generated dedup key.
    pub client_event_id: String,
    /// When the measurement happened.
    pub recorded_at: DateTime<Utc>,
    /// Which signal this sample carries.
    pub metric_type: MetricType,
    /// Measured magnitude in `unit`.
    pub value: f64,
    /// Unit label (canonical when the producer omitted it).
    pub unit: String,
    /// Producing platform / device.
    pub source: Option<String>,
}

/// Result of one idempotent batch insert.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct InsertOutcome {
    /// Rows that did not exist before this call.
    pub persisted: u64,
    /// Samples suppressed by the `(user_id, client_event_id, recorded_at)`
    /// unique constraint.
    pub duplicates: u64,
}

/// Input for one `health_conditions` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewHealthCondition {
    /// Human label.
    pub condition_name: String,
    /// chronic | temporary | latent ….
    pub category: Option<String>,
    /// active | recovering ….
    pub severity: Option<String>,
    /// Structured clinical rule keys.
    pub safety_constraints: Vec<String>,
    /// Whether System 2 may evaluate it today.
    pub active: bool,
}

/// Partial update for one `health_conditions` row; `None` leaves a field
/// untouched (matching `PATCH` semantics).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct UpdateHealthCondition {
    /// New human label.
    pub condition_name: Option<String>,
    /// New category; blank clears it.
    pub category: Option<String>,
    /// New severity; blank clears it.
    pub severity: Option<String>,
    /// Replacement constraint keys.
    pub safety_constraints: Option<Vec<String>>,
    /// Activate / deactivate.
    pub active: Option<bool>,
}

/// Persists normalised biometric samples into the TimescaleDB hypertable.
#[async_trait]
pub trait BiometricSampleRepository: Send + Sync {
    /// Inserts one batch idempotently; conflicts never error.
    async fn insert_batch(
        &self,
        user_id: Uuid,
        samples: &[NewBiometricSample],
    ) -> Result<InsertOutcome, HealthError>;
}

/// Persists the medical-conditions graph.
#[async_trait]
pub trait HealthConditionRepository: Send + Sync {
    /// Creates one condition row.
    async fn create(
        &self,
        user_id: Uuid,
        new: &NewHealthCondition,
    ) -> Result<HealthCondition, HealthError>;

    /// Lists every condition for this user, newest first.
    async fn list(&self, user_id: Uuid) -> Result<Vec<HealthCondition>, HealthError>;

    /// Lists only the active conditions System 2 evaluates.
    async fn list_active(&self, user_id: Uuid) -> Result<Vec<HealthCondition>, HealthError>;

    /// Finds one condition by id (tenancy-safe `None`).
    async fn find(
        &self,
        user_id: Uuid,
        condition_id: Uuid,
    ) -> Result<Option<HealthCondition>, HealthError>;

    /// Applies a partial update and returns the stored row.
    async fn update(
        &self,
        user_id: Uuid,
        condition_id: Uuid,
        changes: &UpdateHealthCondition,
    ) -> Result<HealthCondition, HealthError>;

    /// Deletes one condition; `false` when it did not exist.
    async fn delete(&self, user_id: Uuid, condition_id: Uuid) -> Result<bool, HealthError>;
}

/// One `prescription_critical` regimen missed on the evaluated date.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RegimenMiss {
    /// Id of the missed regimen.
    pub regimen_id: Uuid,
    /// Human label of the regimen.
    pub name: String,
}

/// Input row persisted into `daily_readiness`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewDailyReadiness {
    /// Calendar date the score applies to.
    pub date: NaiveDate,
    /// Final 0–100 score.
    pub score: i16,
    /// True while fewer than seven days of biometric history exist.
    pub is_calibrating: bool,
    /// Morning Subjective Energy Slider value (1–5).
    pub subjective_score: i16,
    /// Serialised breakdown JSONB document.
    pub breakdown: String,
}

/// A `daily_readiness` row read back from storage.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct StoredDailyReadiness {
    /// Calendar date the score applies to.
    pub date: NaiveDate,
    /// Stored score (`None` only for hand-seeded rows).
    pub score: Option<i16>,
    /// Stored calibration flag.
    pub is_calibrating: bool,
    /// Stored slider value.
    pub subjective_score: Option<i16>,
    /// Stored breakdown JSONB, as text.
    pub breakdown: Option<String>,
}

/// Loads the rolling biometric window the readiness engine scores.
#[async_trait]
pub trait ReadinessWindowPort: Send + Sync {
    /// Returns nights, HRV and RHR for the seven days ending at `as_of`.
    async fn load_window(
        &self,
        user_id: Uuid,
        as_of: NaiveDate,
    ) -> Result<ReadinessWindow, HealthError>;
}

/// Reads `prescription_critical` regimen misses for the readiness engine.
#[async_trait]
pub trait RegimenCompliancePort: Send + Sync {
    /// Returns active critical regimens logged as `missed` on `date`.
    async fn missed_critical_regimens(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Vec<RegimenMiss>, HealthError>;
}

/// Persists and reads `daily_readiness` rows, always tenanted by `user_id`.
#[async_trait]
pub trait DailyReadinessRepository: Send + Sync {
    /// Creates or updates the single row for `(user_id, date)`.
    async fn save(&self, user_id: Uuid, record: &NewDailyReadiness) -> Result<(), HealthError>;

    /// Finds the row for `(user_id, date)`, tenancy-safe `None`.
    async fn find(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<StoredDailyReadiness>, HealthError>;
}

/// Input for one `habits` row persisted by the Gradual Habit Engine.
///
/// The stage is decided atomically by the Capacity Cap router inside the
/// repository transaction (`create_routed`), never supplied by the caller.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewHabit {
    /// Owning life pillar (`habits.pillar_id`, NOT NULL FK, tenanted check).
    pub pillar_id: Uuid,
    /// Optional cross-module category tag (tenanted check when present).
    pub primary_category_id: Option<Uuid>,
    /// Habit name.
    pub title: String,
    /// BJ Fogg anchor event.
    pub anchor_event: String,
    /// Micro-action under 2 minutes (Seed phase).
    pub seed_action: String,
    /// Full operational volume (Rooted / Maintenance).
    pub target_action: String,
}

/// A `habits` row read back from storage.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct StoredHabit {
    /// Primary key.
    pub id: Uuid,
    /// Owning life pillar.
    pub pillar_id: Uuid,
    /// Optional category tag.
    pub primary_category_id: Option<Uuid>,
    /// Habit name.
    pub title: String,
    /// Stored anchor event.
    pub anchor_event: Option<String>,
    /// Stored micro-action.
    pub seed_action: Option<String>,
    /// Stored target action.
    pub target_action: Option<String>,
    /// Stored stage projection (replayed on every read).
    pub stage: HabitStage,
    /// Stored momentum projection (0-100).
    pub momentum_score: Decimal,
    /// Creation day (UTC) anchoring the evaluation window.
    pub created_on: NaiveDate,
    /// Day-two missed-streak date already notified (durable dedupe marker).
    pub missed_streak_notified_on: Option<NaiveDate>,
}

/// Input for one `habit_logs` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewHabitLog {
    /// Habit the log belongs to.
    pub habit_id: Uuid,
    /// Calendar day being logged.
    pub date: NaiveDate,
    /// Executed / skipped / grace outcome.
    pub status: HabitLogStatus,
    /// Producer-generated idempotency key (`UNIQUE (user_id, client_event_id)`).
    pub client_event_id: String,
}

/// Result of one idempotent habit-log insert.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct HabitLogInsertOutcome {
    /// `false` when `(user_id, client_event_id)` already existed.
    pub persisted: bool,
}

/// One user's habits plus logged histories loaded inside a locked Capacity
/// Cap transaction so the pure router sees the atomic truth.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct UserHabitState {
    /// Every habit of this user.
    pub habits: Vec<StoredHabit>,
    /// Logged outcomes across those habits (latest per habit and date).
    pub histories: Vec<(Uuid, NaiveDate, HabitLogStatus)>,
}

impl UserHabitState {
    /// Logged outcomes for one habit, oldest first.
    #[must_use]
    pub fn history(&self, habit_id: Uuid) -> Vec<(NaiveDate, HabitLogStatus)> {
        self.histories
            .iter()
            .filter(|(id, _, _)| *id == habit_id)
            .map(|(_, date, status)| (*date, *status))
            .collect()
    }
}

/// Pure Capacity Cap decision evaluated inside the locked transaction.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HabitRoutingPlan {
    /// Where the habit lands (`seed` or `incubator`).
    pub decision: RoutingDecision,
    /// Momentum projection to persist with the write (evaluated target).
    pub momentum_score: Decimal,
}

/// Synchronous pure routing decider the repository runs under its per-user
/// advisory lock; it never performs IO.
pub type RoutingDecider = dyn Fn(&UserHabitState) -> HabitRoutingPlan + Send + Sync;

/// One scheduler page entry: a habit plus its bounded logged history.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ScheduledHabit {
    /// Tenant owning the habit.
    pub user_id: Uuid,
    /// Stored habit row.
    pub habit: StoredHabit,
    /// Logged outcomes (oldest first) since the replay floor.
    pub history: Vec<(NaiveDate, HabitLogStatus)>,
}

/// Outcome of one atomic incubation activation attempt.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HabitActivationOutcome {
    /// Stored habit row after the attempt.
    pub habit: StoredHabit,
    /// `true` when the habit was promoted from `incubator` to `seed`.
    pub activated: bool,
    /// Routing decision when the habit was incubating (`None` for no-op).
    pub decision: Option<RoutingDecision>,
}

/// Persists and reads `habits` rows, always tenanted by `user_id`.
#[async_trait]
pub trait HabitRepository: Send + Sync {
    /// Tenanted check that `pillar_id` belongs to this user
    /// (Doc 06 §2.4 Multi-Tenant Law).
    async fn pillar_owned(&self, user_id: Uuid, pillar_id: Uuid) -> Result<bool, HealthError>;

    /// Tenanted check that `category_id` belongs to this user
    /// (Doc 06 §2.4 Multi-Tenant Law).
    async fn category_owned(&self, user_id: Uuid, category_id: Uuid) -> Result<bool, HealthError>;

    /// Atomically runs the Capacity Cap router and inserts one habit under a
    /// per-user advisory lock, so concurrent creates can never exceed the cap.
    /// `replay_floor` bounds the transaction's history read to the horizon.
    async fn create_routed(
        &self,
        user_id: Uuid,
        new: &NewHabit,
        replay_floor: NaiveDate,
        decide: &RoutingDecider,
    ) -> Result<(StoredHabit, HabitRoutingPlan), HealthError>;

    /// Atomically attempts to promote an incubated habit to `seed` under a
    /// per-user advisory lock; a full cap leaves it in the incubator.
    /// `replay_floor` bounds the transaction's history read to the horizon.
    async fn activate_routed(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        replay_floor: NaiveDate,
        decide: &RoutingDecider,
    ) -> Result<HabitActivationOutcome, HealthError>;

    /// System-maintenance enumeration for the daily silent-miss scan: one
    /// keyset page of `(user_id, habit_id)` pairs for non-incubator habits,
    /// ordered by `(user_id, id)` after `after`. Only ids cross tenants; every
    /// subsequent load/write stays tenanted per user.
    async fn list_scheduled_page(
        &self,
        after: Option<(Uuid, Uuid)>,
        limit: usize,
    ) -> Result<Vec<(Uuid, Uuid)>, HealthError>;

    /// Loads one scheduler page in two batched queries: every habit row plus
    /// its logged history since `replay_floor`, grouped per habit.
    async fn load_scheduled_page(
        &self,
        pairs: &[(Uuid, Uuid)],
        replay_floor: NaiveDate,
    ) -> Result<Vec<ScheduledHabit>, HealthError>;

    /// Atomically records `streak_date` as the notified day-two marker; returns
    /// `true` only for the caller that newly set it (durable across restarts
    /// and instances).
    async fn claim_missed_streak(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        streak_date: NaiveDate,
    ) -> Result<bool, HealthError>;

    /// Finds one habit by id (tenancy-safe `None`).
    async fn find(&self, user_id: Uuid, habit_id: Uuid)
        -> Result<Option<StoredHabit>, HealthError>;

    /// Lists every habit for this user, oldest first.
    async fn list(&self, user_id: Uuid) -> Result<Vec<StoredHabit>, HealthError>;

    /// Persists the replayed stage + momentum projection.
    async fn update_projection(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        stage: HabitStage,
        momentum_score: Decimal,
    ) -> Result<(), HealthError>;
}

/// Persists and reads `habit_logs`, always tenanted by `user_id`.
#[async_trait]
pub trait HabitLogRepository: Send + Sync {
    /// Inserts one log idempotently; `(user_id, client_event_id)` conflicts
    /// never error and report `persisted = false`.
    async fn insert(
        &self,
        user_id: Uuid,
        log: &NewHabitLog,
    ) -> Result<HabitLogInsertOutcome, HealthError>;

    /// Returns one outcome per logged day across the requested habits
    /// (latest write wins per date), ordered by habit id then date, bounded
    /// to `from` (the replay horizon floor).
    async fn histories(
        &self,
        user_id: Uuid,
        habit_ids: &[Uuid],
        from: NaiveDate,
    ) -> Result<Vec<(Uuid, NaiveDate, HabitLogStatus)>, HealthError>;
}

/// Domain events emitted by Module 3 (TASK-301 ingestion, TASK-302 readiness,
/// TASK-303A gradual habit engine).
#[derive(Debug, Clone, PartialEq)]
pub enum HealthEvent {
    /// `biometric.synced` — emitted once per batch that persisted rows.
    BiometricSynced {
        /// Rows inserted by this batch.
        persisted: u64,
        /// Samples suppressed as duplicates.
        duplicates: u64,
    },
    /// `readiness.computed` — emitted after every readiness evaluation.
    ReadinessComputed {
        /// Evaluated calendar date.
        date: NaiveDate,
        /// Final 0–100 score.
        score: u8,
        /// Whether the score came from the calibration equation.
        is_calibrating: bool,
        /// Morning Highlight downscale recommendation (Doc 04 §7 row 1).
        highlight_scale_to_minutes: Option<u16>,
    },
    /// `biometric.anomaly` — Tier 3 Urgent Interrupt contract (Doc 04 §2.2 #3).
    BiometricAnomaly {
        /// Evaluated calendar date.
        date: NaiveDate,
        /// Triggers that fired.
        triggers: Vec<AnomalyTrigger>,
        /// Severity tier carried on the wire.
        severity: AnomalySeverity,
    },
    /// `habit.missed_consecutive` — friction-audit prompt after two
    /// consecutive missed days (Doc 03 §3.3; Doc 07 §3.3).
    HabitMissedConsecutive {
        /// Habit that missed two consecutive days.
        habit_id: Uuid,
        /// Habit title for the friction-audit prompt.
        habit_title: String,
        /// Length of the missed run when it reached day two.
        consecutive_days: u32,
        /// Calendar day of the second consecutive miss.
        date: NaiveDate,
    },
}

/// Publishes health domain events (Doc 03 module ownership).
#[async_trait]
pub trait HealthEventPublisher: Send + Sync {
    /// Publishes one event for `user_id`. Publishing must not fail the
    /// ingest; transports log or retry internally.
    async fn publish(&self, user_id: Uuid, event: HealthEvent);
}
