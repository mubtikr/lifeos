//! Laya client: `X-API-Key`, 500 ms timeout, circuit breaker.

use std::time::Duration;

use async_trait::async_trait;
use lifeos_application::laya::{LayaClassifier, LayaDecision, LayaError, LayaSchema};
use reqwest::Client;

use super::{
    circuit_breaker::{BreakerConfig, CircuitBreaker},
    types::{
        ClassifyPayload, FinanceTriageState, ListingSanitizerState, NotificationUrgencyState,
        ScreenTelemetryState, UtteranceGatekeeperState,
    },
};

/// Doc 08 §TASK-201 hot-path budget.
pub const LAYA_TIMEOUT: Duration = Duration::from_millis(500);

/// Client settings (`LAYA_SERVICE_URL` / `LAYA_API_KEY` in deployment).
#[derive(Debug, Clone)]
pub struct LayaClientConfig {
    /// Service base URL.
    pub base_url: String,
    /// Shared API key.
    pub api_key: String,
    /// Per-call timeout.
    pub timeout: Duration,
    /// Breaker tuning.
    pub breaker: BreakerConfig,
}

/// Typed client over `POST /v1/classify`.
pub struct LayaClient {
    http: Client,
    base_url: String,
    api_key: String,
    breaker: CircuitBreaker,
}

impl LayaClient {
    /// Builds the client (500 ms total, 250 ms connect) and breaker.
    pub fn new(config: LayaClientConfig) -> Result<Self, LayaError> {
        let http = Client::builder()
            .timeout(config.timeout)
            .connect_timeout(config.timeout / 2)
            .build()
            .map_err(|error| LayaError::Transport(error.to_string()))?;
        Ok(Self {
            http,
            base_url: config.base_url.trim_end_matches('/').to_owned(),
            api_key: config.api_key,
            breaker: CircuitBreaker::new(config.breaker),
        })
    }

    /// Schema #1 — finance triage + asset linkage.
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

    /// Schema #2 — macOS screen telemetry.
    pub async fn classify_screen_telemetry(
        &self,
        state: &ScreenTelemetryState,
    ) -> Result<LayaDecision, LayaError> {
        self.classify_state(LayaSchema::ScreenTelemetry, state, &[], &[])
            .await
    }

    /// Schema #3 — notification / health urgency.
    pub async fn classify_notification_urgency(
        &self,
        state: &NotificationUrgencyState,
    ) -> Result<LayaDecision, LayaError> {
        self.classify_state(LayaSchema::NotificationUrgency, state, &[], &[])
            .await
    }

    /// Schema #4 — Egyptian market listing sanitizer.
    pub async fn classify_listing_sanitizer(
        &self,
        state: &ListingSanitizerState,
    ) -> Result<LayaDecision, LayaError> {
        self.classify_state(LayaSchema::ListingSanitizer, state, &[], &[])
            .await
    }

    /// Schema #5 — ambient utterance gatekeeper.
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
