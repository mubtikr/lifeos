//! Pluggable web search (Doc 03 External Integrations §3, Doc 04 §3.3):
//! Brave Search API is the default when `BRAVE_SEARCH_API_KEY` is set,
//! with a zero-cost self-hosted SearXNG fallback.
//!
//! Both providers only ever receive PII-stripped queries (the domain gate
//! runs before this port is called). Every request has explicit timeouts and
//! a circuit breaker (Doc 06 §2.3-6).

pub mod brave;
pub mod searxng;

use std::sync::Arc;

use async_trait::async_trait;
use lifeos_application::knowledge::ports::{SearchHit, SearchOutcome, SearchProvider};
use lifeos_domain::knowledge::KnowledgeError;

use super::config::KnowledgeSettings;
use brave::BraveSearchProvider;
use searxng::SearxngSearchProvider;

/// Brave-first router that falls back to SearXNG when Brave is absent or
/// fails (Doc 04 §3.3 "Brave Search API … SearXNG Docker fallback").
pub struct SearchRouter {
    primary: Option<Arc<dyn SearchProvider>>,
    fallback: Option<Arc<dyn SearchProvider>>,
}

impl SearchRouter {
    /// Builds a router from optional primary/fallback providers.
    #[must_use]
    pub fn new(
        primary: Option<Arc<dyn SearchProvider>>,
        fallback: Option<Arc<dyn SearchProvider>>,
    ) -> Self {
        Self { primary, fallback }
    }
}

#[async_trait]
impl SearchProvider for SearchRouter {
    async fn search(&self, query: &str) -> Result<Vec<SearchHit>, KnowledgeError> {
        self.search_with_status(query)
            .await
            .map(|outcome| outcome.hits)
    }

    async fn search_with_status(&self, query: &str) -> Result<SearchOutcome, KnowledgeError> {
        let mut last_error: Option<KnowledgeError> = None;
        let mut primary_failed = false;
        if let Some(primary) = &self.primary {
            match primary.search_with_status(query).await {
                Ok(outcome) => return Ok(outcome),
                Err(error) => {
                    tracing::warn!(%error, "primary search provider failed; falling back");
                    primary_failed = true;
                    last_error = Some(error);
                }
            }
        }
        if let Some(fallback) = &self.fallback {
            match fallback.search_with_status(query).await {
                Ok(outcome) => {
                    return Ok(SearchOutcome {
                        hits: outcome.hits,
                        degraded: outcome.degraded || primary_failed,
                    });
                }
                Err(error) => last_error = Some(error),
            }
        }
        Err(last_error.unwrap_or_else(|| {
            KnowledgeError::SearchUnavailable("no web search provider is configured".to_owned())
        }))
    }
}

/// Builds the configured search provider chain from env settings.
pub fn build_search_provider(
    settings: &KnowledgeSettings,
) -> Result<Arc<dyn SearchProvider>, KnowledgeError> {
    let primary = match &settings.brave_api_key {
        Some(key) => Some(Arc::new(BraveSearchProvider::new(
            key.clone(),
            settings.search_timeout,
        )?) as Arc<dyn SearchProvider>),
        None => None,
    };
    let fallback = match &settings.searxng_base_url {
        Some(base_url) => Some(Arc::new(SearxngSearchProvider::new(
            base_url.clone(),
            settings.search_timeout,
        )?) as Arc<dyn SearchProvider>),
        None => None,
    };
    if primary.is_none() && fallback.is_none() {
        tracing::info!(
            "BRAVE_SEARCH_API_KEY and SEARXNG_BASE_URL are unset; Tier 3/4 web research is unavailable"
        );
    }
    Ok(Arc::new(SearchRouter::new(primary, fallback)))
}

/// Shared error classification for provider HTTP failures (never leaks keys).
pub(crate) fn unavailable(source: &str, error: impl std::fmt::Display) -> KnowledgeError {
    KnowledgeError::SearchUnavailable(format!("{source}: {error}"))
}

