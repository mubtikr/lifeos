//! Module 3 use cases: idempotent biometric ingestion, the medical-conditions
//! CRUD graph and System 2 safety-constraint evaluation (TASK-301).

use std::sync::Arc;

use chrono::{Duration as ChronoDuration, NaiveDate};
use lifeos_domain::health_habits::{
    compute, evaluate_contraindications, evaluate_habit, route_new_habit, BiometricSample,
    BuildingHabit, Contraindication, EvaluatedHabit, HabitLogStatus, HabitStage, HabitWindow,
    HealthCondition, ProgressionState, ReadinessOutcome, RoutingDecision, UnlockCriteria,
    CALIBRATION_SLEEP_WEIGHT, CALIBRATION_SUBJECTIVE_WEIGHT, HRV_WEIGHT, MAX_BATCH_SIZE,
    PROGRESSION_REPLAY_HORIZON_DAYS, RHR_WEIGHT, SLEEP_ARCHITECTURE_WEIGHT, SLEEP_DURATION_WEIGHT,
    SUBJECTIVE_WEIGHT,
};
use rust_decimal::Decimal;
use uuid::Uuid;

use super::error::HealthError;
use super::ports::{
    BiometricSampleRepository, DailyReadinessRepository, HabitLogRepository, HabitRepository,
    HabitRoutingPlan, HealthConditionRepository, HealthEvent, HealthEventPublisher, InsertOutcome,
    NewBiometricSample, NewDailyReadiness, NewHabit, NewHabitLog, NewHealthCondition,
    ReadinessWindowPort, RegimenCompliancePort, ScheduledHabit, StoredHabit, UpdateHealthCondition,
    UserHabitState,
};

/// Health, biometrics and conditions service shared by every HTTP handler.
pub struct HealthHabitsService {
    samples: Arc<dyn BiometricSampleRepository>,
    conditions: Arc<dyn HealthConditionRepository>,
    events: Arc<dyn HealthEventPublisher>,
}

impl HealthHabitsService {
    /// Builds the service from its ports.
    #[must_use]
    pub const fn new(
        samples: Arc<dyn BiometricSampleRepository>,
        conditions: Arc<dyn HealthConditionRepository>,
        events: Arc<dyn HealthEventPublisher>,
    ) -> Self {
        Self {
            samples,
            conditions,
            events,
        }
    }

    /// Ingests one authenticated batch (AC1): validates, inserts idempotently
    /// and emits `biometric.synced` exactly once when rows landed.
    pub async fn ingest(
        &self,
        user_id: Uuid,
        samples: Vec<NewBiometricSample>,
    ) -> Result<InsertOutcome, HealthError> {
        if samples.is_empty() {
            return Err(HealthError::Validation(
                "at least one biometric sample is required".to_owned(),
            ));
        }
        if samples.len() > MAX_BATCH_SIZE {
            return Err(HealthError::Validation(format!(
                "a batch may carry at most {MAX_BATCH_SIZE} samples"
            )));
        }
        for sample in &samples {
            let domain_sample = BiometricSample {
                client_event_id: sample.client_event_id.clone(),
                recorded_at: sample.recorded_at,
                metric_type: sample.metric_type,
                value: sample.value,
                unit: sample.unit.clone(),
                source: sample.source.clone(),
            };
            domain_sample.validate().map_err(HealthError::Validation)?;
        }
        let outcome = self.samples.insert_batch(user_id, &samples).await?;
        if outcome.persisted > 0 {
            self.events
                .publish(
                    user_id,
                    HealthEvent::BiometricSynced {
                        persisted: outcome.persisted,
                        duplicates: outcome.duplicates,
                    },
                )
                .await;
        }
        Ok(outcome)
    }

    /// Creates one medical condition.
    pub async fn create_condition(
        &self,
        user_id: Uuid,
        new: &NewHealthCondition,
    ) -> Result<HealthCondition, HealthError> {
        validate_condition_name(&new.condition_name)?;
        validate_constraints(&new.safety_constraints)?;
        self.conditions.create(user_id, new).await
    }

