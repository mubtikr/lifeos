//! Startup reachability diagnostics for optional collaborator services
//! (Laya, SearXNG, LiteLLM — TASK P1-03).
//!
//! Runs once in a detached task after tracing is initialised, logs a compact
//! per-dependency result, and never fails or blocks startup. Only env key names
//! and transport-level error classes are logged — never env values, headers or
//! response bodies.

use std::time::Duration;

/// Env key holding the Laya base URL.
pub const LAYA_SERVICE_URL_ENV: &str = "LAYA_SERVICE_URL";
/// Env key holding the SearXNG base URL.
pub const SEARXNG_BASE_URL_ENV: &str = "SEARXNG_BASE_URL";
/// Env key holding the LiteLLM base URL.
pub const LITELLM_BASE_URL_ENV: &str = "LITELLM_BASE_URL";

const PROBE_TIMEOUT: Duration = Duration::from_secs(2);

/// One configured optional dependency probe target.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OptionalDependencyTarget {
    /// Stable dependency label used in logs (`laya`, `searxng`, `litellm`).
    pub name: &'static str,
    /// Env key that supplied the base URL (name only, never the value).
    pub env_key: &'static str,
    /// Fully built health probe URL.
    pub url: String,
}

/// Result of probing one optional dependency.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ProbeOutcome {
    /// Any 2xx/3xx response — the service answered.
    Reachable {
        /// HTTP status code.
        status: u16,
    },
    /// The service did not answer successfully.
    Unreachable {
        /// Coarse transport error class (no body, URL or credential data).
        reason: &'static str,
    },
}

impl ProbeOutcome {
    /// Whether the probe succeeded.
    #[must_use]
    pub const fn is_reachable(&self) -> bool {
        matches!(self, Self::Reachable { .. })
    }
}

fn targets_from<F>(lookup: F) -> Vec<OptionalDependencyTarget>
where
    F: Fn(&str) -> Option<String>,
{
    [
        ("laya", LAYA_SERVICE_URL_ENV, "health/live"),
        ("searxng", SEARXNG_BASE_URL_ENV, "healthz"),
        ("litellm", LITELLM_BASE_URL_ENV, "health/liveliness"),
    ]
    .into_iter()
    .filter_map(|(name, env_key, path)| {
        let base = lookup(env_key)?;
        let base = base.trim().trim_end_matches('/');
        if base.is_empty() {
            return None;
        }
        Some(OptionalDependencyTarget {
            name,
            env_key,
            url: format!("{base}/{path}"),
        })
    })
    .collect()
}

/// Collects probe targets for optional dependencies whose URL env keys are set.
#[must_use]
pub fn optional_dependency_targets() -> Vec<OptionalDependencyTarget> {
    targets_from(|key| std::env::var(key).ok())
}

/// Probes one target. Never returns an error — transport failures are
/// represented as [`ProbeOutcome::Unreachable`] so callers stay infallible.
pub async fn probe_target(
    client: &reqwest::Client,
    target: &OptionalDependencyTarget,
) -> ProbeOutcome {
    match client.get(&target.url).send().await {
        Ok(response) => {
            let status = response.status().as_u16();
            if response.status().is_success() || response.status().is_redirection() {
                ProbeOutcome::Reachable { status }
            } else {
                ProbeOutcome::Unreachable {
                    reason: "http_error_status",
                }
            }
        }
        Err(error) if error.is_timeout() => ProbeOutcome::Unreachable { reason: "timeout" },
        Err(error) if error.is_connect() => ProbeOutcome::Unreachable { reason: "connect" },
        Err(_) => ProbeOutcome::Unreachable {
            reason: "request_failed",
        },
    }
}

fn probe_client() -> Option<reqwest::Client> {
    reqwest::Client::builder()
        .timeout(PROBE_TIMEOUT)
        .connect_timeout(PROBE_TIMEOUT)
        .build()
        .map_err(|_| {
            tracing::warn!("startup diagnostics: HTTP client unavailable; skipping probes");
        })
        .ok()
}

