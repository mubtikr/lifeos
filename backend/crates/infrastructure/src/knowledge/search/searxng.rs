//! Self-hosted SearXNG provider — the $0 fallback search backend
//! (Doc 03 External Integrations §3, Doc 04 §3.3).

use std::time::Duration;

use async_trait::async_trait;
use lifeos_application::knowledge::ports::{SearchHit, SearchProvider};
use lifeos_domain::knowledge::KnowledgeError;

use crate::laya::circuit_breaker::{BreakerConfig, CircuitBreaker};

use super::{parse_results, unavailable};

/// SearXNG JSON API adapter over `reqwest` with timeout + circuit breaker.
pub struct SearxngSearchProvider {
    base_url: String,
    timeout: Duration,
    breaker: CircuitBreaker,
}

impl SearxngSearchProvider {
    /// Builds the provider against the configured self-hosted SearXNG base.
    pub fn new(base_url: String, timeout: Duration) -> Result<Self, KnowledgeError> {
        Ok(Self {
            base_url,
            timeout,
            breaker: CircuitBreaker::new(BreakerConfig::default()),
        })
    }
}

#[async_trait]
impl SearchProvider for SearxngSearchProvider {
    async fn search(&self, query: &str) -> Result<Vec<SearchHit>, KnowledgeError> {
        self.breaker
            .allow()
            .await
            .map_err(|_| unavailable("searxng", "circuit open"))?;
        let client = reqwest::Client::builder()
            .timeout(self.timeout)
            .connect_timeout(self.timeout / 2)
            .build()
            .map_err(KnowledgeError::store)?;
        let url = format!("{}/search", self.base_url.trim_end_matches('/'));
        let response = client
            .get(url)
            .query(&[("q", query), ("format", "json")])
            .header("Accept", "application/json")
            .send()
            .await;
        let response = match response {
            Ok(response) => response,
            Err(error) => {
                self.breaker.record(false).await;
                return Err(unavailable("searxng", error));
            }
        };
        if !response.status().is_success() {
            self.breaker.record(false).await;
            return Err(unavailable(
                "searxng",
                format!("HTTP {}", response.status().as_u16()),
            ));
        }
        let body: serde_json::Value = match response.json().await {
            Ok(body) => body,
            Err(error) => {
                self.breaker.record(false).await;
                return Err(unavailable("searxng", error));
            }
        };
        self.breaker.record(true).await;
        Ok(parse_results(body.get("results"), "content"))
    }
}