    /// Lists every condition for this user.
    pub async fn list_conditions(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<HealthCondition>, HealthError> {
        self.conditions.list(user_id).await
    }

    /// Reads one condition (tenancy-safe 404).
    pub async fn get_condition(
        &self,
        user_id: Uuid,
        condition_id: Uuid,
    ) -> Result<HealthCondition, HealthError> {
        self.conditions
            .find(user_id, condition_id)
            .await?
            .ok_or(HealthError::NotFound("health condition"))
    }

    /// Applies one partial update.
    pub async fn update_condition(
        &self,
        user_id: Uuid,
        condition_id: Uuid,
        changes: &UpdateHealthCondition,
    ) -> Result<HealthCondition, HealthError> {
        if let Some(name) = changes.condition_name.as_deref() {
            validate_condition_name(name)?;
        }
        if let Some(constraints) = changes.safety_constraints.as_deref() {
            validate_constraints(constraints)?;
        }
        self.conditions
            .find(user_id, condition_id)
            .await?
            .ok_or(HealthError::NotFound("health condition"))?;
        self.conditions.update(user_id, condition_id, changes).await
    }

    /// Deletes one condition.
    pub async fn delete_condition(
        &self,
        user_id: Uuid,
        condition_id: Uuid,
    ) -> Result<(), HealthError> {
        if !self.conditions.delete(user_id, condition_id).await? {
            return Err(HealthError::NotFound("health condition"));
        }
        Ok(())
    }

    /// Evaluates active conditions into structured contraindications (AC2).
    pub async fn contraindications(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<Contraindication>, HealthError> {
        let active = self.conditions.list_active(user_id).await?;
        Ok(evaluate_contraindications(&active))
    }
}

/// Daily Energy Readiness use case (TASK-302, Doc 03 §3.2).
///
/// Separate from [`HealthHabitsService`] so its existing constructor callers
/// stay untouched; it composes the same [`HealthEventPublisher`] port.
pub struct ReadinessService {
    window: Arc<dyn ReadinessWindowPort>,
    regimens: Arc<dyn RegimenCompliancePort>,
    readiness: Arc<dyn DailyReadinessRepository>,
    events: Arc<dyn HealthEventPublisher>,
}

impl ReadinessService {
    /// Builds the readiness use case from its ports.
    #[must_use]
    pub const fn new(
        window: Arc<dyn ReadinessWindowPort>,
        regimens: Arc<dyn RegimenCompliancePort>,
        readiness: Arc<dyn DailyReadinessRepository>,
        events: Arc<dyn HealthEventPublisher>,
    ) -> Self {
        Self {
            window,
            regimens,
            readiness,
            events,
        }
    }

    /// Computes, persists and publishes one day's readiness score.
    ///
    /// `subjective` is the 1–5 Morning Subjective Energy Slider;
    /// `manual_sleep_hours` is the optional zero-wearable sleep entry.
    pub async fn compute_readiness(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        subjective: u8,
        manual_sleep_hours: Option<f64>,
    ) -> Result<ReadinessOutcome, HealthError> {
        if !(1..=5).contains(&subjective) {
            return Err(HealthError::Validation(
                "subjective energy must be between 1 and 5".to_owned(),
            ));
        }
        if let Some(hours) = manual_sleep_hours {
            if !hours.is_finite() || !(0.0..=24.0).contains(&hours) {
                return Err(HealthError::Validation(
                    "manual_sleep_hours must be a finite value between 0 and 24".to_owned(),
                ));
            }
        }
        let window = self.window.load_window(user_id, date).await?;
        let missed = self
            .regimens
            .missed_critical_regimens(user_id, date)
            .await?;
        let missed_ids: Vec<Uuid> = missed.iter().map(|miss| miss.regimen_id).collect();
        let outcome = compute(date, &window, &missed_ids, subjective, manual_sleep_hours);
        let weights = if outcome.is_calibrating {
            serde_json::json!({
                "sleep_duration": CALIBRATION_SLEEP_WEIGHT,
                "sleep_architecture": 0,
                "hrv": 0,
                "rhr": 0,
                "subjective": CALIBRATION_SUBJECTIVE_WEIGHT,
            })
        } else {
            serde_json::json!({
                "sleep_duration": SLEEP_DURATION_WEIGHT,
                "sleep_architecture": SLEEP_ARCHITECTURE_WEIGHT,
                "hrv": HRV_WEIGHT,
                "rhr": RHR_WEIGHT,
                "subjective": SUBJECTIVE_WEIGHT,
            })
        };
        let breakdown = serde_json::json!({
            "mode": if outcome.is_calibrating { "calibrating" } else { "full" },
            "calibrating_day": outcome.calibrating_day,
            "components": {
                "sleep_duration": outcome.components.sleep_duration,
                "sleep_architecture": outcome.components.sleep_architecture,
                "hrv": outcome.components.hrv,
                "rhr": outcome.components.rhr,
                "subjective": outcome.components.subjective,
            },
            "weights": weights,
            "anomalies": outcome.anomalies.iter().map(anomaly_label).collect::<Vec<_>>(),
            "highlight_scale_to_minutes": outcome.highlight_scale_to_minutes,
        })
        .to_string();
        let record = NewDailyReadiness {
            date,
            score: i16::from(outcome.score),
            is_calibrating: outcome.is_calibrating,
            subjective_score: i16::from(subjective),
            breakdown,
        };
        self.readiness.save(user_id, &record).await?;
        self.events
            .publish(
                user_id,
                HealthEvent::ReadinessComputed {
                    date,
                    score: outcome.score,
                    is_calibrating: outcome.is_calibrating,
                    highlight_scale_to_minutes: outcome.highlight_scale_to_minutes,
                },
            )
            .await;
        if let Some(severity) = outcome.severity {
            self.events
                .publish(
                    user_id,
                    HealthEvent::BiometricAnomaly {
                        date,
                        triggers: outcome.anomalies.clone(),
                        severity,
                    },
                )
                .await;
        }
        Ok(outcome)
    }
}

/// Scheduler page size for the daily silent-miss scan.
pub const HABIT_SCAN_PAGE_SIZE: usize = 100;

/// Validated input for creating one habit (TASK-303A).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewHabitInput {
    /// Owning life pillar.
    pub pillar_id: Uuid,
    /// Optional category tag.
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

/// One habit snapshot: stored row + pure evaluation + routing metadata.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HabitSnapshot {
    /// Stored habit row.
    pub habit: StoredHabit,
    /// Stage after progression replay (`seed`/`sprout`/`rooted`/`maintenance`/`incubator`).
    pub stage: HabitStage,
    /// 0-100 exponential momentum score.
    pub momentum_score: Decimal,
    /// Consecutive missed days at the evaluation date.
    pub consecutive_misses: u32,
    /// Progression projection for the UI ladder.
    pub progression: ProgressionState,
    /// Unlocking criteria when the habit waits in the incubator.
    pub unlock_criteria: Option<UnlockCriteria>,
}

/// Outcome of one habit-log write (`persisted = false` on idempotent replay).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HabitLogResult {
    /// Fresh snapshot after the write (or unchanged on duplicate replay).
    pub snapshot: HabitSnapshot,
    /// Whether this call inserted a new `habit_logs` row.
    pub persisted: bool,
}

