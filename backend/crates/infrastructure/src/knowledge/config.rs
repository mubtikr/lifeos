//! Environment-resolved settings for Module 5 background/web-search adapters
//! (Doc 03 Ext-Int §3; env slots reserved in `deploy/lifeos.env.example`).

use std::time::Duration;

use lifeos_domain::knowledge::KnowledgeError;

/// Default outbound web-search timeout.
pub const DEFAULT_SEARCH_TIMEOUT_MS: u64 = 5_000;
/// Default retry attempts for the catalog research apalis job.
pub const DEFAULT_CATALOG_RETRY_ATTEMPTS: u32 = 5;

/// Settings for the knowledge adapters (secrets are never printed).
#[derive(Clone)]
pub struct KnowledgeSettings {
    /// Brave Search API key (`BRAVE_SEARCH_API_KEY`); default provider.
    pub brave_api_key: Option<String>,
    /// Self-hosted SearXNG base URL (`SEARXNG_BASE_URL`); $0 fallback.
    pub searxng_base_url: Option<String>,
    /// Outbound request timeout.
    pub search_timeout: Duration,
    /// apalis retry attempts for catalog research jobs.
    pub catalog_retry_attempts: u32,
}

impl std::fmt::Debug for KnowledgeSettings {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter
            .debug_struct("KnowledgeSettings")
            .field("brave_api_key", &self.brave_api_key.as_ref().map(|_| "***"))
            .field("searxng_base_url", &self.searxng_base_url)
            .field("search_timeout", &self.search_timeout)
            .field("catalog_retry_attempts", &self.catalog_retry_attempts)
            .finish()
    }
}

impl KnowledgeSettings {
    /// Reads the `BRAVE_SEARCH_API_KEY` / `SEARXNG_BASE_URL` /
    /// `KNOWLEDGE_SEARCH_TIMEOUT_MS` / `KNOWLEDGE_JOB_RETRY_ATTEMPTS` env vars.
    pub fn from_env() -> Result<Self, KnowledgeError> {
        let brave = std::env::var("BRAVE_SEARCH_API_KEY").ok();
        let searxng = std::env::var("SEARXNG_BASE_URL").ok();
        let timeout_ms = std::env::var("KNOWLEDGE_SEARCH_TIMEOUT_MS").ok();
        let retries = std::env::var("KNOWLEDGE_JOB_RETRY_ATTEMPTS").ok();
        Self::from_values(
            brave.as_deref(),
            searxng.as_deref(),
            timeout_ms.as_deref(),
            retries.as_deref(),
        )
    }

    /// Pure constructor used by tests and [`Self::from_env`].
    pub fn from_values(
        brave_api_key: Option<&str>,
        searxng_base_url: Option<&str>,
        timeout_ms: Option<&str>,
        retry_attempts: Option<&str>,
    ) -> Result<Self, KnowledgeError> {
        let clean = |value: Option<&str>| -> Option<String> {
            value
                .map(str::trim)
                .filter(|raw| !raw.is_empty())
                .map(str::to_owned)
        };
        let search_timeout = timeout_ms
            .and_then(|raw| raw.trim().parse::<u64>().ok())
            .filter(|ms| *ms > 0)
            .map_or(
                Duration::from_millis(DEFAULT_SEARCH_TIMEOUT_MS),
                Duration::from_millis,
            );
        let catalog_retry_attempts = retry_attempts
            .and_then(|raw| raw.trim().parse::<u32>().ok())
            .filter(|attempts| *attempts > 0)
            .unwrap_or(DEFAULT_CATALOG_RETRY_ATTEMPTS);
        Ok(Self {
            brave_api_key: clean(brave_api_key),
            searxng_base_url: clean(searxng_base_url),
            search_timeout,
            catalog_retry_attempts,
        })
    }

    /// True when at least one web-search provider is configured.
    #[must_use]
    pub const fn has_search_provider(&self) -> bool {
        self.brave_api_key.is_some() || self.searxng_base_url.is_some()
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn from_values_defaults_and_trims() {
        let settings = KnowledgeSettings::from_values(Some(" key "), None, None, None).unwrap();
        assert_eq!(settings.brave_api_key.as_deref(), Some("key"));
        assert_eq!(settings.searxng_base_url, None);
        assert_eq!(
            settings.search_timeout,
            Duration::from_millis(DEFAULT_SEARCH_TIMEOUT_MS)
        );
        assert_eq!(
            settings.catalog_retry_attempts,
            DEFAULT_CATALOG_RETRY_ATTEMPTS
        );
        assert!(settings.has_search_provider());
        let none = KnowledgeSettings::from_values(Some("  "), None, None, None).unwrap();
        assert!(!none.has_search_provider());
    }

    #[test]
    fn debug_redacts_the_brave_key() {
        let settings =
            KnowledgeSettings::from_values(Some("super-secret"), None, None, None).unwrap();
        let rendered = format!("{settings:?}");
        assert!(!rendered.contains("super-secret"));
        assert!(rendered.contains("***"));
    }
}
