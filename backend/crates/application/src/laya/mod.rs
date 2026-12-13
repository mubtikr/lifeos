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

/// Reads/appends personal calibration rows in `laya_feedback_samples`.
#[async_trait]
pub trait FeedbackStore: Send + Sync {
    /// Counts this user's confirmed rows.
    async fn count_samples(&self, user_id: &str) -> Result<i64, LayaError>;

    /// Persists one labeled confirmation row.
    async fn record_confirmation(
        &self,
        user_id: &str,
        schema: LayaSchema,
        state: &serde_json::Value,
        predicted_label: Option<&str>,
        confirmed_label: Option<&str>,
    ) -> Result<(), LayaError>;
}

/// Doc 04 line 30: calibration unlocks `auto` after 150 confirmed samples.
pub const COLD_START_THRESHOLD: i64 = 150;

/// Forces `review` per user until the cold-start threshold is met.
pub struct ColdStartRoutingService<C, F> {
    classifier: C,
    feedback: F,
}

impl<C: LayaClassifier, F: FeedbackStore> ColdStartRoutingService<C, F> {
    /// Wraps a classifier with the feedback-backed gate.
    #[must_use]
    pub const fn new(classifier: C, feedback: F) -> Self {
        Self {
            classifier,
            feedback,
        }
    }

    /// Classifies `state`, overriding the service route during cold start.
    pub async fn decide(
        &self,
        user_id: &str,
        schema: LayaSchema,
        state: &serde_json::Value,
    ) -> Result<LayaDecision, LayaError> {
        let rows = self.feedback.count_samples(user_id).await?;
        let mut decision = self.classifier.classify(schema, state).await?;
        if rows < COLD_START_THRESHOLD {
            decision.route = LayaRoute::Review;
        }
        Ok(decision)
    }

    /// Appends the user's confirmation to `laya_feedback_samples`.
    pub async fn record_confirmation(
        &self,
        user_id: &str,
        schema: LayaSchema,
        state: &serde_json::Value,
        predicted_label: Option<&str>,
        confirmed_label: Option<&str>,
    ) -> Result<(), LayaError> {
        self.feedback
            .record_confirmation(user_id, schema, state, predicted_label, confirmed_label)
            .await
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::sync::{Arc, Mutex};

    use async_trait::async_trait;
    use serde_json::json;

    use super::{
        ColdStartRoutingService, FeedbackStore, LayaClassifier, LayaDecision, LayaError, LayaRoute,
        LayaSchema, COLD_START_THRESHOLD,
    };

    struct Auto;

    #[async_trait]
    impl LayaClassifier for Auto {
        async fn classify(
            &self,
            _schema: LayaSchema,
            _state: &serde_json::Value,
        ) -> Result<LayaDecision, LayaError> {
            Ok(LayaDecision {
                route: LayaRoute::Auto,
                ..LayaDecision::default()
            })
        }
    }

    #[derive(Clone, Default)]
    struct Rows(Arc<Mutex<std::collections::BTreeMap<String, i64>>>);

    impl Rows {
        fn with(user: &str, count: i64) -> Self {
            let rows = Self::default();
            rows.0.lock().unwrap().insert(user.to_owned(), count);
            rows
        }
    }

    #[async_trait]
    impl FeedbackStore for Rows {
        async fn count_samples(&self, user_id: &str) -> Result<i64, LayaError> {
            Ok(self.0.lock().unwrap().get(user_id).copied().unwrap_or(0))
        }

        async fn record_confirmation(
            &self,
            user_id: &str,
            _schema: LayaSchema,
            _state: &serde_json::Value,
            _predicted: Option<&str>,
            _confirmed: Option<&str>,
        ) -> Result<(), LayaError> {
            *self
                .0
                .lock()
                .unwrap()
                .entry(user_id.to_owned())
                .or_insert(0) += 1;
            Ok(())
        }
    }

    #[tokio::test]
    async fn under_150_rows_forces_review_then_150_passes_through() {
        let rows = Rows::with("user-a", COLD_START_THRESHOLD - 1);
        let gate = ColdStartRoutingService::new(Auto, rows.clone());
        let state = json!({"merchant": "ZAYED COFFEE", "amount_egp": "450.00"});

        let review = gate
            .decide("user-a", LayaSchema::FinanceTriage, &state)
            .await
            .unwrap();
        assert_eq!(
            review.route,
            LayaRoute::Review,
            "cold start must force review"
        );

        gate.record_confirmation(
            "user-a",
            LayaSchema::FinanceTriage,
            &state,
            Some("lifestyle_want"),
            Some("essential_need"),
        )
        .await
        .unwrap();
        assert_eq!(
            rows.count_samples("user-a").await.unwrap(),
            COLD_START_THRESHOLD
        );

        let auto = gate
            .decide("user-a", LayaSchema::FinanceTriage, &state)
            .await
            .unwrap();
        assert_eq!(
            auto.route,
            LayaRoute::Auto,
            "at 150 rows the service route passes through"
        );
    }

    #[tokio::test]
    async fn cold_start_is_per_user() {
        let gate = ColdStartRoutingService::new(Auto, Rows::with("user-a", COLD_START_THRESHOLD));
        let decision = gate
            .decide("user-b", LayaSchema::FinanceTriage, &json!({}))
            .await
            .unwrap();
        assert_eq!(decision.route, LayaRoute::Review);
    }
}
