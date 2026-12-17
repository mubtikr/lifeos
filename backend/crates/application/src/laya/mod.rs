//! Laya System 1 ports, cold-start gate and feedback store (TASK-201, Doc 04 §2).

pub mod calibration;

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
    /// Single-label calibrated set.
    Auto,
    /// Abstained or ambiguous set.
    #[default]
    Review,
}

/// One typed decision.
#[derive(Debug, Clone, Default, Serialize, Deserialize)]
pub struct LayaDecision {
    #[serde(default)]
    pub choice: BTreeMap<String, String>,
    #[serde(default)]
    pub noul: BTreeMap<String, bool>,
    #[serde(default)]
    pub score: BTreeMap<String, i8>,
    #[serde(default)]
    pub route: LayaRoute,
    #[serde(default)]
    pub prediction_set: BTreeMap<String, Vec<String>>,
}

/// Typed Laya failures (Doc 06 §2.3: no panics).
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
    /// Counts this user's *confirmed* rows.
    async fn count_samples(&self, user_id: &str) -> Result<i64, LayaError>;

    /// Persists one labeled confirmation row.
    async fn record_confirmation(
        &self,
        user_id: &str,
        schema: LayaSchema,
        state: &serde_json::Value,
        predicted: Option<&str>,
        confirmed: Option<&str>,
    ) -> Result<(), LayaError>;
}

/// Doc 04 line 30: calibration unlocks `auto` after 150 confirmed samples.
pub const COLD_START_THRESHOLD: i64 = 150;

/// Forces `review` per user until the cold-start threshold is met (TASK-201 AC 2).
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
        predicted: Option<&str>,
        confirmed: Option<&str>,
    ) -> Result<(), LayaError> {
        self.feedback
            .record_confirmation(user_id, schema, state, predicted, confirmed)
            .await
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::{
        collections::BTreeMap,
        sync::{Arc, Mutex},
    };

    use async_trait::async_trait;
    use serde_json::json;

    use super::*;

    #[derive(Clone, Default)]
    struct Fake(Arc<Mutex<BTreeMap<String, i64>>>);

    #[async_trait]
    impl LayaClassifier for Fake {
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

    #[async_trait]
    impl FeedbackStore for Fake {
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
    async fn forces_review_per_user_until_150_confirmed_rows() {
        let fake = Fake::default();
        fake.0
            .lock()
            .unwrap()
            .insert("user-a".to_owned(), COLD_START_THRESHOLD - 1);
        let gate = ColdStartRoutingService::new(fake.clone(), fake.clone());
        let state = json!({"merchant": "ZAYED COFFEE"});

        let decide = |user: &'static str| {
            let gate = ColdStartRoutingService::new(fake.clone(), fake.clone());
            let state = state.clone();
            async move {
                gate.decide(user, LayaSchema::FinanceTriage, &state)
                    .await
                    .unwrap()
                    .route
            }
        };
        assert_eq!(
            decide("user-a").await,
            LayaRoute::Review,
            "cold start forces review"
        );
        assert_eq!(
            decide("user-b").await,
            LayaRoute::Review,
            "gate is per user"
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
            fake.count_samples("user-a").await.unwrap(),
            COLD_START_THRESHOLD
        );
        assert_eq!(
            decide("user-a").await,
            LayaRoute::Auto,
            "150 confirmed rows pass through"
        );
    }
}
