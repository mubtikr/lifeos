//! Local embedding worker client: `POST {laya-service}/v1/embed` with the
//! shared `x-api-key`, timeout and circuit breaker (same discipline as
//! [`crate::laya::LayaClient`]).

use std::time::Duration;

use async_trait::async_trait;
use lifeos_application::memory::ports::Embedder;
use lifeos_domain::memory::MemoryError;
use reqwest::Client;
use serde::{Deserialize, Serialize};

use crate::laya::circuit_breaker::{BreakerConfig, CircuitBreaker};

/// Embedder client settings.
#[derive(Debug, Clone)]
pub struct EmbedderClientConfig {
    /// Base URL of laya-service.
    pub base_url: String,
    /// Shared service key.
    pub api_key: String,
    /// Per-request timeout.
    pub timeout: Duration,
    /// Circuit breaker tuning.
    pub breaker: BreakerConfig,
}

#[derive(Serialize)]
struct EmbedRequest<'a> {
    inputs: &'a [String],
}

#[derive(Deserialize)]
struct EmbedResponse {
    embeddings: Vec<Vec<f32>>,
}

/// HTTP client over the laya-service ONNX embedding endpoint.
pub struct HttpEmbedder {
    http: Client,
    base_url: String,
    api_key: String,
    breaker: CircuitBreaker,
}

impl HttpEmbedder {
    /// Builds the client (timeout + connect budget + breaker).
    ///
    /// # Errors
    ///
    /// [`MemoryError::Embedder`] when the HTTP client cannot be constructed.
    pub fn new(config: EmbedderClientConfig) -> Result<Self, MemoryError> {
        let http = Client::builder()
            .timeout(config.timeout)
            .connect_timeout(config.timeout / 2)
            .build()
            .map_err(|error| MemoryError::Embedder(error.to_string()))?;
        Ok(Self {
            http,
            base_url: config.base_url.trim_end_matches('/').to_owned(),
            api_key: config.api_key,
            breaker: CircuitBreaker::new(config.breaker),
        })
    }
}

#[async_trait]
impl Embedder for HttpEmbedder {
    async fn embed(&self, texts: &[String]) -> Result<Vec<Vec<f32>>, MemoryError> {
        if texts.is_empty() {
            return Ok(Vec::new());
        }
        self.breaker
            .allow()
            .await
            .map_err(|_| MemoryError::Embedder("embedding circuit is open".to_owned()))?;
        let result = self.post_embed(texts).await;
        self.breaker.record(result.is_ok()).await;
        result
    }
}

impl HttpEmbedder {
    async fn post_embed(&self, texts: &[String]) -> Result<Vec<Vec<f32>>, MemoryError> {
        let response = self
            .http
            .post(format!("{}/v1/embed", self.base_url))
            .header("x-api-key", &self.api_key)
            .json(&EmbedRequest { inputs: texts })
            .send()
            .await
            .map_err(|error| MemoryError::Embedder(error.to_string()))?;
        if !response.status().is_success() {
            return Err(MemoryError::Embedder(format!(
                "embedding worker returned {}",
                response.status()
            )));
        }
        let body: EmbedResponse = response
            .json()
            .await
            .map_err(|error| MemoryError::Embedder(error.to_string()))?;
        if body.embeddings.len() != texts.len() {
            return Err(MemoryError::Embedder(format!(
                "embedding worker returned {} vectors for {} inputs",
                body.embeddings.len(),
                texts.len()
            )));
        }
        Ok(body.embeddings)
    }
}
