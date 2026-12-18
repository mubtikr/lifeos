//! Repository ports and the domain-event publisher for Module 3
//! (Doc 06 §2.2 hexagonal boundaries).

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::health_habits::{
    AnomalySeverity, AnomalyTrigger, FoodRule, HabitLogStatus, HabitStage, HealthCondition,
    LabResult, MetricType, ReadinessWindow, Regimen, RegimenLog, RegimenLogStatus, RegimenType,
    RoutingDecision, TimingAnchor,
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

/// One generated wearable ingest token metadata (never the secret itself).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct IngestTokenRecord {
    /// Token primary key.
    pub id: Uuid,
    /// Non-secret prefix shown in the UI.
    pub token_prefix: String,
    /// Optional device / service label.
    pub label: Option<String>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last used instant.
    pub last_used_at: Option<DateTime<Utc>>,
}

/// One local-day point of an aggregated biometric series.
#[derive(Debug, Clone, PartialEq)]
pub struct BiometricSeriesPoint {
    /// Local calendar day in the user's timezone.
    pub date: NaiveDate,
    /// Aggregated value for the day.
    pub value: f64,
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

    /// Returns the user's IANA timezone (falls back to `UTC`).
    async fn user_timezone(&self, _user_id: Uuid) -> Result<String, HealthError> {
        Ok("UTC".to_owned())
    }

    /// Reads the stored health reminders JSON document.
    async fn get_reminders(&self, _user_id: Uuid) -> Result<Option<String>, HealthError> {
        Err(HealthError::Store(
            "reminders repository is not configured".to_owned(),
        ))
    }

    /// Persists the health reminders JSON document.
    async fn put_reminders(&self, _user_id: Uuid, _config: &str) -> Result<(), HealthError> {
        Err(HealthError::Store(
            "reminders repository is not configured".to_owned(),
        ))
    }

    /// Creates one wearable ingest token (hash only).
    async fn create_ingest_token(
        &self,
        _user_id: Uuid,
        _token_hash: &str,
        _token_prefix: &str,
        _label: Option<&str>,
    ) -> Result<IngestTokenRecord, HealthError> {
        Err(HealthError::Store(
            "ingest token repository is not configured".to_owned(),
        ))
    }

    /// Revokes all active ingest tokens for this user.
    async fn revoke_ingest_tokens(&self, _user_id: Uuid) -> Result<u64, HealthError> {
        Err(HealthError::Store(
            "ingest token repository is not configured".to_owned(),
        ))
    }

    /// Returns the newest active ingest token metadata, if any.
    async fn active_ingest_token(
        &self,
        _user_id: Uuid,
    ) -> Result<Option<IngestTokenRecord>, HealthError> {
        Err(HealthError::Store(
            "ingest token repository is not configured".to_owned(),
        ))
    }

    /// Latest sample instant and row count for the wearables status view.
    async fn biometric_stats(
        &self,
        _user_id: Uuid,
    ) -> Result<(Option<DateTime<Utc>>, i64), HealthError> {
        Ok((None, 0))
    }

    /// Local-day aggregated series for `sleep`, `hrv` or `rhr`.
    async fn biometric_series(
        &self,
        _user_id: Uuid,
        _metric: &str,
        _from: NaiveDate,
        _to: NaiveDate,
        _timezone: &str,
    ) -> Result<Vec<BiometricSeriesPoint>, HealthError> {
        Err(HealthError::Store(
            "biometric series repository is not configured".to_owned(),
        ))
    }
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
#[derive(Debug, Clone, PartialEq)]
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
    /// Optional manual sleep hours reported with the slider.
    pub sleep_hours: Option<f64>,
    /// Instant the readiness score was computed.
    pub computed_at: DateTime<Utc>,
}

/// A `daily_readiness` row read back from storage.
#[derive(Debug, Clone, PartialEq)]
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
    /// Optional manual sleep hours captured with the slider.
    pub sleep_hours: Option<f64>,
    /// Instant the score was last computed.
    pub computed_at: DateTime<Utc>,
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

    /// Returns the user's IANA timezone (falls back to `UTC`).
    async fn user_timezone(&self, _user_id: Uuid) -> Result<String, HealthError> {
        Ok("UTC".to_owned())
    }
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
    /// Archive instant; `None` while the habit is active.
    pub archived_at: Option<DateTime<Utc>>,
}