/// Gradual Habit Engine use case (TASK-303A, Doc 03 §3.3).
///
/// Separate from [`HealthHabitsService`] so its existing constructor callers
/// stay untouched; it composes the same [`HealthEventPublisher`] port.
pub struct HabitService {
    habits: Arc<dyn HabitRepository>,
    logs: Arc<dyn HabitLogRepository>,
    events: Arc<dyn HealthEventPublisher>,
}

impl HabitService {
    /// Builds the habit use case from its ports.
    #[must_use]
    pub const fn new(
        habits: Arc<dyn HabitRepository>,
        logs: Arc<dyn HabitLogRepository>,
        events: Arc<dyn HealthEventPublisher>,
    ) -> Self {
        Self {
            habits,
            logs,
            events,
        }
    }

    /// Creates a habit, applying the Capacity Cap routing atomically (AC1).
    ///
    /// Pillar and category references are verified against the caller's
    /// tenancy first (Doc 06 §2.4). The routing read and the insert run under
    /// one per-user advisory lock, so concurrent creates can never exceed two
    /// concurrent building habits; a full cap lands the habit in `incubator`
    /// with the explicit unlocking-criteria explanation.
    pub async fn create_habit(
        &self,
        user_id: Uuid,
        input: NewHabitInput,
        today: NaiveDate,
    ) -> Result<HabitSnapshot, HealthError> {
        let title = validated_text("title", &input.title)?;
        let anchor_event = validated_text("anchor_event", &input.anchor_event)?;
        let seed_action = validated_text("seed_action", &input.seed_action)?;
        let target_action = validated_text("target_action", &input.target_action)?;
        if !self.habits.pillar_owned(user_id, input.pillar_id).await? {
            return Err(HealthError::Validation(
                "pillar_id does not belong to this user".to_owned(),
            ));
        }
        if let Some(category_id) = input.primary_category_id {
            if !self.habits.category_owned(user_id, category_id).await? {
                return Err(HealthError::Validation(
                    "primary_category_id does not belong to this user".to_owned(),
                ));
            }
        }
        let new = NewHabit {
            pillar_id: input.pillar_id,
            primary_category_id: input.primary_category_id,
            title,
            anchor_event,
            seed_action,
            target_action,
        };
        let decide = move |state: &UserHabitState| HabitRoutingPlan {
            decision: route_new_habit(&building_views(state, today, today)),
            momentum_score: Decimal::ZERO,
        };
        let (created, plan) = self
            .habits
            .create_routed(user_id, &new, horizon_floor(today), &decide)
            .await?;
        let unlock = match plan.decision {
            RoutingDecision::RouteToIncubator(criteria) => Some(criteria),
            RoutingDecision::ActivateSeed => None,
        };
        let evaluated = evaluate_for_display(&created, &[], created.created_on, today);
        Ok(snapshot_from(&created, evaluated, unlock))
    }

