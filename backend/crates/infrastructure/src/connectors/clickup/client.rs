//! ClickUp HTTP adapter implementing the Doc 03 §1 `ConnectorAdapter`
//! contract: authenticated sessions with OAuth2 refresh, webhook
//! registration, paginated delta pulls scoped to the registered lists, and
//! status/focus-time push-back.

use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::connectors::{
    ConnectorAdapter, ConnectorClock, ConnectorCredentials, ConnectorRateLimiter,
    ConnectorServiceError, TokenVault,
};
use lifeos_domain::connectors::{
    Ack, AuthError, BudgetDecision, DeltaSet, ExternalTaskDelta, HookId, Mutation, MutationList,
    NetError, OAuthSession, RejectedMutation, SyncCursor, WebhookEndpoint,
};
use reqwest::Method;
use serde_json::{json, Value};
use tokio::sync::RwLock;
use uuid::Uuid;

use super::mapping;

/// Default connect timeout for ClickUp calls (Doc 06 §2.3-6).
pub const DEFAULT_CONNECT_TIMEOUT: Duration = Duration::from_secs(5);
/// Default per-request timeout for ClickUp calls (Doc 06 §2.3-6).
pub const DEFAULT_REQUEST_TIMEOUT: Duration = Duration::from_secs(15);
/// Default attempts per outbound request (initial try + one backoff retry).
pub const DEFAULT_MAX_ATTEMPTS: u32 = 2;
/// Default base delay for the bounded exponential backoff.
pub const DEFAULT_RETRY_BASE_DELAY: Duration = Duration::from_millis(50);
/// Default consecutive failures before the circuit opens.
pub const DEFAULT_BREAKER_THRESHOLD: u32 = 3;
/// Default time the circuit stays open before a half-open probe.
pub const DEFAULT_BREAKER_OPEN_FOR: Duration = Duration::from_secs(30);

/// ClickUp HTTP client configuration (timeouts, retry policy, breaker).
#[derive(Debug, Clone)]
pub struct ClickUpConfig {
    /// API base URL including `/api/v2` (overridable for stubs/tests).
    pub base_url: String,
    /// Connect timeout.
    pub connect_timeout: Duration,
    /// Per-request timeout.
    pub request_timeout: Duration,
    /// Maximum attempts per outbound HTTP request.
    pub max_attempts: u32,
    /// Base delay for exponential backoff between attempts.
    pub retry_base_delay: Duration,
    /// Consecutive failures that open the circuit breaker.
    pub breaker_failure_threshold: u32,
    /// How long the circuit stays open before a half-open probe.
    pub breaker_open_for: Duration,
}

impl ClickUpConfig {
    /// Builds config with the default timeouts, retry policy, and breaker.
    #[must_use]
    pub fn new(base_url: impl Into<String>) -> Self {
        Self {
            base_url: base_url.into(),
            connect_timeout: DEFAULT_CONNECT_TIMEOUT,
            request_timeout: DEFAULT_REQUEST_TIMEOUT,
            max_attempts: DEFAULT_MAX_ATTEMPTS,
            retry_base_delay: DEFAULT_RETRY_BASE_DELAY,
            breaker_failure_threshold: DEFAULT_BREAKER_THRESHOLD,
            breaker_open_for: DEFAULT_BREAKER_OPEN_FOR,
        }
    }

    /// Overrides both timeouts.
    #[must_use]
    pub const fn with_timeouts(mut self, connect: Duration, request: Duration) -> Self {
        self.connect_timeout = connect;
        self.request_timeout = request;
        self
    }

    /// Overrides the retry attempt count and backoff base delay.
    #[must_use]
    pub const fn with_retry_policy(mut self, max_attempts: u32, base_delay: Duration) -> Self {
        self.max_attempts = max_attempts;
        self.retry_base_delay = base_delay;
        self
    }

