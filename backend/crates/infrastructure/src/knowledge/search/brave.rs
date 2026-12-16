//! Brave Search API provider — the default structural-ZDR search backend
//! (Doc 03 External Integrations §3).

use std::time::Duration;

use async_trait::async_trait;
use lifeos_application::knowledge::ports::{SearchHit, SearchProvider};
use lifeos_domain::knowledge::KnowledgeError;

use crate::laya::circuit_breaker::{BreakerConfig, CircuitBreaker};

use super::{parse_results, unavailable};

/// Default Brave endpoint (overridable in tests via `with_base_url`).
pub const DEFAULT_BRAVE_BASE_URL: &str = "https://api.search.brave.com";

/// Brave Search API adapter over `reqwest` with timeout + circuit breaker.
pub struct BraveSearchProvider {
    api_key: String,
    base_url: String,
    timeout: Duration,
    breaker: CircuitBreaker,
}

impl BraveSearchProvider {
    /// Builds the provider against the default Brave endpoint.
    pub fn new(api_key: String, timeout: Duration) -> Result<Self, KnowledgeError> {
        Ok(Self {
            api_key,
            base_url: DEFAULT_BRAVE_BASE_URL.to_owned(),
            timeout,
            breaker: CircuitBreaker::new(BreakerConfig::default()),
        })
    }

    /// Overrides the endpoint (tests point this at a local stub server).
    #[must_use]
    pub fn with_base_url(mut self, base_url: String) -> Self {
        self.base_url = base_url;
        self
    }
}

#[async_trait]
impl SearchProvider for BraveSearchProvider {
    async fn search(&self, query: &str) -> Result<Vec<SearchHit>, KnowledgeError> {
        self.breaker
            .allow()
            .await
            .map_err(|_| unavailable("brave", "circuit open"))?;
        let client = reqwest::Client::builder()
            .timeout(self.timeout)
            .connect_timeout(self.timeout / 2)
            .build()
            .map_err(KnowledgeError::store)?;
        let url = format!("{}/res/v1/web/search", self.base_url.trim_end_matches('/'));
        let response = client
            .get(url)
            .query(&[("q", query), ("count", "5")])
            .header("X-Subscription-Token", &self.api_key)
            .header("Accept", "application/json")
            .send()
            .await;
        let response = match response {
            Ok(response) => response,
            Err(error) => {
                self.breaker.record(false).await;
                return Err(unavailable("brave", error));
            }
        };
        if !response.status().is_success() {
            self.breaker.record(false).await;
            return Err(unavailable(
                "brave",
                format!("HTTP {}", response.status().as_u16()),
            ));
        }
        let body: serde_json::Value = match response.json().await {
            Ok(body) => body,
            Err(error) => {
                self.breaker.record(false).await;
                return Err(unavailable("brave", error));
            }
        };
        self.breaker.record(true).await;
        Ok(parse_results(body.pointer("/web/results"), "description"))
    }
}