/// Partial habit update (`PATCH` semantics).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct UpdateHabit {
    /// New title.
    pub title: Option<String>,
    /// New anchor event.
    pub anchor_event: Option<String>,
    /// New micro-action.
    pub seed_action: Option<String>,
    /// New target action.
    pub target_action: Option<String>,
    /// New optional category (`Some(None)` clears).
    pub primary_category_id: Option<Option<Uuid>>,
    /// Archive / unarchive flag.
    pub archived: Option<bool>,
}

/// One day's latest log state for a habit.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HabitDayLog {
    /// Habit the log belongs to.
    pub habit_id: Uuid,
    /// Logged status for the day.
    pub status: HabitLogStatus,
    /// Last write instant.
    pub logged_at: DateTime<Utc>,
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

    /// Returns the user's IANA timezone (falls back to `UTC`).
    async fn user_timezone(&self, _user_id: Uuid) -> Result<String, HealthError> {
        Ok("UTC".to_owned())
    }

    /// Lists every habit including archived rows.
    async fn list_with_archived(&self, user_id: Uuid) -> Result<Vec<StoredHabit>, HealthError> {
        self.list(user_id).await
    }

    /// Applies a partial update; `None` when the habit is not owned.
    async fn update_habit(
        &self,
        _user_id: Uuid,
        _habit_id: Uuid,
        _changes: &UpdateHabit,
    ) -> Result<Option<StoredHabit>, HealthError> {
        Err(HealthError::Store(
            "habit update repository is not configured".to_owned(),
        ))
    }

    /// Archives or restores one habit; `None` when not owned.
    async fn set_archived(
        &self,
        _user_id: Uuid,
        _habit_id: Uuid,
        _archived: bool,
    ) -> Result<Option<StoredHabit>, HealthError> {
        Err(HealthError::Store(
            "habit archive repository is not configured".to_owned(),
        ))
    }

    /// Deletes one habit (and its logs via cascade); `false` when not owned.
    async fn delete_habit(&self, _user_id: Uuid, _habit_id: Uuid) -> Result<bool, HealthError> {
        Err(HealthError::Store(
            "habit delete repository is not configured".to_owned(),
        ))
    }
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

    /// Deletes the log for `(habit, date)`; `false` when none existed.
    async fn delete_for_date(
        &self,
        _user_id: Uuid,
        _habit_id: Uuid,
        _date: NaiveDate,
    ) -> Result<bool, HealthError> {
        Err(HealthError::Store(
            "habit log delete repository is not configured".to_owned(),
        ))
    }

    /// Latest stored log per habit for one local calendar day.
    async fn day_logs(
        &self,
        _user_id: Uuid,
        _habit_ids: &[Uuid],
        _date: NaiveDate,
    ) -> Result<Vec<HabitDayLog>, HealthError> {
        Ok(Vec::new())
    }
}

/// Input for one `health_regimens` row (TASK-304A, Doc 03 §3.4).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewRegimen {
    /// Human label.
    pub name: String,
    /// Urgency tier.
    pub regimen_type: RegimenType,
    /// Normalized active-ingredient tags.
    pub active_ingredients: Vec<String>,
    /// Dose amount (`NUMERIC(10,3)`).
    pub dosage_amount: Option<Decimal>,
    /// Dose unit.
    pub dosage_unit: Option<String>,
    /// When the dose is anchored.
    pub timing_anchor: Option<TimingAnchor>,
    /// Food rule.
    pub food_rule: Option<FoodRule>,
    /// Fasted buffer minutes (30–60, default 45).
    pub fasted_buffer_min: Option<i16>,
    /// Brand-consistency flag.
    pub brand_consistency_required: bool,
    /// Remaining pills.
    pub pills_remaining: Option<i16>,
    /// Pack size.
    pub pack_size: Option<i16>,
    /// Refill threshold in days (default 7).
    pub refill_threshold_days: Option<i16>,
    /// Estimated pack cost in EGP (`NUMERIC(18,4)`).
    pub estimated_pack_cost_egp: Option<Decimal>,
    /// Optional category tag.
    pub primary_category_id: Option<Uuid>,
    /// Active flag.
    pub active: bool,
}

