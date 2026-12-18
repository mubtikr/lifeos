//! Module 3 use cases: idempotent biometric ingestion, the medical-conditions
//! CRUD graph and System 2 safety-constraint evaluation (TASK-301).

use std::sync::Arc;

use chrono::{DateTime, Duration as ChronoDuration, NaiveDate, Utc};
use lifeos_domain::health_habits::{
    compute, evaluate_contraindications, evaluate_habit, route_new_habit, BiometricSample,
    BuildingHabit, Contraindication, EvaluatedHabit, HabitLogStatus, HabitStage, HabitWindow,
    HealthCondition, ProgressionState, ReadinessOutcome, RoutingDecision, UnlockCriteria,
    CALIBRATION_SLEEP_WEIGHT, CALIBRATION_SUBJECTIVE_WEIGHT, HRV_WEIGHT, MAX_BATCH_SIZE,
    PROGRESSION_REPLAY_HORIZON_DAYS, RHR_WEIGHT, SLEEP_ARCHITECTURE_WEIGHT, SLEEP_DURATION_WEIGHT,
    SUBJECTIVE_WEIGHT,
};
use rust_decimal::Decimal;
use sha2::{Digest, Sha256};
use uuid::Uuid;

use super::error::HealthError;
use super::ports::{
    BiometricSampleRepository, DailyReadinessRepository, HabitLogRepository, HabitRepository,
    HabitRoutingPlan, HealthConditionRepository, HealthEvent, HealthEventPublisher, InsertOutcome,
    NewBiometricSample, NewDailyReadiness, NewHabit, NewHabitLog, NewHealthCondition,
    ReadinessWindowPort, RegimenCompliancePort, ScheduledHabit, StoredHabit, UpdateHabit,
    UpdateHealthCondition, UserHabitState,
};

/// Status view for the wearables ingestion connection.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WearableStatus {
    /// Timezone used for local-day grouping.
    pub timezone: String,
    /// True when an active ingest token exists.
    pub connected: bool,
    /// Non-secret prefix of the active token.
    pub token_prefix: Option<String>,
    /// Label of the active token.
    pub token_label: Option<String>,
    /// When the active token was created.
    pub token_created_at: Option<DateTime<Utc>>,
    /// Last time the active token was used.
    pub token_last_used_at: Option<DateTime<Utc>>,
    /// Latest biometric sample instant.
    pub last_sample_at: Option<DateTime<Utc>>,
    /// Total stored biometric samples.
    pub sample_count: i64,
}

/// Newly minted ingest token: the secret is returned exactly once.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MintedIngestToken {
    /// Secret token value (never stored in plaintext).
    pub token: String,
    /// Stored metadata.
    pub record: super::ports::IngestTokenRecord,
}