    /// Lists every habit with fresh in-memory snapshots (no writes, no events).
    pub async fn list_habits(
        &self,
        user_id: Uuid,
        as_of: NaiveDate,
        today: NaiveDate,
    ) -> Result<Vec<HabitSnapshot>, HealthError> {
        ensure_not_future(as_of, today)?;
        let state = self.load_state(user_id, as_of).await?;
        let incubator_unlock = match route_new_habit(&building_views(&state, as_of, today)) {
            RoutingDecision::RouteToIncubator(criteria) => Some(criteria),
            RoutingDecision::ActivateSeed => None,
        };
        Ok(state
            .habits
            .iter()
            .map(|habit| {
                let evaluated = evaluate_in_state(&state, habit, as_of, today);
                let unlock = if evaluated.stage == HabitStage::Incubator {
                    incubator_unlock.clone()
                } else {
                    None
                };
                snapshot_from(habit, evaluated, unlock)
            })
            .collect())
    }

    /// Returns one habit with a fresh snapshot (no writes, no events).
    pub async fn get_habit(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        as_of: NaiveDate,
        today: NaiveDate,
    ) -> Result<HabitSnapshot, HealthError> {
        ensure_not_future(as_of, today)?;
        let state = self.load_state(user_id, as_of).await?;
        let habit = state
            .habits
            .iter()
            .find(|habit| habit.id == habit_id)
            .ok_or(HealthError::NotFound("habit"))?;
        let evaluated = evaluate_in_state(&state, habit, as_of, today);
        let unlock = if evaluated.stage == HabitStage::Incubator {
            match route_new_habit(&building_views(&state, as_of, today)) {
                RoutingDecision::RouteToIncubator(criteria) => Some(criteria),
                RoutingDecision::ActivateSeed => None,
            }
        } else {
            None
        };
        Ok(snapshot_from(habit, evaluated, unlock))
    }