/// Maps a JSON result array's items through a title/url/snippet closure.
pub(crate) fn parse_results(
    value: Option<&serde_json::Value>,
    snippet_key: &str,
) -> Vec<SearchHit> {
    value
        .and_then(serde_json::Value::as_array)
        .map(|items| {
            items
                .iter()
                .filter_map(|item| {
                    let title = item.get("title")?.as_str()?.trim();
                    let url = item.get("url")?.as_str()?.trim();
                    if title.is_empty() || url.is_empty() {
                        return None;
                    }
                    Some(SearchHit {
                        title: title.to_owned(),
                        url: url.to_owned(),
                        snippet: item
                            .get(snippet_key)
                            .and_then(serde_json::Value::as_str)
                            .unwrap_or_default()
                            .trim()
                            .to_owned(),
                    })
                })
                .take(5)
                .collect()
        })
        .unwrap_or_default()
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use async_trait::async_trait;

    use super::*;

    struct StubProvider {
        hits: Vec<SearchHit>,
        fail: bool,
    }

    #[async_trait]
    impl SearchProvider for StubProvider {
        async fn search(&self, _query: &str) -> Result<Vec<SearchHit>, KnowledgeError> {
            if self.fail {
                return Err(KnowledgeError::SearchUnavailable("stub down".to_owned()));
            }
            Ok(self.hits.clone())
        }
    }

    fn hit(title: &str) -> SearchHit {
        SearchHit {
            title: title.to_owned(),
            url: format!("https://example.com/{title}"),
            snippet: String::new(),
        }
    }

    #[tokio::test]
    async fn brave_results_win_and_failed_brave_falls_back_to_searxng() {
        let brave_ok: Arc<dyn SearchProvider> = Arc::new(StubProvider {
            hits: vec![hit("brave")],
            fail: false,
        });
        let searxng: Arc<dyn SearchProvider> = Arc::new(StubProvider {
            hits: vec![hit("searxng")],
            fail: false,
        });
        let router = SearchRouter::new(Some(Arc::clone(&brave_ok)), Some(Arc::clone(&searxng)));
        assert_eq!(router.search("q").await.unwrap()[0].title, "brave");
        assert!(!router.search_with_status("q").await.unwrap().degraded);

        let brave_down: Arc<dyn SearchProvider> = Arc::new(StubProvider {
            hits: Vec::new(),
            fail: true,
        });
        let router = SearchRouter::new(Some(brave_down), Some(searxng));
        assert_eq!(router.search("q").await.unwrap()[0].title, "searxng");
        let degraded = router.search_with_status("q").await.unwrap();
        assert_eq!(degraded.hits[0].title, "searxng");
        assert!(
            degraded.degraded,
            "fallback success after primary failure is reported as degraded"
        );
    }

    #[tokio::test]
    async fn missing_providers_return_typed_unavailable() {
        let router = SearchRouter::new(None, None);
        assert!(matches!(
            router.search("q").await,
            Err(KnowledgeError::SearchUnavailable(_))
        ));
    }

    #[tokio::test]
    async fn failed_brave_and_failed_searxng_return_typed_unavailable() {
        let brave_down: Arc<dyn SearchProvider> = Arc::new(StubProvider {
            hits: Vec::new(),
            fail: true,
        });
        let searxng_down: Arc<dyn SearchProvider> = Arc::new(StubProvider {
            hits: Vec::new(),
            fail: true,
        });
        let router = SearchRouter::new(Some(brave_down), Some(searxng_down));
        assert!(matches!(
            router.search("q").await,
            Err(KnowledgeError::SearchUnavailable(_))
        ));
    }

    #[tokio::test]
    async fn searxng_alone_serves_results_and_empty_results_stay_typed() {
        let searxng: Arc<dyn SearchProvider> = Arc::new(StubProvider {
            hits: vec![hit("searxng")],
            fail: false,
        });
        let router = SearchRouter::new(None, Some(searxng));
        assert_eq!(router.search("q").await.unwrap()[0].title, "searxng");

        let no_hits: Arc<dyn SearchProvider> = Arc::new(StubProvider {
            hits: Vec::new(),
            fail: false,
        });
        let router = SearchRouter::new(None, Some(no_hits));
        assert!(router.search("q").await.unwrap().is_empty());
    }

    #[test]
    fn parse_results_extracts_brave_and_searxng_shapes_and_skips_blank() {
        let brave = serde_json::json!({
            "web": {"results": [
                {"title": "Free Pricing Guide", "url": "https://example.com/pricing", "description": "Free guide"},
                {"title": " ", "url": "https://example.com/blank", "description": "skip"}
            ]}
        });
        let hits = parse_results(brave.pointer("/web/results"), "description");
        assert_eq!(hits.len(), 1);
        assert_eq!(hits[0].snippet, "Free guide");

        let searxng = serde_json::json!({"results": [
            {"title": "Course", "url": "https://example.com/course", "content": "Free content"}
        ]});
        assert_eq!(
            parse_results(searxng.get("results"), "content")[0].snippet,
            "Free content"
        );
    }
}
