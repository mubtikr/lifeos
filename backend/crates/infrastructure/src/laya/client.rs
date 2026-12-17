//! Laya client: `X-API-Key`, 500 ms timeout, circuit breaker.

use std::time::Duration;

use async_trait::async_trait;
use lifeos_application::laya::calibration::LayaTrainer;
use lifeos_application::laya::{LayaClassifier, LayaDecision, LayaError, LayaSchema};
use lifeos_domain::laya::{CalibrationSample, LayaCalibrationError, TrainingOutcome};
use reqwest::Client;

use super::{
    circuit_breaker::{BreakerConfig, CircuitBreaker},
    types::{
        ClassifyPayload, FinanceTriageState, ListingSanitizerState, NotificationUrgencyState,
        ScreenTelemetryState, TrainPayload, TrainRow, UtteranceGatekeeperState,
    },
};

/// Doc 08 §TASK-201 hot-path budget.
pub const LAYA_TIMEOUT: Duration = Duration::from_millis(500);
/// Weekly calibration is a local CPU batch (~34s per run, $0 GPU), not a
/// hot-path call: generous total/connect budgets (TASK-405).
pub const LAYA_TRAIN_TIMEOUT: Duration = Duration::from_secs(120);
/// Connect budget for the weekly training call.
pub const LAYA_TRAIN_CONNECT_TIMEOUT: Duration = Duration::from_secs(10);

fn train_breaker_error(error: LayaError) -> LayaCalibrationError {
    match error {
        LayaError::CircuitOpen => LayaCalibrationError::CircuitOpen,
        other => LayaCalibrationError::Transport(other.to_string()),
    }
}

/// Client settings (`LAYA_SERVICE_URL` / `LAYA_API_KEY` in deployment).
#[derive(Debug, Clone)]
pub struct LayaClientConfig {
    pub base_url: String,
    pub api_key: String,
    pub timeout: Duration,
    pub breaker: BreakerConfig,
}

/// Typed client over `POST /v1/classify` and `POST /v1/train`.
pub struct LayaClient {
    http: Client,
    train_http: Client,
    base_url: String,
    api_key: String,
    breaker: CircuitBreaker,
    train_breaker: CircuitBreaker,
}

impl LayaClient {
    /// Builds the client (500 ms hot path, 250 ms connect; weekly training
    /// keeps its own 120s budget and breaker) and breaker.
    pub fn new(config: LayaClientConfig) -> Result<Self, LayaError> {
        let http = Client::builder()
            .timeout(config.timeout)
            .connect_timeout(config.timeout / 2)
            .build()
            .map_err(|error| LayaError::Transport(error.to_string()))?;
        let train_http = Client::builder()
            .timeout(LAYA_TRAIN_TIMEOUT)
            .connect_timeout(LAYA_TRAIN_CONNECT_TIMEOUT)
            .build()
            .map_err(|error| LayaError::Transport(error.to_string()))?;
        Ok(Self {
            http,
            train_http,
            base_url: config.base_url.trim_end_matches('/').to_owned(),
            api_key: config.api_key,
            breaker: CircuitBreaker::new(config.breaker.clone()),
            train_breaker: CircuitBreaker::new(config.breaker),
        })
    }

    pub async fn classify_finance_triage(
        &self,
        state: &FinanceTriageState,
    ) -> Result<LayaDecision, LayaError> {
        self.classify_state(
            LayaSchema::FinanceTriage,
            state,
            &state.category_candidates,
            &state.asset_candidates,
        )
        .await
    }

    pub async fn classify_screen_telemetry(
        &self,
        state: &ScreenTelemetryState,
    ) -> Result<LayaDecision, LayaError> {
        self.classify_state(LayaSchema::ScreenTelemetry, state, &[], &[])
            .await
    }

    pub async fn classify_notification_urgency(
        &self,
        state: &NotificationUrgencyState,
    ) -> Result<LayaDecision, LayaError> {
        self.classify_state(LayaSchema::NotificationUrgency, state, &[], &[])
            .await
    }