    /// Records one habit day, replays momentum/progression, persists the
    /// projection and emits `habit.missed_consecutive` when a miss streak
    /// newly reaches its second consecutive day (AC2).
    pub async fn log_habit(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        log: NewHabitLog,
        today: NaiveDate,
    ) -> Result<HabitLogResult, HealthError> {
        let habit = self
            .habits
            .find(user_id, habit_id)
            .await?
            .ok_or(HealthError::NotFound("habit"))?;
        let client_event_id = log.client_event_id.trim().to_owned();
        if client_event_id.is_empty() {
            return Err(HealthError::Validation(
                "client_event_id is required".to_owned(),
            ));
        }
        if log.date > today {
            return Err(HealthError::Validation(
                "date cannot be in the future".to_owned(),
            ));
        }
        if log.date < habit.created_on {
            return Err(HealthError::Validation(
                "date cannot precede the habit creation day".to_owned(),
            ));
        }
        if habit.stage == HabitStage::Incubator {
            return Err(HealthError::Validation(
                "habit is in the incubator and cannot be logged until activated".to_owned(),
            ));
        }
        let history_floor = horizon_floor(habit.created_on.max(log.date));
        let outcome = self
            .logs
            .insert(
                user_id,
                &NewHabitLog {
                    habit_id,
                    date: log.date,
                    status: log.status,
                    client_event_id,
                },
            )
            .await?;
        let history = self.history_for(user_id, habit_id, history_floor).await?;
        // Replays always evaluate at the logged history (never at a rejected
        // duplicate date), so an idempotent replay returns the same snapshot.
        let latest = history
            .iter()
            .map(|(date, _)| *date)
            .max()
            .unwrap_or(habit.created_on);
        let evaluated = evaluate_stored(&habit, &history, latest);
        if outcome.persisted {
            self.habits
                .update_projection(user_id, habit_id, evaluated.stage, evaluated.momentum_score)
                .await?;
            if evaluated.streak_reached_two {
                if let Some(streak_date) = evaluated.streak_date {
                    if self
                        .habits
                        .claim_missed_streak(user_id, habit_id, streak_date)
                        .await?
                    {
                        self.events
                            .publish(
                                user_id,
                                HealthEvent::HabitMissedConsecutive {
                                    habit_id,
                                    habit_title: habit.title.clone(),
                                    consecutive_days: 2,
                                    date: streak_date,
                                },
                            )
                            .await;
                    }
                }
            }
        }
        Ok(HabitLogResult {
            snapshot: snapshot_from(&habit, evaluated, None),
            persisted: outcome.persisted,
        })
    }

    /// Attempts to move an incubated habit into the Seed phase atomically.
    ///
    /// Returns the habit unchanged with its unlock criteria when the cap is
    /// still full (a domain routing outcome, not an error).
    pub async fn activate_habit(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        as_of: NaiveDate,
        today: NaiveDate,
    ) -> Result<HabitSnapshot, HealthError> {
        ensure_not_future(as_of, today)?;
        let decide = move |state: &UserHabitState| {
            let target_momentum = state
                .habits
                .iter()
                .find(|habit| habit.id == habit_id)
                .map_or(Decimal::ZERO, |habit| {
                    evaluate_in_state(state, habit, as_of, today).momentum_score
                });
            HabitRoutingPlan {
                decision: route_new_habit(&building_views(state, as_of, today)),
                momentum_score: target_momentum,
            }
        };
        let outcome = self
            .habits
            .activate_routed(user_id, habit_id, horizon_floor(as_of), &decide)
            .await?;
        let history = self
            .history_for(user_id, habit_id, horizon_floor(as_of))
            .await?;
        let evaluated = evaluate_for_display(&outcome.habit, &history, as_of, today);
        let unlock = match outcome.decision {
            Some(RoutingDecision::RouteToIncubator(criteria)) => Some(criteria),
            Some(RoutingDecision::ActivateSeed) | None => None,
        };
        Ok(snapshot_from(&outcome.habit, evaluated, unlock))
    }