/// Local-day aggregated biometric series.
#[derive(Debug, Clone, PartialEq)]
pub struct BiometricSeries {
    /// Requested metric alias (`sleep`, `hrv`, `rhr`).
    pub metric: String,
    /// Canonical unit (`h`, `ms`, `bpm`).
    pub unit: String,
    /// First local day.
    pub from: NaiveDate,
    /// Last local day.
    pub to: NaiveDate,
    /// Timezone used for local-day grouping.
    pub timezone: String,
    /// Aggregated points ordered by date.
    pub points: Vec<super::ports::BiometricSeriesPoint>,
}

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

    /// Returns the user's local calendar today based on their IANA timezone.
    pub async fn local_today(&self, user_id: Uuid) -> Result<NaiveDate, HealthError> {
        let timezone = self.samples.user_timezone(user_id).await?;
        Ok(local_date_for(Utc::now(), &timezone))
    }

    /// Wearables connection and sample status.
    pub async fn wearables_status(&self, user_id: Uuid) -> Result<WearableStatus, HealthError> {
        let timezone = self.samples.user_timezone(user_id).await?;
        let token = self.samples.active_ingest_token(user_id).await?;
        let (last_sample_at, sample_count) = self.samples.biometric_stats(user_id).await?;
        Ok(WearableStatus {
            timezone,
            connected: token.is_some(),
            token_prefix: token.as_ref().map(|item| item.token_prefix.clone()),
            token_label: token.as_ref().and_then(|item| item.label.clone()),
            token_created_at: token.as_ref().map(|item| item.created_at),
            token_last_used_at: token.as_ref().and_then(|item| item.last_used_at),
            last_sample_at,
            sample_count,
        })
    }

    /// Mints a new wearable ingest token; the secret is returned once.
    pub async fn create_ingest_token(
        &self,
        user_id: Uuid,
        label: Option<String>,
    ) -> Result<MintedIngestToken, HealthError> {
        let label = label
            .map(|raw| raw.trim().to_owned())
            .filter(|raw| !raw.is_empty());
        if label.as_ref().is_some_and(|raw| raw.chars().count() > 120) {
            return Err(HealthError::Validation(
                "label must be at most 120 characters".to_owned(),
            ));
        }
        let token = format!("lsw_{}{}", Uuid::new_v4().simple(), Uuid::new_v4().simple());
        let digest = Sha256::digest(token.as_bytes());
        let token_hash = format!("{digest:x}");
        let prefix: String = token.chars().take(12).collect();
        let record = self
            .samples
            .create_ingest_token(user_id, &token_hash, &prefix, label.as_deref())
            .await?;
        Ok(MintedIngestToken { token, record })
    }

    /// Revokes every active wearable ingest token for this user.
    pub async fn revoke_ingest_tokens(&self, user_id: Uuid) -> Result<u64, HealthError> {
        self.samples.revoke_ingest_tokens(user_id).await
    }

    /// Reads the stored health reminders document (defaults when unset).
    pub async fn get_reminders(&self, user_id: Uuid) -> Result<serde_json::Value, HealthError> {
        let stored = self.samples.get_reminders(user_id).await?;
        match stored {
            Some(raw) => serde_json::from_str(&raw)
                .map_err(|error| HealthError::store(format!("invalid reminders JSON: {error}"))),
            None => Ok(default_reminders()),
        }
    }

    /// Persists the health reminders document (must be a JSON object).
    pub async fn put_reminders(
        &self,
        user_id: Uuid,
        config: &serde_json::Value,
    ) -> Result<serde_json::Value, HealthError> {
        let Some(object) = config.as_object() else {
            return Err(HealthError::Validation(
                "reminders config must be a JSON object".to_owned(),
            ));
        };
        for key in ["morning_time", "evening_time"] {
            if let Some(value) = object.get(key) {
                if !value.is_null() {
                    let Some(text) = value.as_str() else {
                        return Err(HealthError::Validation(format!(
                            "{key} must be an HH:MM string"
                        )));
                    };
                    if !valid_hhmm(text) {
                        return Err(HealthError::Validation(format!(
                            "{key} must be an HH:MM time"
                        )));
                    }
                }
            }
        }
        for key in [
            "enabled",
            "habits_enabled",
            "regimens_enabled",
            "labs_enabled",
        ] {
            if let Some(value) = object.get(key) {
                if !value.is_boolean() {
                    return Err(HealthError::Validation(format!("{key} must be a boolean")));
                }
            }
        }
        let raw = serde_json::to_string(config)
            .map_err(|error| HealthError::Validation(format!("invalid reminders: {error}")))?;
        self.samples.put_reminders(user_id, &raw).await?;
        Ok(config.clone())
    }

    /// Local-day biometric series for `sleep`, `hrv` or `rhr`.
    pub async fn biometric_series(
        &self,
        user_id: Uuid,
        metric: &str,
        from: NaiveDate,
        to: NaiveDate,
    ) -> Result<BiometricSeries, HealthError> {
        let metric = metric.trim().to_ascii_lowercase();
        let unit = match metric.as_str() {
            "sleep" => "h",
            "hrv" => "ms",
            "rhr" => "bpm",
            other => {
                return Err(HealthError::Validation(format!(
                    "unknown metric: {other} (accepted: sleep, hrv, rhr)"
                )));
            }
        };
        if from > to {
            return Err(HealthError::Validation(
                "from must not be after to".to_owned(),
            ));
        }
        if (to - from).num_days() > 366 {
            return Err(HealthError::Validation(
                "date range may span at most 366 days".to_owned(),
            ));
        }
        let timezone = self.samples.user_timezone(user_id).await?;
        let points = self
            .samples
            .biometric_series(user_id, &metric, from, to, &timezone)
            .await?;
        Ok(BiometricSeries {
            metric,
            unit: unit.to_owned(),
            from,
            to,
            timezone,
            points,
        })
    }
}