    /// Overrides the circuit-breaker threshold and open duration.
    #[must_use]
    pub const fn with_breaker(mut self, failure_threshold: u32, open_for: Duration) -> Self {
        self.breaker_failure_threshold = failure_threshold;
        self.breaker_open_for = open_for;
        self
    }
}

#[derive(Default)]
struct BreakerState {
    consecutive_failures: u32,
    open_until: Option<Instant>,
}

/// Per-connector circuit breaker (Doc 06 §2.3-6). Instances are kept in a
/// per-`connector_id` registry on the adapter factory so open state survives
/// across service calls.
pub struct CircuitBreaker {
    failure_threshold: u32,
    open_for: Duration,
    state: Mutex<BreakerState>,
}

impl CircuitBreaker {
    /// Builds a breaker opening after `failure_threshold` consecutive
    /// failures and probing again after `open_for`.
    #[must_use]
    pub fn new(failure_threshold: u32, open_for: Duration) -> Self {
        Self {
            failure_threshold: failure_threshold.max(1),
            open_for,
            state: Mutex::new(BreakerState::default()),
        }
    }

    pub(crate) fn before_request(&self) -> Result<(), NetError> {
        let mut state = self
            .state
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        if let Some(until) = state.open_until {
            let now = Instant::now();
            if now < until {
                let wait = (until - now).as_secs();
                let retry_after_secs = i64::try_from(wait).unwrap_or(i64::MAX).max(1);
                return Err(NetError::CircuitOpen { retry_after_secs });
            }
            // Half-open: allow one probe; a failed probe re-opens immediately
            // because the failure counter stays at the threshold.
            state.open_until = None;
        }
        Ok(())
    }

    pub(crate) fn on_success(&self) {
        let mut state = self
            .state
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        state.consecutive_failures = 0;
        state.open_until = None;
    }

    pub(crate) fn on_failure(&self) {
        let mut state = self
            .state
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        state.consecutive_failures = state.consecutive_failures.saturating_add(1);
        if state.consecutive_failures >= self.failure_threshold {
            state.open_until = Some(Instant::now() + self.open_for);
        }
    }
}

/// One registered ClickUp workspace adapter.
pub struct ClickUpConnector {
    user_id: Uuid,
    connector_id: Uuid,
    credentials: RwLock<ConnectorCredentials>,
    vault: Arc<dyn TokenVault>,
    limiter: Arc<dyn ConnectorRateLimiter>,
    http: reqwest::Client,
    clock: Arc<dyn ConnectorClock>,
    config: ClickUpConfig,
    breaker: Arc<CircuitBreaker>,
}

/// Runtime collaborators injected into one [`ClickUpConnector`].
pub struct ClickUpDeps {
    /// Encrypted credential vault (refresh persistence).
    pub vault: Arc<dyn TokenVault>,
    /// Per-connector rate-limit budget.
    pub limiter: Arc<dyn ConnectorRateLimiter>,
    /// Time source.
    pub clock: Arc<dyn ConnectorClock>,
    /// Shared per-connector circuit breaker (owned by the factory registry).
    pub breaker: Arc<CircuitBreaker>,
}

impl ClickUpConnector {
    /// Builds the adapter for one registration; refreshes are persisted back
    /// through `deps.vault`, and every outbound HTTP attempt consumes one slot
    /// of this connector's rate-limit budget.
    pub fn new(
        user_id: Uuid,
        connector_id: Uuid,
        credentials: ConnectorCredentials,
        config: ClickUpConfig,
        deps: ClickUpDeps,
    ) -> Result<Self, ConnectorServiceError> {
        let http = reqwest::Client::builder()
            .connect_timeout(config.connect_timeout)
            .timeout(config.request_timeout)
            .build()
            .map_err(|error| NetError::Transport(error.to_string()))?;
        Ok(Self {
            user_id,
            connector_id,
            credentials: RwLock::new(credentials),
            vault: deps.vault,
            limiter: deps.limiter,
            http,
            clock: deps.clock,
            config,
            breaker: deps.breaker,
        })
    }