    /// Daily silent-miss scan (AC2): pages through every active habit,
    /// re-evaluates it as of the last completed day (`today - 1`) and
    /// publishes `habit.missed_consecutive` for any miss streak that reached
    /// day two and has not been claimed yet — even when the user never writes
    /// again. The durable `missed_streak_notified_on` marker makes this
    /// restart-safe and multi-instance safe, and catches up after downtime.
    /// Per-habit failures are logged and skipped; page reads propagate errors.
    pub async fn run_daily_missed_scan(&self, today: NaiveDate) -> Result<usize, HealthError> {
        let Some(yesterday) = today.pred_opt() else {
            return Ok(0);
        };
        let floor = horizon_floor(yesterday);
        let mut after: Option<(Uuid, Uuid)> = None;
        let mut published = 0_usize;
        loop {
            let page = self
                .habits
                .list_scheduled_page(after, HABIT_SCAN_PAGE_SIZE)
                .await?;
            let Some(last) = page.last().copied() else {
                break;
            };
            let page_len = page.len();
            for scheduled in self.habits.load_scheduled_page(&page, floor).await? {
                let habit_id = scheduled.habit.id;
                match self.scan_scheduled_habit(scheduled, yesterday).await {
                    Ok(true) => published += 1,
                    Ok(false) => {}
                    Err(error) => {
                        tracing::warn!(
                            %error,
                            %habit_id,
                            "habit missed-consecutive scan skipped one habit"
                        );
                    }
                }
            }
            if page_len < HABIT_SCAN_PAGE_SIZE {
                break;
            }
            after = Some(last);
        }
        Ok(published)
    }

    /// Evaluates and claims one scheduled habit.
    async fn scan_scheduled_habit(
        &self,
        scheduled: ScheduledHabit,
        yesterday: NaiveDate,
    ) -> Result<bool, HealthError> {
        let evaluated = evaluate_stored(&scheduled.habit, &scheduled.history, yesterday);
        self.habits
            .update_projection(
                scheduled.user_id,
                scheduled.habit.id,
                evaluated.stage,
                evaluated.momentum_score,
            )
            .await?;
        if !evaluated.streak_reached_two {
            return Ok(false);
        }
        let Some(streak_date) = evaluated.streak_date else {
            return Ok(false);
        };
        if !self
            .habits
            .claim_missed_streak(scheduled.user_id, scheduled.habit.id, streak_date)
            .await?
        {
            return Ok(false);
        }
        self.events
            .publish(
                scheduled.user_id,
                HealthEvent::HabitMissedConsecutive {
                    habit_id: scheduled.habit.id,
                    habit_title: scheduled.habit.title.clone(),
                    consecutive_days: 2,
                    date: streak_date,
                },
            )
            .await;
        Ok(true)
    }

    /// Loads every habit plus its logged history in two tenanted queries,
    /// bounded by the replay horizon floor.
    async fn load_state(
        &self,
        user_id: Uuid,
        as_of: NaiveDate,
    ) -> Result<UserHabitState, HealthError> {
        let habits = self.habits.list(user_id).await?;
        let ids: Vec<Uuid> = habits.iter().map(|habit| habit.id).collect();
        let histories = if ids.is_empty() {
            Vec::new()
        } else {
            self.logs
                .histories(user_id, &ids, horizon_floor(as_of))
                .await?
        };
        Ok(UserHabitState { habits, histories })
    }

    /// Loads the logged history of one habit (oldest first) bounded by `from`.
    async fn history_for(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        from: NaiveDate,
    ) -> Result<Vec<(NaiveDate, HabitLogStatus)>, HealthError> {
        Ok(history_for_habit(
            self.logs.histories(user_id, &[habit_id], from).await?,
            habit_id,
        ))
    }
}

fn history_for_habit(
    rows: Vec<(Uuid, NaiveDate, HabitLogStatus)>,
    habit_id: Uuid,
) -> Vec<(NaiveDate, HabitLogStatus)> {
    rows.into_iter()
        .filter(|(id, _, _)| *id == habit_id)
        .map(|(_, date, status)| (date, status))
        .collect()
}

fn building_view(evaluated: &EvaluatedHabit) -> BuildingHabit {
    BuildingHabit {
        stage: evaluated.stage,
        momentum_score: evaluated.momentum_score,
    }
}

fn building_views(
    state: &UserHabitState,
    as_of: NaiveDate,
    today: NaiveDate,
) -> Vec<BuildingHabit> {
    state
        .habits
        .iter()
        .map(|habit| building_view(&evaluate_in_state(state, habit, as_of, today)))
        .collect()
}

fn evaluate_in_state(
    state: &UserHabitState,
    habit: &StoredHabit,
    as_of: NaiveDate,
    today: NaiveDate,
) -> EvaluatedHabit {
    evaluate_for_display(habit, &state.history(habit.id), as_of, today)
}

