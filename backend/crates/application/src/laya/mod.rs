//! Laya System 1 ports + Days 1–14 cold-start gate (TASK-201, Doc 04 §2).

use std::collections::BTreeMap;

use async_trait::async_trait;
use serde::{Deserialize, Serialize};

/// The five typed Laya decision schemas (Doc 04 §2.2).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum LayaSchema {
    /// #1 Finance triage + asset linkage.
    FinanceTriage,
    /// #2 macOS screen telemetry.
    ScreenTelemetry,
    /// #3 Notification / health urgency.
    NotificationUrgency,
    /// #4 Egyptian market listing sanitizer.
    ListingSanitizer,
    /// #5 Ambient utterance gatekeeper.
    UtteranceGatekeeper,
}

impl LayaSchema {
    /// Canonical `laya_feedback_samples.schema_name`.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::FinanceTriage => "finance_triage",
            Self::ScreenTelemetry => "screen_telemetry",
            Self::NotificationUrgency => "notification_urgency",
            Self::ListingSanitizer => "listing_sanitizer",
            Self::UtteranceGatekeeper => "utterance_gatekeeper",
        }
    }
}

/// Conformal route: the only automation gate consumers may read (Doc 04 line 26).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum LayaRoute {
    /// Single-label calibrated set: execute silently.
    Auto,
    /// Abstained or ambiguous set: 1-tap review.
    #[default]
    Review,
}

/// One typed decision: per-kind answers plus the conformal route.
#[derive(Debug, Clone, Default, Serialize, Deserialize)]
pub struct LayaDecision {
    /// Choice heads.
    #[serde(default)]
    pub choice: BTreeMap<String, String>,
    /// Yes/no heads.
    #[serde(default)]
    pub noul: BTreeMap<String, bool>,
    /// Ordinal heads.
    #[serde(default)]
    pub score: BTreeMap<String, i8>,
    /// Conformal route.
    #[serde(default)]
    pub route: LayaRoute,
    /// Per-head calibrated prediction sets.
    #[serde(default)]
    pub prediction_set: BTreeMap<String, Vec<String>>,
}

/// Typed Laya failures (Doc 06 §2.3).
#[derive(Debug, thiserror::Error)]
pub enum LayaError {
    /// Transport / non-success response.
    #[error("laya transport failure: {0}")]
    Transport(String),
    /// 500 ms budget exceeded.
    #[error("laya classification timed out")]
    Timeout,
    /// Breaker is open.
    #[error("laya circuit breaker is open")]
    CircuitOpen,
    /// Malformed decision body.
    #[error("laya returned an invalid decision: {0}")]
    InvalidResponse(String),
    /// Feedback store failure.
    #[error("laya feedback store failure: {0}")]
    Store(String),
}

/// Classifies one state through the local Laya service.
#[async_trait]
pub trait LayaClassifier: Send + Sync {
    /// Runs a batch-size-1 classification.
    async fn classify(
        &self,
        schema: LayaSchema,
        state: &serde_json::Value,
    ) -> Result<LayaDecision, LayaError>;
}