    fn url(&self, path: &str) -> String {
        format!("{}{}", self.config.base_url.trim_end_matches('/'), path)
    }

    fn consume_budget(&self) -> Result<(), NetError> {
        let now = self.clock.now();
        match self.limiter.check(self.connector_id, now) {
            BudgetDecision::Allow { .. } => Ok(()),
            BudgetDecision::Exhausted { retry_at } => Err(NetError::RateLimited {
                retry_after_secs: (retry_at - now).num_seconds().max(0),
            }),
        }
    }

    async fn session(&self) -> Result<OAuthSession, AuthError> {
        let now = self.clock.now();
        {
            let credentials = self.credentials.read().await;
            if let Some(session) = session_from(&credentials, now) {
                return Ok(session);
            }
            if credentials.api_token.is_empty() && credentials.refresh_token.is_none() {
                return Err(AuthError::InvalidToken);
            }
        }
        self.refresh_session(now).await
    }

    async fn refresh_session(&self, now: DateTime<Utc>) -> Result<OAuthSession, AuthError> {
        let mut credentials = self.credentials.write().await;
        if let Some(session) = session_from(&credentials, now) {
            return Ok(session);
        }
        let Some(refresh_token) = credentials.refresh_token.clone() else {
            return Err(AuthError::ExpiredSession);
        };
        let (Some(client_id), Some(client_secret)) = (
            credentials.oauth_client_id.clone(),
            credentials.oauth_client_secret.clone(),
        ) else {
            return Err(AuthError::RefreshFailed(
                "OAuth client credentials are not configured".to_owned(),
            ));
        };
        self.consume_budget()
            .map_err(|error| AuthError::RefreshFailed(error.to_string()))?;
        let response = self
            .http
            .post(self.url("/oauth/token"))
            .form(&[
                ("grant_type", "refresh_token"),
                ("client_id", client_id.as_str()),
                ("client_secret", client_secret.as_str()),
                ("refresh_token", refresh_token.as_str()),
            ])
            .send()
            .await
            .map_err(|error| AuthError::RefreshFailed(error.to_string()))?;
        if !response.status().is_success() {
            return Err(AuthError::RefreshFailed(format!(
                "HTTP {}",
                response.status().as_u16()
            )));
        }
        let body: Value = response
            .json()
            .await
            .map_err(|error| AuthError::RefreshFailed(error.to_string()))?;
        let access_token = body
            .get("access_token")
            .and_then(Value::as_str)
            .filter(|token| !token.is_empty())
            .ok_or_else(|| AuthError::RefreshFailed("missing access_token".to_owned()))?
            .to_owned();
        credentials.api_token = access_token;
        if let Some(next_refresh) = body.get("refresh_token").and_then(Value::as_str) {
            credentials.refresh_token = Some(next_refresh.to_owned());
        }
        // Responses that omit `expires_in` yield a session valid until the
        // platform rejects it (401) instead of keeping the stale expiry.
        credentials.expires_at_unix = body
            .get("expires_in")
            .and_then(Value::as_i64)
            .map(|seconds| now.timestamp() + seconds);
        let session = session_from(&credentials, now).ok_or(AuthError::ExpiredSession)?;
        self.vault
            .store(self.user_id, self.connector_id, &credentials)
            .await?;
        Ok(session)
    }

    async fn send(&self, request: reqwest::RequestBuilder) -> Result<reqwest::Response, NetError> {
        request.send().await.map_err(|error| {
            if error.is_timeout() {
                NetError::Timeout
            } else {
                NetError::Transport(error.to_string())
            }
        })
    }