fn ensure_not_future(as_of: NaiveDate, today: NaiveDate) -> Result<(), HealthError> {
    if as_of > today {
        return Err(HealthError::Validation(
            "as_of cannot be in the future".to_owned(),
        ));
    }
    Ok(())
}

/// Replay horizon floor for SQL history loads: one year of look-back.
fn horizon_floor(anchor: NaiveDate) -> NaiveDate {
    anchor - ChronoDuration::days(i64::from(PROGRESSION_REPLAY_HORIZON_DAYS).saturating_sub(1))
}

fn habit_window(
    habit: &StoredHabit,
    history: &[(NaiveDate, HabitLogStatus)],
    as_of: NaiveDate,
) -> HabitWindow {
    // The active window starts on the first logged day: days before the first
    // check-in (including incubation time and creation day) are never
    // penalised (D8). With no log at all the window is empty, so a fresh or
    // just-activated habit reports zero misses.
    match history.first() {
        Some((first, _)) => HabitWindow {
            start: (*first).max(habit.created_on),
            as_of,
            days: history.to_vec(),
        },
        None => HabitWindow {
            start: as_of + ChronoDuration::days(1),
            as_of,
            days: Vec::new(),
        },
    }
}

fn evaluate_stored(
    habit: &StoredHabit,
    history: &[(NaiveDate, HabitLogStatus)],
    as_of: NaiveDate,
) -> EvaluatedHabit {
    evaluate_habit(habit.stage, &habit_window(habit, history, as_of))
}

/// Display evaluation: the still-in-progress current day only counts once it
/// has a log; otherwise evaluation stops at the last completed day.
fn evaluate_for_display(
    habit: &StoredHabit,
    history: &[(NaiveDate, HabitLogStatus)],
    as_of: NaiveDate,
    today: NaiveDate,
) -> EvaluatedHabit {
    let effective = if as_of >= today && history.last().is_none_or(|(logged, _)| *logged < as_of) {
        as_of.pred_opt().unwrap_or(as_of)
    } else {
        as_of
    };
    evaluate_stored(habit, history, effective)
}

fn snapshot_from(
    habit: &StoredHabit,
    evaluated: EvaluatedHabit,
    unlock: Option<UnlockCriteria>,
) -> HabitSnapshot {
    HabitSnapshot {
        habit: habit.clone(),
        stage: evaluated.stage,
        momentum_score: evaluated.momentum_score,
        consecutive_misses: evaluated.consecutive_misses,
        progression: evaluated.progression,
        unlock_criteria: unlock,
    }
}

/// Trims and validates one required free-text field.
fn validated_text(field: &str, raw: &str) -> Result<String, HealthError> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Err(HealthError::Validation(format!("{field} is required")));
    }
    if trimmed.chars().count() > 200 {
        return Err(HealthError::Validation(format!(
            "{field} must be at most 200 characters"
        )));
    }
    Ok(trimmed.to_owned())
}

/// Stable wire label for one anomaly trigger in the breakdown JSONB.
fn anomaly_label(trigger: &lifeos_domain::health_habits::AnomalyTrigger) -> &'static str {
    use lifeos_domain::health_habits::AnomalyTrigger;
    match trigger {
        AnomalyTrigger::SleepDeprivation { .. } => "sleep_deprivation",
        AnomalyTrigger::RhrSpike { .. } => "rhr_spike",
        AnomalyTrigger::MissedCriticalRegimen { .. } => "missed_critical_regimen",
    }
}

/// Rejects blank condition labels before they reach SQL.
fn validate_condition_name(name: &str) -> Result<(), HealthError> {
    let trimmed = name.trim();
    if trimmed.is_empty() {
        return Err(HealthError::Validation(
            "condition_name is required".to_owned(),
        ));
    }
    if trimmed.chars().count() > 200 {
        return Err(HealthError::Validation(
            "condition_name must be at most 200 characters".to_owned(),
        ));
    }
    Ok(())
}

/// Rejects blank constraint keys so System 2 never sees an empty rule.
fn validate_constraints(constraints: &[String]) -> Result<(), HealthError> {
    if constraints.iter().any(|key| key.trim().is_empty()) {
        return Err(HealthError::Validation(
            "safety_constraints entries must be non-empty keys".to_owned(),
        ));
    }
    Ok(())
}