/// Probes every configured optional dependency and logs the summary. Intended
/// to run in the background; failures never propagate.
pub async fn log_startup_diagnostics() {
    let targets = optional_dependency_targets();
    if targets.is_empty() {
        tracing::info!(
            "startup diagnostics: no optional dependency URLs configured \
             (LAYA_SERVICE_URL, SEARXNG_BASE_URL, LITELLM_BASE_URL unset)"
        );
        return;
    }
    let Some(client) = probe_client() else {
        return;
    };

    let mut reachable: Vec<&'static str> = Vec::new();
    let mut unavailable: Vec<&'static str> = Vec::new();
    for target in &targets {
        match probe_target(&client, target).await {
            ProbeOutcome::Reachable { status } => {
                tracing::info!(
                    dependency = target.name,
                    env_key = target.env_key,
                    status,
                    "startup diagnostics: optional dependency reachable"
                );
                reachable.push(target.name);
            }
            ProbeOutcome::Unreachable { reason } => {
                tracing::warn!(
                    dependency = target.name,
                    env_key = target.env_key,
                    reason,
                    "startup diagnostics: optional dependency unreachable — related features will degrade gracefully"
                );
                unavailable.push(target.name);
            }
        }
    }
    tracing::info!(
        reachable = ?reachable,
        unavailable = ?unavailable,
        "startup diagnostics complete"
    );
}

/// Spawns [`log_startup_diagnostics`] without waiting for it.
pub fn spawn_startup_diagnostics() {
    tokio::spawn(log_startup_diagnostics());
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used)]

    use std::collections::HashMap;

    use axum::{routing::get, Router};

    use super::*;

    #[test]
    fn targets_require_non_empty_env_values() {
        let env = HashMap::from([
            (LAYA_SERVICE_URL_ENV, "http://lifeos-laya:8000/"),
            (SEARXNG_BASE_URL_ENV, "  "),
            (LITELLM_BASE_URL_ENV, "http://lifeos-litellm:4000"),
        ]);
        let targets = targets_from(|key| env.get(key).map(|value| (*value).to_owned()));
        let names: Vec<&str> = targets.iter().map(|target| target.name).collect();
        assert_eq!(names, vec!["laya", "litellm"]);
        assert_eq!(targets[0].url, "http://lifeos-laya:8000/health/live");
        assert_eq!(
            targets[1].url,
            "http://lifeos-litellm:4000/health/liveliness"
        );
    }

    #[tokio::test]
    async fn probes_report_reachable_and_unreachable_without_failing() {
        let app = Router::new()
            .route("/health/live", get(|| async { "ok" }))
            .route("/healthz", get(|| async { "OK" }))
            .route("/health/liveliness", get(|| async { "I'm alive!" }));
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = listener.local_addr().unwrap();
        let server = tokio::spawn(async move {
            let _ = axum::serve(listener, app).await;
        });

        let client = reqwest::Client::builder()
            .timeout(Duration::from_millis(500))
            .build()
            .unwrap();
        let live = OptionalDependencyTarget {
            name: "laya",
            env_key: LAYA_SERVICE_URL_ENV,
            url: format!("http://{addr}/health/live"),
        };
        assert_eq!(
            probe_target(&client, &live).await,
            ProbeOutcome::Reachable { status: 200 }
        );

        let gone = OptionalDependencyTarget {
            name: "searxng",
            env_key: SEARXNG_BASE_URL_ENV,
            url: "http://127.0.0.1:1/healthz".to_owned(),
        };
        let outcome = probe_target(&client, &gone).await;
        assert!(!outcome.is_reachable());
        assert!(matches!(outcome, ProbeOutcome::Unreachable { .. }));

        let missing = OptionalDependencyTarget {
            name: "litellm",
            env_key: LITELLM_BASE_URL_ENV,
            url: format!("http://{addr}/does-not-exist"),
        };
        let outcome = probe_target(&client, &missing).await;
        assert_eq!(
            outcome,
            ProbeOutcome::Unreachable {
                reason: "http_error_status"
            }
        );

        server.abort();
    }
}