    /// Sends one outbound request with per-request budget, circuit breaker,
    /// and bounded exponential backoff on transient failures (Doc 06 §2.3-6).
    async fn execute(
        &self,
        method: Method,
        path: &str,
        body: Option<&Value>,
    ) -> Result<reqwest::Response, NetError> {
        let attempts = self.config.max_attempts.max(1);
        let mut last_error = NetError::Transport("no request attempt was made".to_owned());
        for attempt in 0..attempts {
            self.breaker.before_request()?;
            self.consume_budget()?;
            let session = self
                .session()
                .await
                .map_err(|_| NetError::Status { status: 401 })?;
            let mut builder = self
                .http
                .request(method.clone(), self.url(path))
                .bearer_auth(session.access_token);
            if let Some(payload) = body {
                builder = builder.json(payload);
            }
            match self.send(builder).await {
                Ok(response) if response.status().is_server_error() => {
                    self.breaker.on_failure();
                    last_error = NetError::Status {
                        status: response.status().as_u16(),
                    };
                }
                Ok(response) => {
                    self.breaker.on_success();
                    return Ok(response);
                }
                Err(error) => {
                    self.breaker.on_failure();
                    last_error = error;
                }
            }
            if attempt + 1 < attempts {
                let backoff = self
                    .config
                    .retry_base_delay
                    .saturating_mul(1u32 << attempt.min(5));
                tokio::time::sleep(backoff).await;
            }
        }
        Err(last_error)
    }

    async fn call_json(
        &self,
        method: Method,
        path: &str,
        body: Option<&Value>,
    ) -> Result<Value, NetError> {
        let response = self.execute(method, path, body).await?;
        let status = response.status();
        if !status.is_success() {
            return Err(NetError::Status {
                status: status.as_u16(),
            });
        }
        response
            .json()
            .await
            .map_err(|error| NetError::InvalidResponse(error.to_string()))
    }

    /// Returns `Ok(Ok(()))` on success, `Ok(Err(reason))` when the platform
    /// refused the mutation with a 4xx status, and `Err` on transport/5xx
    /// failures.
    async fn push_one(&self, mutation: &Mutation) -> Result<Result<(), String>, NetError> {
        let (method, path, body) = match mutation {
            Mutation::SetStatus {
                external_id,
                status,
            } => (
                Method::PUT,
                format!("/task/{external_id}"),
                json!({ "status": mapping::clickup_status_wire(*status) }),
            ),
            Mutation::LogFocus {
                external_id,
                duration_secs,
                started_at,
            } => (
                Method::POST,
                format!("/task/{external_id}/time"),
                json!({
                    "start": started_at.timestamp_millis().to_string(),
                    "duration": (duration_secs.saturating_mul(1000)).to_string(),
                }),
            ),
        };
        let response = self.execute(method, &path, Some(&body)).await?;
        let status = response.status();
        if status.is_success() {
            return Ok(Ok(()));
        }
        if status.is_client_error() {
            return Ok(Err(format!("HTTP {}", status.as_u16())));
        }
        Err(NetError::Status {
            status: status.as_u16(),
        })
    }
}

fn session_from(credentials: &ConnectorCredentials, now: DateTime<Utc>) -> Option<OAuthSession> {
    if credentials.api_token.is_empty() {
        return None;
    }
    let expires_at = credentials
        .expires_at_unix
        .and_then(|seconds| DateTime::from_timestamp(seconds, 0));
    if expires_at.is_some_and(|instant| now >= instant) {
        return None;
    }
    Some(OAuthSession {
        access_token: credentials.api_token.clone(),
        refresh_token: credentials.refresh_token.clone(),
        expires_at,
    })
}

#[async_trait]
impl ConnectorAdapter for ClickUpConnector {
    async fn authenticate(&self) -> Result<OAuthSession, AuthError> {
        self.session().await
    }