fn default_reminders() -> serde_json::Value {
    serde_json::json!({
        "enabled": true,
        "morning_time": "08:00",
        "evening_time": "21:00",
        "habits_enabled": true,
        "regimens_enabled": true,
        "labs_enabled": true,
    })
}

fn valid_hhmm(raw: &str) -> bool {
    let Some((hour, minute)) = raw.split_once(':') else {
        return false;
    };
    let (Ok(hour), Ok(minute)) = (hour.parse::<u32>(), minute.parse::<u32>()) else {
        return false;
    };
    hour <= 23 && minute <= 59 && hour.to_string().len() <= 2 && minute.to_string().len() <= 2
}

/// One readiness component on the wire.
#[derive(Debug, Clone, PartialEq)]
pub struct ReadinessComponentView {
    /// Component kind (`sleep_duration`, `sleep_architecture`, `hrv`, `rhr`, `subjective`).
    pub kind: String,
    /// Weight percentage applied in the active mode.
    pub weight_pct: u32,
    /// Component score 0–100.
    pub score: u8,
    /// Weighted contribution to the final score.
    pub contribution: f64,
}

/// One structured, localized-ready anomaly on the wire.
#[derive(Debug, Clone, PartialEq)]
pub struct ReadinessAnomalyView {
    /// Machine code (`sleep_deprivation`, `rhr_spike`, `missed_critical_regimen`).
    pub code: String,
    /// Structured parameters for localized rendering.
    pub params: serde_json::Value,
}

/// Full readiness snapshot returned by the readiness endpoints.
#[derive(Debug, Clone, PartialEq)]
pub struct ReadinessView {
    /// Evaluated calendar day.
    pub date: NaiveDate,
    /// `calibrating` or `full`.
    pub mode: String,
    /// Final score (`None` only for hand-seeded rows).
    pub score: Option<u8>,
    /// True while fewer than seven days of history exist.
    pub is_calibrating: bool,
    /// Day X of 7 while calibrating.
    pub calibrating_day: Option<u8>,
    /// Structured component breakdown.
    pub components: Vec<ReadinessComponentView>,
    /// Structured anomalies with parameters.
    pub anomalies: Vec<ReadinessAnomalyView>,
    /// Stored slider value 1–5.
    pub subjective_score: Option<u8>,
    /// Manual sleep hours captured with the slider.
    pub sleep_hours: Option<f64>,
    /// Instant the score was last computed.
    pub computed_at: DateTime<Utc>,
    /// Morning Highlight downscale recommendation.
    pub highlight_scale_to_minutes: Option<u16>,
}