    pub async fn classify_listing_sanitizer(
        &self,
        state: &ListingSanitizerState,
    ) -> Result<LayaDecision, LayaError> {
        self.classify_state(LayaSchema::ListingSanitizer, state, &[], &[])
            .await
    }

    pub async fn classify_utterance_gatekeeper(
        &self,
        state: &UtteranceGatekeeperState,
    ) -> Result<LayaDecision, LayaError> {
        self.classify_state(LayaSchema::UtteranceGatekeeper, state, &[], &[])
            .await
    }

    async fn classify_state<T: serde::Serialize + Sync>(
        &self,
        schema: LayaSchema,
        state: &T,
        candidates: &[String],
        assets: &[String],
    ) -> Result<LayaDecision, LayaError> {
        let body = ClassifyPayload {
            schema_name: schema.as_str(),
            state: serde_json::to_value(state)
                .map_err(|error| LayaError::InvalidResponse(error.to_string()))?,
            category_candidates: candidates,
            asset_candidates: assets,
        };
        self.breaker.allow().await?;
        let response = self
            .http
            .post(format!("{}/v1/classify", self.base_url))
            .header("x-api-key", &self.api_key)
            .json(&body)
            .send()
            .await;
        let decision = match response {
            Err(error) if error.is_timeout() => Err(LayaError::Timeout),
            Err(error) => Err(LayaError::Transport(error.to_string())),
            Ok(response) if !response.status().is_success() => Err(LayaError::Transport(format!(
                "laya returned {}",
                response.status()
            ))),
            Ok(response) => response
                .json::<LayaDecision>()
                .await
                .map_err(|error| LayaError::InvalidResponse(error.to_string())),
        };
        self.breaker.record(decision.is_ok()).await;
        decision
    }

    /// Triggers one weekly local fine-tuning + conformal calibration pass
    /// (`POST /v1/train`, TASK-405 AC1). The response reports whether the
    /// calibrated checkpoint was atomically promoted after the smoke gate.
    pub async fn train(
        &self,
        samples: &[CalibrationSample],
    ) -> Result<TrainingOutcome, LayaCalibrationError> {
        let rows: Vec<TrainRow<'_>> = samples
            .iter()
            .map(|sample| TrainRow {
                schema_name: sample.schema_name.as_str(),
                state_json: &sample.state_json,
                predicted_label: sample.predicted_label.as_deref(),
                confirmed_label: sample.confirmed_label.as_deref(),
            })
            .collect();
        let body = TrainPayload { rows };
        self.train_breaker
            .allow()
            .await
            .map_err(train_breaker_error)?;
        let response = self
            .train_http
            .post(format!("{}/v1/train", self.base_url))
            .header("x-api-key", &self.api_key)
            .json(&body)
            .send()
            .await;
        let outcome = match response {
            Err(error) if error.is_timeout() => Err(LayaCalibrationError::Timeout),
            Err(error) => Err(LayaCalibrationError::Transport(error.to_string())),
            Ok(response) if !response.status().is_success() => {
                Err(LayaCalibrationError::Transport(format!(
                    "laya /v1/train returned {}",
                    response.status()
                )))
            }
            Ok(response) => response
                .json::<TrainingOutcome>()
                .await
                .map_err(|error| LayaCalibrationError::InvalidResponse(error.to_string())),
        };
        self.train_breaker.record(outcome.is_ok()).await;
        outcome
    }
}

#[async_trait]
impl LayaClassifier for LayaClient {
    async fn classify(
        &self,
        schema: LayaSchema,
        state: &serde_json::Value,
    ) -> Result<LayaDecision, LayaError> {
        self.classify_state(schema, state, &[], &[]).await
    }
}

#[async_trait]
impl LayaTrainer for LayaClient {
    async fn train(
        &self,
        samples: &[CalibrationSample],
    ) -> Result<TrainingOutcome, LayaCalibrationError> {
        LayaClient::train(self, samples).await
    }
}