/// Partial update for one `health_regimens` row (PATCH semantics: `None`
/// leaves a field untouched; `Some(None)` clears a nullable column).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct UpdateRegimen {
    /// New human label.
    pub name: Option<String>,
    /// New urgency tier.
    pub regimen_type: Option<RegimenType>,
    /// Replacement ingredient tags.
    pub active_ingredients: Option<Vec<String>>,
    /// New dose amount.
    pub dosage_amount: Option<Option<Decimal>>,
    /// New dose unit.
    pub dosage_unit: Option<Option<String>>,
    /// New timing anchor.
    pub timing_anchor: Option<Option<TimingAnchor>>,
    /// New food rule.
    pub food_rule: Option<Option<FoodRule>>,
    /// New fasted buffer.
    pub fasted_buffer_min: Option<Option<i16>>,
    /// New brand-consistency flag.
    pub brand_consistency_required: Option<bool>,
    /// New remaining pills.
    pub pills_remaining: Option<Option<i16>>,
    /// New pack size.
    pub pack_size: Option<Option<i16>>,
    /// New refill threshold.
    pub refill_threshold_days: Option<Option<i16>>,
    /// New estimated pack cost.
    pub estimated_pack_cost_egp: Option<Option<Decimal>>,
    /// New category tag.
    pub primary_category_id: Option<Option<Uuid>>,
    /// Activate / deactivate.
    pub active: Option<bool>,
}

/// Input for one `regimen_logs` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewRegimenLog {
    /// Owning regimen.
    pub regimen_id: Uuid,
    /// Scheduled dose instant.
    pub scheduled_for: DateTime<Utc>,
    /// Actual intake instant.
    pub taken_at: Option<DateTime<Utc>>,
    /// Logged outcome.
    pub status: RegimenLogStatus,
    /// True when a conflict shifted this slot.
    pub shifted_by_conflict: bool,
    /// Free-form notes.
    pub notes: Option<String>,
    /// Producer-generated idempotency key.
    pub client_event_id: String,
}

/// Outcome of one idempotent regimen-log insert.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RegimenLogInsertOutcome {
    /// `false` when `(user_id, client_event_id)` already existed.
    pub persisted: bool,
    /// The inserted row or the previously stored row on replay.
    pub log: RegimenLog,
}

/// Outcome of one atomic stock decrement.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct StockDecrement {
    /// Remaining pills after decrement.
    pub pills_remaining: Option<i16>,
    /// Effective refill threshold in days.
    pub refill_threshold_days: i16,
    /// True when remaining stock is at or below the threshold.
    pub refill_due: bool,
}

/// Outcome of the atomic dose-log write: log row, optional stock decrement
/// (with pre-decrement stock for threshold-crossing alerts) and ripple state.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RegimenLogWriteOutcome {
    /// `false` when `(user_id, client_event_id)` already existed.
    pub persisted: bool,
    /// The inserted row or the previously stored row on replay.
    pub log: RegimenLog,
    /// Stock decrement result when this call inserted a Taken/Late log.
    pub stock: Option<StockDecrement>,
    /// Stock before the decrement (to detect the threshold crossing).
    pub previous_pills_remaining: Option<i16>,
}

/// Persists and reads `health_regimens`, always tenanted by `user_id`.
#[async_trait]
pub trait RegimenRepository: Send + Sync {
    /// Tenanted check that `category_id` belongs to this user.
    async fn category_owned(&self, user_id: Uuid, category_id: Uuid) -> Result<bool, HealthError>;

    /// Returns the user's IANA timezone (falls back to `UTC`).
    async fn user_timezone(&self, user_id: Uuid) -> Result<String, HealthError>;

    /// Creates one regimen row.
    async fn create(&self, user_id: Uuid, new: &NewRegimen) -> Result<Regimen, HealthError>;

    /// Lists this user's regimens; `active_only` restricts to active rows.
    async fn list(&self, user_id: Uuid, active_only: bool) -> Result<Vec<Regimen>, HealthError>;