fn anomaly_details(triggers: &[lifeos_domain::health_habits::AnomalyTrigger]) -> serde_json::Value {
    use lifeos_domain::health_habits::AnomalyTrigger;
    serde_json::Value::Array(
        triggers
            .iter()
            .map(|trigger| match trigger {
                AnomalyTrigger::SleepDeprivation { consecutive_nights } => serde_json::json!({
                    "code": "sleep_deprivation",
                    "params": { "consecutive_nights": consecutive_nights },
                }),
                AnomalyTrigger::RhrSpike { delta_bpm } => serde_json::json!({
                    "code": "rhr_spike",
                    "params": { "delta_bpm": delta_bpm },
                }),
                AnomalyTrigger::MissedCriticalRegimen { regimen_id } => serde_json::json!({
                    "code": "missed_critical_regimen",
                    "params": { "regimen_id": regimen_id },
                }),
            })
            .collect(),
    )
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
        let computed_at = Utc::now();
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
            "anomaly_details": anomaly_details(&outcome.anomalies),
            "highlight_scale_to_minutes": outcome.highlight_scale_to_minutes,
            "sleep_hours": manual_sleep_hours,
            "computed_at": computed_at.to_rfc3339(),
        })
        .to_string();
        let record = NewDailyReadiness {
            date,
            score: i16::from(outcome.score),
            is_calibrating: outcome.is_calibrating,
            subjective_score: i16::from(subjective),
            breakdown,
            sleep_hours: manual_sleep_hours,
            computed_at,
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

    /// Returns the user's local calendar today based on their IANA timezone.
    pub async fn local_today(&self, user_id: Uuid) -> Result<NaiveDate, HealthError> {
        let timezone = self.window.user_timezone(user_id).await?;
        Ok(local_date_for(Utc::now(), &timezone))
    }

    /// Returns the persisted readiness view for `date`, or `None` when no
    /// readiness row exists yet.
    pub async fn readiness_for(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<ReadinessView>, HealthError> {
        let row = self.readiness.find(user_id, date).await?;
        Ok(row.as_ref().map(readiness_view_from_row))
    }

    /// Persists the Morning Subjective Energy Slider and recomputes readiness
    /// for `date` in one atomic use case.
    pub async fn set_subjective(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        subjective: u8,
        sleep_hours: Option<f64>,
    ) -> Result<ReadinessView, HealthError> {
        self.compute_readiness(user_id, date, subjective, sleep_hours)
            .await?;
        let row = self
            .readiness
            .find(user_id, date)
            .await?
            .ok_or(HealthError::store("readiness row disappeared after save"))?;
        Ok(readiness_view_from_row(&row))
    }
}

#[allow(clippy::too_many_lines)]
fn readiness_view_from_row(row: &super::ports::StoredDailyReadiness) -> ReadinessView {
    let parsed: serde_json::Value = row
        .breakdown
        .as_deref()
        .and_then(|raw| serde_json::from_str(raw).ok())
        .unwrap_or_else(|| serde_json::json!({}));
    let is_calibrating = row.is_calibrating;
    let mode = parsed
        .get("mode")
        .and_then(serde_json::Value::as_str)
        .unwrap_or(if is_calibrating {
            "calibrating"
        } else {
            "full"
        })
        .to_owned();
    let calibrating_day = parsed
        .get("calibrating_day")
        .and_then(serde_json::Value::as_u64)
        .and_then(|value| u8::try_from(value).ok());
    let components = [
        "sleep_duration",
        "sleep_architecture",
        "hrv",
        "rhr",
        "subjective",
    ]
    .into_iter()
    .map(|kind| {
        let score = parsed
            .get("components")
            .and_then(|value| value.get(kind))
            .and_then(serde_json::Value::as_u64)
            .and_then(|value| u8::try_from(value).ok())
            .unwrap_or(0);
        let weight_pct = parsed
            .get("weights")
            .and_then(|value| value.get(kind))
            .and_then(serde_json::Value::as_u64)
            .and_then(|value| u32::try_from(value).ok())
            .unwrap_or(0);
        #[allow(clippy::cast_precision_loss)]
        let contribution = f64::from(weight_pct) / 100.0 * f64::from(score);
        ReadinessComponentView {
            kind: kind.to_owned(),
            weight_pct,
            score,
            contribution,
        }
    })
    .collect();
    let anomalies = parsed
        .get("anomaly_details")
        .and_then(serde_json::Value::as_array)
        .map_or_else(
            || {
                parsed
                    .get("anomalies")
                    .and_then(serde_json::Value::as_array)
                    .map(|labels| {
                        labels
                            .iter()
                            .filter_map(serde_json::Value::as_str)
                            .map(|code| ReadinessAnomalyView {
                                code: code.to_owned(),
                                params: serde_json::json!({}),
                            })
                            .collect()
                    })
                    .unwrap_or_default()
            },
            |items| {
                items
                    .iter()
                    .filter_map(|item| {
                        let code = item.get("code").and_then(serde_json::Value::as_str)?;
                        let params = item
                            .get("params")
                            .cloned()
                            .unwrap_or(serde_json::Value::Null);
                        Some(ReadinessAnomalyView {
                            code: code.to_owned(),
                            params,
                        })
                    })
                    .collect::<Vec<_>>()
            },
        );
    let computed_at = parsed
        .get("computed_at")
        .and_then(serde_json::Value::as_str)
        .and_then(|raw| DateTime::parse_from_rfc3339(raw).ok())
        .map_or(row.computed_at, |instant| instant.with_timezone(&Utc));
    let sleep_hours = row.sleep_hours.or_else(|| {
        parsed
            .get("sleep_hours")
            .and_then(serde_json::Value::as_f64)
    });
    ReadinessView {
        date: row.date,
        mode,
        score: row.score.and_then(|value| u8::try_from(value).ok()),
        is_calibrating,
        calibrating_day,
        components,
        anomalies,
        subjective_score: row
            .subjective_score
            .and_then(|value| u8::try_from(value).ok()),
        sleep_hours,
        computed_at,
        highlight_scale_to_minutes: parsed
            .get("highlight_scale_to_minutes")
            .and_then(serde_json::Value::as_u64)
            .and_then(|value| u16::try_from(value).ok()),
    }
}

fn local_date_for(now: DateTime<Utc>, timezone: &str) -> NaiveDate {
    timezone.parse::<chrono_tz::Tz>().map_or_else(
        |_| now.date_naive(),
        |tz| now.with_timezone(&tz).date_naive(),
    )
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

/// Today's logged state attached to a habit snapshot.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HabitToday {
    /// Local calendar day the snapshot is reporting on.
    pub date: NaiveDate,
    /// Latest status logged for that day, when any.
    pub status: Option<HabitLogStatus>,
    /// Last write instant of that day's log, when any.
    pub logged_at: Option<DateTime<Utc>>,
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
    /// Today's logged state (date/status/logged_at).
    pub today: HabitToday,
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
        Ok(snapshot_from(&created, evaluated, unlock, today))
    }

    /// Returns the user's IANA timezone (falls back to `UTC`).
    pub async fn user_timezone(&self, user_id: Uuid) -> Result<String, HealthError> {
        self.habits.user_timezone(user_id).await
    }

    /// Resolves today's local calendar day for the user.
    pub async fn local_today(&self, user_id: Uuid) -> Result<NaiveDate, HealthError> {
        let timezone = self.habits.user_timezone(user_id).await?;
        Ok(local_date_for(Utc::now(), &timezone))
    }

    /// Lists every habit with fresh in-memory snapshots (no writes, no events).
    pub async fn list_habits(
        &self,
        user_id: Uuid,
        as_of: NaiveDate,
        today: NaiveDate,
    ) -> Result<Vec<HabitSnapshot>, HealthError> {
        self.list_habits_with_archived(user_id, as_of, today, false)
            .await
    }

    /// Lists habits, optionally including archived rows.
    pub async fn list_habits_with_archived(
        &self,
        user_id: Uuid,
        as_of: NaiveDate,
        today: NaiveDate,
        include_archived: bool,
    ) -> Result<Vec<HabitSnapshot>, HealthError> {
        ensure_not_future(as_of, today)?;
        let state = self
            .load_state_with(user_id, as_of, include_archived)
            .await?;
        let today_logs = self.today_log_map(user_id, &state.habits, today).await?;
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
                let mut snapshot = snapshot_from(habit, evaluated, unlock, today);
                snapshot.today = today_state(today, today_logs.get(&habit.id));
                snapshot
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
        let state = self.load_state_with(user_id, as_of, true).await?;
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
        let mut snapshot = snapshot_from(habit, evaluated, unlock, today);
        let today_logs = self
            .today_log_map(user_id, std::slice::from_ref(habit), today)
            .await?;
        snapshot.today = today_state(today, today_logs.get(&habit_id));
        Ok(snapshot)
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
        let today_logs = self
            .today_log_map(user_id, std::slice::from_ref(&habit), today)
            .await?;
        let mut snapshot = snapshot_from(&habit, evaluated, None, today);
        snapshot.today = today_state(today, today_logs.get(&habit_id));
        Ok(HabitLogResult {
            snapshot,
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
        let mut snapshot = snapshot_from(&outcome.habit, evaluated, unlock, today);
        let today_logs = self
            .today_log_map(user_id, std::slice::from_ref(&outcome.habit), today)
            .await?;
        snapshot.today = today_state(today, today_logs.get(&habit_id));
        Ok(snapshot)
    }

    /// Applies a partial habit update (title, actions, category, archive flag).
    pub async fn update_habit(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        changes: &UpdateHabit,
        as_of: NaiveDate,
        today: NaiveDate,
    ) -> Result<HabitSnapshot, HealthError> {
        ensure_not_future(as_of, today)?;
        let mut cleaned = changes.clone();
        for (field, value) in [
            ("title", cleaned.title.as_mut()),
            ("anchor_event", cleaned.anchor_event.as_mut()),
            ("seed_action", cleaned.seed_action.as_mut()),
            ("target_action", cleaned.target_action.as_mut()),
        ] {
            if let Some(text) = value {
                *text = validated_text(field, text)?;
            }
        }
        if let Some(Some(category_id)) = cleaned.primary_category_id {
            if !self.habits.category_owned(user_id, category_id).await? {
                return Err(HealthError::Validation(
                    "primary_category_id does not belong to this user".to_owned(),
                ));
            }
        }
        let updated = self
            .habits
            .update_habit(user_id, habit_id, &cleaned)
            .await?
            .ok_or(HealthError::NotFound("habit"))?;
        self.snapshot_for_habit(user_id, updated, as_of, today)
            .await
    }

    /// Archives or restores one habit and returns its fresh snapshot.
    pub async fn set_habit_archived(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        archived: bool,
        as_of: NaiveDate,
        today: NaiveDate,
    ) -> Result<HabitSnapshot, HealthError> {
        ensure_not_future(as_of, today)?;
        let updated = self
            .habits
            .set_archived(user_id, habit_id, archived)
            .await?
            .ok_or(HealthError::NotFound("habit"))?;
        self.snapshot_for_habit(user_id, updated, as_of, today)
            .await
    }

    /// Deletes one habit (hard delete with cascading logs).
    pub async fn delete_habit(&self, user_id: Uuid, habit_id: Uuid) -> Result<(), HealthError> {
        if !self.habits.delete_habit(user_id, habit_id).await? {
            return Err(HealthError::NotFound("habit"));
        }
        Ok(())
    }

    /// Deletes one habit log for a calendar day (undo) and returns the fresh
    /// snapshot.
    pub async fn delete_log(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        date: NaiveDate,
        as_of: NaiveDate,
        today: NaiveDate,
    ) -> Result<HabitSnapshot, HealthError> {
        ensure_not_future(as_of, today)?;
        if date > today {
            return Err(HealthError::Validation(
                "date cannot be in the future".to_owned(),
            ));
        }
        if self.habits.find(user_id, habit_id).await?.is_none() {
            return Err(HealthError::NotFound("habit"));
        }
        if !self.logs.delete_for_date(user_id, habit_id, date).await? {
            return Err(HealthError::NotFound("habit log"));
        }
        let habit = self
            .habits
            .find(user_id, habit_id)
            .await?
            .ok_or(HealthError::NotFound("habit"))?;
        let history = self
            .history_for(user_id, habit_id, horizon_floor(as_of))
            .await?;
        let evaluated = evaluate_for_display(&habit, &history, as_of, today);
        if habit.archived_at.is_none() {
            self.habits
                .update_projection(user_id, habit_id, evaluated.stage, evaluated.momentum_score)
                .await?;
        }
        self.snapshot_for_habit(user_id, habit, as_of, today).await
    }

    /// Returns a 14-day history window ending at `as_of` plus the snapshot.
    pub async fn habit_history(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        as_of: NaiveDate,
        today: NaiveDate,
    ) -> Result<(HabitSnapshot, Vec<(NaiveDate, HabitLogStatus)>), HealthError> {
        ensure_not_future(as_of, today)?;
        let from = as_of - ChronoDuration::days(13);
        let habit = self
            .habits
            .find(user_id, habit_id)
            .await?
            .ok_or(HealthError::NotFound("habit"))?;
        let history = self.logs.histories(user_id, &[habit_id], from).await?;
        let window_history = history_for_habit(history, habit_id);
        let snapshot = self
            .snapshot_for_habit(user_id, habit, as_of, today)
            .await?;
        Ok((snapshot, window_history))
    }

    async fn snapshot_for_habit(
        &self,
        user_id: Uuid,
        habit: StoredHabit,
        as_of: NaiveDate,
        today: NaiveDate,
    ) -> Result<HabitSnapshot, HealthError> {
        let state = self.load_state_with(user_id, as_of, true).await?;
        let target = state
            .habits
            .iter()
            .find(|candidate| candidate.id == habit.id)
            .cloned()
            .unwrap_or(habit);
        let evaluated = evaluate_in_state(&state, &target, as_of, today);
        let unlock = if evaluated.stage == HabitStage::Incubator {
            match route_new_habit(&building_views(&state, as_of, today)) {
                RoutingDecision::RouteToIncubator(criteria) => Some(criteria),
                RoutingDecision::ActivateSeed => None,
            }
        } else {
            None
        };
        let mut snapshot = snapshot_from(&target, evaluated, unlock, today);
        let today_logs = self
            .today_log_map(user_id, std::slice::from_ref(&target), today)
            .await?;
        snapshot.today = today_state(today, today_logs.get(&target.id));
        Ok(snapshot)
    }

    async fn today_log_map(
        &self,
        user_id: Uuid,
        habits: &[StoredHabit],
        date: NaiveDate,
    ) -> Result<std::collections::HashMap<Uuid, super::ports::HabitDayLog>, HealthError> {
        let ids: Vec<Uuid> = habits.iter().map(|habit| habit.id).collect();
        if ids.is_empty() {
            return Ok(std::collections::HashMap::new());
        }
        Ok(self
            .logs
            .day_logs(user_id, &ids, date)
            .await?
            .into_iter()
            .map(|log| (log.habit_id, log))
            .collect())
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
    async fn load_state_with(
        &self,
        user_id: Uuid,
        as_of: NaiveDate,
        include_archived: bool,
    ) -> Result<UserHabitState, HealthError> {
        let habits = if include_archived {
            self.habits.list_with_archived(user_id).await?
        } else {
            self.habits.list(user_id).await?
        };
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
    today: NaiveDate,
) -> HabitSnapshot {
    HabitSnapshot {
        habit: habit.clone(),
        stage: evaluated.stage,
        momentum_score: evaluated.momentum_score,
        consecutive_misses: evaluated.consecutive_misses,
        progression: evaluated.progression,
        unlock_criteria: unlock,
        today: HabitToday {
            date: today,
            status: None,
            logged_at: None,
        },
    }
}

fn today_state(date: NaiveDate, log: Option<&super::ports::HabitDayLog>) -> HabitToday {
    HabitToday {
        date,
        status: log.map(|value| value.status),
        logged_at: log.map(|value| value.logged_at),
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