    async fn register_webhook(&self, endpoint: &WebhookEndpoint) -> Result<HookId, NetError> {
        let team_id = self.credentials.read().await.team_id.clone();
        let body = json!({
            "endpoint": endpoint.as_str(),
            "events": ["taskCreated", "taskUpdated", "taskDeleted"]
        });
        let response = self
            .call_json(
                Method::POST,
                &format!("/team/{team_id}/webhook"),
                Some(&body),
            )
            .await?;
        let hook = response
            .get("id")
            .and_then(Value::as_str)
            .or_else(|| {
                response
                    .get("webhook")
                    .and_then(|webhook| webhook.get("id"))
                    .and_then(Value::as_str)
            })
            .and_then(HookId::parse)
            .ok_or_else(|| NetError::InvalidResponse("ClickUp webhook id is missing".to_owned()))?;
        // ClickUp returns the per-webhook signing secret on creation nested at
        // `webhook.secret` (older payloads put it at the top level); persist it
        // into the encrypted credentials so inbound `X-Signature` headers verify
        // against the platform secret rather than a local placeholder.
        if let Some(secret) = response
            .get("webhook")
            .and_then(|webhook| webhook.get("secret"))
            .and_then(Value::as_str)
            .or_else(|| response.get("secret").and_then(Value::as_str))
            .map(str::trim)
            .filter(|secret| !secret.is_empty())
        {
            let snapshot = {
                let mut credentials = self.credentials.write().await;
                secret.clone_into(&mut credentials.webhook_secret);
                credentials.clone()
            };
            self.vault
                .store(self.user_id, self.connector_id, &snapshot)
                .await
                .map_err(|error| {
                    NetError::Transport(format!("webhook secret could not be stored: {error}"))
                })?;
        }
        Ok(hook)
    }

    async fn pull_deltas(&self, cursor: &SyncCursor) -> Result<DeltaSet, NetError> {
        let (team_id, list_ids) = {
            let credentials = self.credentials.read().await;
            (credentials.team_id.clone(), credentials.list_ids.clone())
        };
        // Scope the pull to the registered ClickUp lists so tasks outside a
        // workspace's lists never pick up its workspace_tag + pillar_key.
        let bases: Vec<String> = if list_ids.is_empty() {
            vec![format!("/team/{team_id}/task")]
        } else {
            list_ids
                .iter()
                .map(|list_id| format!("/list/{list_id}/task"))
                .collect()
        };
        let mut tasks = Vec::new();
        let mut any_more_pages = false;
        for base in bases {
            let mut path = format!("{base}?include_closed=true&page={}", cursor.page);
            if let Some(since) = cursor.updated_since {
                path = format!("{path}&date_updated_gt={}", since.timestamp_millis());
            }
            let response = self.call_json(Method::GET, &path, None).await?;
            let (page_tasks, last_page) = mapping::parse_delta_page(&response)?;
            tasks.extend(page_tasks);
            if !last_page {
                any_more_pages = true;
            }
        }
        let max_updated = tasks.iter().filter_map(|task| task.updated_at).max();
        let next_cursor = if any_more_pages {
            Some(SyncCursor {
                updated_since: cursor.updated_since,
                page: cursor.page.saturating_add(1),
            })
        } else {
            max_updated
                .or(cursor.updated_since)
                .map(|updated_since| SyncCursor {
                    updated_since: Some(updated_since),
                    page: 0,
                })
        };
        Ok(DeltaSet { tasks, next_cursor })
    }

    async fn push_mutations(&self, mutations: MutationList) -> Result<Ack, NetError> {
        let mut ack = Ack::default();
        for mutation in mutations.mutations {
            match self.push_one(&mutation).await? {
                Ok(()) => ack.accepted.push(mutation.external_id().to_owned()),
                Err(reason) => ack.rejected.push(RejectedMutation {
                    external_id: mutation.external_id().to_owned(),
                    reason,
                }),
            }
        }
        Ok(ack)
    }

    async fn fetch_task(&self, external_id: &str) -> Result<ExternalTaskDelta, NetError> {
        let response = self
            .call_json(Method::GET, &format!("/task/{external_id}"), None)
            .await?;
        mapping::parse_task(&response)
    }
}
