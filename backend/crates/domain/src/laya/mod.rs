//! Pure Laya calibration domain rules and types (TASK-405, Doc 04 §2.1(4-5)).

use serde::{Deserialize, Serialize};
use uuid::Uuid;

/// Doc 04 §2.1(5): weekly local CPU calibration unlocks once 150
/// user-confirmed rows exist.
pub const CALIBRATION_MIN_CONFIRMED_ROWS: i64 = 150;

/// Upper bound on confirmed rows sent to a single training call.
pub const CALIBRATION_MAX_ROWS: i64 = 5_000;

/// One labeled feedback row ready for local fine-tuning.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct CalibrationSample {
    /// `laya_feedback_samples.id`.
    pub id: Uuid,
    /// One of the five typed schema names.
    pub schema_name: String,
    /// Original state payload (JSONB).
    pub state_json: serde_json::Value,
    /// What System 1 guessed before the user's tap.
    pub predicted_label: Option<String>,
    /// What the user confirmed (only confirmed rows are trainable).
    pub confirmed_label: Option<String>,
}

/// Smoke-classification outcome reported before a checkpoint is promoted.
#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
pub struct SmokeReport {
    /// True only when every smoke decision parsed and the gate passed.
    #[serde(default)]
    pub passed: bool,
    /// Number of held-out rows classified.
    #[serde(default)]
    pub checked: u32,
}

/// Result of one local `agent.fit` / `agent.calibrate` run.
#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
pub struct TrainingOutcome {
    /// True when the calibrated checkpoint was atomically promoted.
    #[serde(default)]
    pub promoted: bool,
    /// Version id of the checkpoint now being served.
    #[serde(default)]
    pub checkpoint_version: Option<String>,
    /// Why promotion was declined (insufficient rows, smoke failure, ...).
    #[serde(default)]
    pub reason: Option<String>,
    /// Raw `agent.fit` report (n_fit, n_calibrate, kept, serving, ...).
    #[serde(default)]
    pub report: serde_json::Value,
    /// Smoke-classification report.
    #[serde(default)]
    pub smoke: SmokeReport,
}

/// True when enough confirmed rows exist to run the weekly calibration.
#[must_use]
pub const fn is_calibration_ready(confirmed_rows: i64) -> bool {
    confirmed_rows >= CALIBRATION_MIN_CONFIRMED_ROWS
}

/// Typed Laya calibration failures (Doc 06 §2.3: no panics).
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum LayaCalibrationError {
    /// Transport / non-success response from the Laya service.
    #[error("laya calibration transport failure: {0}")]
    Transport(String),
    /// The local training call exceeded its budget.
    #[error("laya calibration timed out")]
    Timeout,
    /// Calibration circuit breaker is open.
    #[error("laya calibration circuit breaker is open")]
    CircuitOpen,
    /// Malformed training response body.
    #[error("laya calibration returned an invalid response: {0}")]
    InvalidResponse(String),
    /// Persistence failure on `laya_feedback_samples`.
    #[error("laya calibration store failure: {0}")]
    Store(String),
}