    /// Finds one regimen by id (tenancy-safe `None`).
    async fn find(&self, user_id: Uuid, regimen_id: Uuid) -> Result<Option<Regimen>, HealthError>;

    /// Applies a partial update and returns the stored row.
    async fn update(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        changes: &UpdateRegimen,
    ) -> Result<Regimen, HealthError>;

    /// Soft-deletes (deactivates) one regimen; `false` when it did not exist.
    async fn deactivate(&self, user_id: Uuid, regimen_id: Uuid) -> Result<bool, HealthError>;

    /// Atomically decrements `pills_remaining` under a per-user advisory lock;
    /// `None` when the regimen does not exist for this user.
    async fn decrement_stock(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
    ) -> Result<Option<StockDecrement>, HealthError>;

    /// Adds pills (1-tap restock); `None` when the regimen does not exist.
    async fn restock(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        pills_added: i16,
    ) -> Result<Option<Regimen>, HealthError>;

    /// Maintenance enumeration: one keyset page of active
    /// `prescription_critical` regimens `(user_id, regimen)` ordered by id.
    async fn list_active_critical_page(
        &self,
        after: Option<Uuid>,
        limit: i64,
    ) -> Result<Vec<(Uuid, Regimen)>, HealthError>;
}

/// Persists and reads `regimen_logs`, always tenanted by `user_id`.
#[async_trait]
pub trait RegimenLogRepository: Send + Sync {
    /// Inserts one log idempotently; `(user_id, client_event_id)` conflicts
    /// return the stored row with `persisted = false`.
    async fn insert(
        &self,
        user_id: Uuid,
        log: &NewRegimenLog,
    ) -> Result<RegimenLogInsertOutcome, HealthError>;

    /// Finds one log by its producer idempotency key.
    async fn find_by_client_event(
        &self,
        user_id: Uuid,
        client_event_id: &str,
    ) -> Result<Option<RegimenLog>, HealthError>;

    /// Lists logs scheduled inside `[from, to)` ordered by scheduled instant.
    async fn list_for_range(
        &self,
        user_id: Uuid,
        from: DateTime<Utc>,
        to: DateTime<Utc>,
    ) -> Result<Vec<RegimenLog>, HealthError>;

    /// Shifts one log's schedule and marks `shifted_by_conflict = true`.
    async fn update_schedule(
        &self,
        user_id: Uuid,
        log_id: Uuid,
        new_scheduled_for: DateTime<Utc>,
    ) -> Result<bool, HealthError>;

    /// True when any log exists for this regimen inside `[from, to)`.
    async fn has_log_in_range(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        from: DateTime<Utc>,
        to: DateTime<Utc>,
    ) -> Result<bool, HealthError>;

    /// Atomically inserts the log, optionally decrements the regimen stock
    /// under a per-user advisory lock and applies the late-dose ripple
    /// schedule updates; a replay changes nothing.
    async fn insert_with_stock(
        &self,
        user_id: Uuid,
        log: &NewRegimenLog,
        decrement_stock: bool,
        ripple_updates: &[(Uuid, DateTime<Utc>)],
    ) -> Result<RegimenLogWriteOutcome, HealthError>;

    /// Deletes one log row that belongs to `regimen_id` (tenanted); `false`
    /// when it did not exist.
    async fn delete(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        log_id: Uuid,
    ) -> Result<bool, HealthError>;
}

/// Input for one `health_lab_results` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewLabResult {
    /// Panel name.
    pub panel_name: Option<String>,
    /// Biomarker key.
    pub biomarker_key: String,
    /// Measured value (`NUMERIC(12,4)`).
    pub value: Option<Decimal>,
    /// Unit label.
    pub unit: Option<String>,
    /// Lower reference bound.
    pub ref_low: Option<Decimal>,
    /// Upper reference bound.
    pub ref_high: Option<Decimal>,
    /// Test instant.
    pub tested_at: Option<DateTime<Utc>>,
    /// Next test due date.
    pub next_due_date: Option<NaiveDate>,
    /// Notes.
    pub notes: Option<String>,
}

