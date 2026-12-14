//! Biometric metric vocabulary and raw-sample validation (Doc 03 §3.2-1).
//!
//! HealthKit and the custom-ring webhook feed the same normalised vocabulary;
//! Google Health Connect will map into it unchanged when Android launches.

use chrono::{DateTime, Utc};

/// Largest batch one authenticated ingest call accepts.
pub const MAX_BATCH_SIZE: usize = 500;

/// Longest accepted `client_event_id` (deterministic dedup key).
const MAX_EVENT_ID_LEN: usize = 200;

/// The physiological signals Module 3 normalises (Doc 03 §3.2-1).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum MetricType {
    /// Core sleep stage sample.
    SleepStageCore,
    /// Deep sleep stage sample.
    SleepStageDeep,
    /// REM sleep stage sample.
    SleepStageRem,
    /// Awake stage sample.
    SleepStageAwake,
    /// Resting heart rate.
    RestingHeartRate,
    /// Heart-rate variability, SDNN.
    HrvSdnn,
    /// Heart-rate variability, RMSSD.
    HrvRmssd,
    /// Step count.
    Steps,
    /// Active energy expenditure.
    ActiveEnergy,
    /// Recorded workout.
    Workout,
    /// Body mass.
    BodyMass,
    /// Blood oxygen saturation.
    Spo2,
}

impl MetricType {
    /// Every accepted metric, in Doc 03 §3.2 order.
    pub const ALL: [Self; 12] = [
        Self::SleepStageCore,
        Self::SleepStageDeep,
        Self::SleepStageRem,
        Self::SleepStageAwake,
        Self::RestingHeartRate,
        Self::HrvSdnn,
        Self::HrvRmssd,
        Self::Steps,
        Self::ActiveEnergy,
        Self::Workout,
        Self::BodyMass,
        Self::Spo2,
    ];

    /// Stable wire form stored in `biometric_samples.metric_type`.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::SleepStageCore => "sleep_stage_core",
            Self::SleepStageDeep => "sleep_stage_deep",
            Self::SleepStageRem => "sleep_stage_rem",
            Self::SleepStageAwake => "sleep_stage_awake",
            Self::RestingHeartRate => "resting_heart_rate",
            Self::HrvSdnn => "hrv_sdnn",
            Self::HrvRmssd => "hrv_rmssd",
            Self::Steps => "steps",
            Self::ActiveEnergy => "active_energy",
            Self::Workout => "workout",
            Self::BodyMass => "body_mass",
            Self::Spo2 => "spo2",
        }
    }

    /// Parses the wire form; unknown metrics are rejected at the edge.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        let needle = value.trim();
        Self::ALL
            .iter()
            .copied()
            .find(|metric| metric.as_str() == needle)
    }

    /// Default unit used when a producer omits it.
    #[must_use]
    pub const fn canonical_unit(self) -> &'static str {
        match self {
            Self::SleepStageCore
            | Self::SleepStageDeep
            | Self::SleepStageRem
            | Self::SleepStageAwake => "h",
            Self::RestingHeartRate => "bpm",
            Self::HrvSdnn | Self::HrvRmssd => "ms",
            Self::Steps => "count",
            Self::ActiveEnergy => "kcal",
            Self::Workout => "min",
            Self::BodyMass => "kg",
            Self::Spo2 => "%",
        }
    }
}

/// One normalised biometric sample ready for persistence.
#[derive(Debug, Clone, PartialEq)]
pub struct BiometricSample {
    /// Producer-generated dedup key (HealthKit sample UUID or ring event id).
    pub client_event_id: String,
    /// When the measurement happened.
    pub recorded_at: DateTime<Utc>,
    /// Which signal this sample carries.
    pub metric_type: MetricType,
    /// Measured magnitude in `unit`.
    pub value: f64,
    /// Unit label; defaults to [`MetricType::canonical_unit`] at the edge.
    pub unit: String,
    /// Producing platform / device, e.g. `apple_healthkit` or `ring`.
    pub source: Option<String>,
}

impl BiometricSample {
    /// Validates one sample before it reaches SQL.
    ///
    /// Returns a human-readable reason the edge can put in an RFC 7807
    /// `detail` (Doc 07 §3.1-2).
    pub fn validate(&self) -> Result<(), String> {
        let event_id = self.client_event_id.trim();
        if event_id.is_empty() {
            return Err("client_event_id is required".to_owned());
        }
        if event_id.len() > MAX_EVENT_ID_LEN {
            return Err(format!(
                "client_event_id must be at most {MAX_EVENT_ID_LEN} characters"
            ));
        }
        if !self.value.is_finite() {
            return Err(format!(
                "metric {} requires a finite numeric value",
                self.metric_type.as_str()
            ));
        }
        if self.value < 0.0 {
            return Err(format!(
                "metric {} cannot be negative",
                self.metric_type.as_str()
            ));
        }
        if self.metric_type == MetricType::Spo2 && self.value > 100.0 {
            return Err("spo2 must be a percentage between 0 and 100".to_owned());
        }
        if self.unit.trim().is_empty() {
            return Err("unit must not be blank (omit it to use the canonical unit)".to_owned());
        }
        Ok(())
    }
}