/// Partial update for one `health_lab_results` row (PATCH semantics:
/// `None` leaves the column untouched; `Some(None)` clears it).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct UpdateLabResult {
    /// New panel name.
    pub panel_name: Option<Option<String>>,
    /// New normalized biomarker key.
    pub biomarker_key: Option<String>,
    /// New value.
    pub value: Option<Option<Decimal>>,
    /// New unit.
    pub unit: Option<Option<String>>,
    /// New lower reference bound.
    pub ref_low: Option<Option<Decimal>>,
    /// New upper reference bound.
    pub ref_high: Option<Option<Decimal>>,
    /// New test instant.
    pub tested_at: Option<Option<DateTime<Utc>>>,
    /// New next due date.
    pub next_due_date: Option<Option<NaiveDate>>,
    /// New notes.
    pub notes: Option<Option<String>>,
}

/// Persists and reads `health_lab_results`, always tenanted by `user_id`.
#[async_trait]
pub trait LabResultRepository: Send + Sync {
    /// Creates one lab result row.
    async fn create(&self, user_id: Uuid, new: &NewLabResult) -> Result<LabResult, HealthError>;

    /// Lists lab results optionally filtered by biomarker key / panel name.
    async fn list(
        &self,
        user_id: Uuid,
        biomarker_key: Option<&str>,
        panel_name: Option<&str>,
    ) -> Result<Vec<LabResult>, HealthError>;

    /// Finds one lab result (tenancy-safe `None`).
    async fn find(&self, user_id: Uuid, lab_id: Uuid) -> Result<Option<LabResult>, HealthError>;

    /// Applies a partial update and returns the stored row.
    async fn update(
        &self,
        user_id: Uuid,
        lab_id: Uuid,
        changes: &UpdateLabResult,
    ) -> Result<LabResult, HealthError>;

    /// Deletes one lab result; `false` when it did not exist.
    async fn delete(&self, user_id: Uuid, lab_id: Uuid) -> Result<bool, HealthError>;
}

/// Domain events emitted by Module 3 (TASK-301 ingestion, TASK-302 readiness,
/// TASK-303A gradual habit engine, TASK-304A medication protocol).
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
    /// `regimen.taken` — emitted when a Taken/Late log is persisted
    /// (Doc 07 §3.3, Doc 03 §3.4-13).
    RegimenTaken {
        /// Owning regimen.
        regimen_id: Uuid,
        /// Human label.
        regimen_name: String,
        /// Logged outcome (`taken` or `late`).
        status: RegimenLogStatus,
        /// Actual intake instant.
        taken_at: DateTime<Utc>,
        /// Exact minute coffee/meal becomes safe after a fasted dose.
        safe_coffee_meal_at: Option<DateTime<Utc>>,
        /// Remaining stock after decrement.
        pills_remaining: Option<i16>,
    },
    /// `regimen.interaction_warning` — an `ABSORPTION_CONFLICT` was detected
    /// (Doc 07 §3.3, Doc 03 §3.4-10).
    RegimenInteractionWarning {
        /// Regimen whose mutation exposed the conflict.
        regimen_id: Uuid,
        /// The other side of the conflicting pair.
        conflicting_regimen_id: Uuid,
        /// Machine code (`ABSORPTION_CONFLICT`).
        code: String,
        /// Educational message including the mandatory disclaimer.
        message: String,
    },
    /// `regimen.refill_due` — remaining stock reached the threshold
    /// (Doc 07 §3.3, Doc 03 §3.4-13).
    RegimenRefillDue {
        /// Owning regimen.
        regimen_id: Uuid,
        /// Human label.
        regimen_name: String,
        /// Remaining pills after decrement.
        pills_remaining: i16,
        /// Effective threshold in days.
        refill_threshold_days: i16,
        /// Estimated pack cost in EGP.
        estimated_pack_cost_egp: Option<Decimal>,
    },
    /// `regimen.missed_critical` — a prescription-critical dose was not logged
    /// for the day (Tier 3 Urgent, Doc 04 alert note 13).
    RegimenMissedCritical {
        /// Owning regimen.
        regimen_id: Uuid,
        /// Human label.
        regimen_name: String,
        /// Missed calendar day.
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
