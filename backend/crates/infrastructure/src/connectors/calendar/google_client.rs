//! Google Calendar API v3 provider adapter (TASK-205B; Doc 02 §2.4).
//!
//! Transport-only adapter: `freebusy.query`, `events.list/get/insert/patch/
//! delete` with the SDK's timeout/retry/circuit-breaker discipline (Doc 06
//! §2.3-6) and `extendedProperties.private.lifeos_event_id` ownership tags.

use std::sync::Arc;
use std::time::Duration;

use async_trait::async_trait;
use chrono::{DateTime, SecondsFormat, Utc};
use lifeos_application::connectors::calendar::{
    CalendarOAuth, CalendarProvider, CalendarRegistrationRepository, CalendarServiceError,
};
use lifeos_application::connectors::{ConnectorClock, TokenVault};
use lifeos_domain::connectors::calendar::{
    BusyInterval, CalendarEvent, EventPatch, NewCalendarEvent,
};
use lifeos_domain::connectors::{AuthError, NetError};
use reqwest::Method;
use serde_json::{json, Value};
use uuid::Uuid;

use super::super::clickup::CircuitBreaker;
use super::event_mapping::{
    parse_event_list, parse_freebusy, parse_google_event, to_google_event_payload,
    to_google_patch_payload,
};

/// Default Google Calendar API v3 base URL.
pub const DEFAULT_GOOGLE_CALENDAR_BASE_URL: &str = "https://www.googleapis.com/calendar/v3";
/// Default calendar id synced by the connector.
pub const DEFAULT_GOOGLE_CALENDAR_ID: &str = "primary";
/// Connect timeout (Doc 06 §2.3-6).
pub const DEFAULT_CONNECT_TIMEOUT: Duration = Duration::from_secs(5);
/// Per-request timeout (Doc 06 §2.3-6).
pub const DEFAULT_REQUEST_TIMEOUT: Duration = Duration::from_secs(15);
/// Maximum attempts per outbound request (initial try + one backoff retry).
pub const DEFAULT_MAX_ATTEMPTS: u32 = 2;
/// Base delay for the bounded exponential backoff.
pub const DEFAULT_RETRY_BASE_DELAY: Duration = Duration::from_millis(50);
/// Consecutive failures that open the circuit breaker.
pub const DEFAULT_BREAKER_THRESHOLD: u32 = 3;
/// How long the circuit stays open before a half-open probe.
pub const DEFAULT_BREAKER_OPEN_FOR: Duration = Duration::from_secs(30);
/// Refresh the access token when it expires within this many seconds.
const REFRESH_LEEWAY_SECS: i64 = 120;

/// Google Calendar provider configuration (overridable for stubs/tests).
#[derive(Debug, Clone)]
pub struct GoogleCalendarConfig {
    /// Calendar API base URL including `/calendar/v3`.
    pub calendar_base_url: String,
    /// Calendar id synced by this connector (`primary`).
    pub calendar_id: String,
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

impl GoogleCalendarConfig {
    /// Builds config with the default timeouts, retry policy, and breaker.
    #[must_use]
    pub fn new(calendar_base_url: impl Into<String>) -> Self {
        Self {
            calendar_base_url: calendar_base_url.into(),
            calendar_id: DEFAULT_GOOGLE_CALENDAR_ID.to_owned(),
            connect_timeout: DEFAULT_CONNECT_TIMEOUT,
            request_timeout: DEFAULT_REQUEST_TIMEOUT,
            max_attempts: DEFAULT_MAX_ATTEMPTS,
            retry_base_delay: DEFAULT_RETRY_BASE_DELAY,
            breaker_failure_threshold: DEFAULT_BREAKER_THRESHOLD,
            breaker_open_for: DEFAULT_BREAKER_OPEN_FOR,
        }
    }

    /// Resolves the API base URL from `GOOGLE_CALENDAR_API_BASE`.
    #[must_use]
    pub fn from_env() -> Self {
        let base_url = std::env::var("GOOGLE_CALENDAR_API_BASE")
            .ok()
            .map(|value| value.trim().to_owned())
            .filter(|value| !value.is_empty())
            .unwrap_or_else(|| DEFAULT_GOOGLE_CALENDAR_BASE_URL.to_owned());
        Self::new(base_url)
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

/// Runtime collaborators injected into [`GoogleCalendarProvider`].
pub struct GoogleCalendarDeps {
    /// Encrypted credential vault (scoped to the `google-calendar:` prefix).
    pub vault: Arc<dyn TokenVault>,
    /// `mcp_servers` registration lookup.
    pub registrations: Arc<dyn CalendarRegistrationRepository>,
    /// OAuth refresh client.
    pub oauth: Arc<dyn CalendarOAuth>,
    /// Time source.
    pub clock: Arc<dyn ConnectorClock>,
}

/// Google Calendar API v3 provider adapter.
pub struct GoogleCalendarProvider {
    config: GoogleCalendarConfig,
    http: reqwest::Client,
    vault: Arc<dyn TokenVault>,
    registrations: Arc<dyn CalendarRegistrationRepository>,
    oauth: Arc<dyn CalendarOAuth>,
    clock: Arc<dyn ConnectorClock>,
    breaker: CircuitBreaker,
}

impl GoogleCalendarProvider {
    /// Builds the provider adapter.
    #[must_use]
    pub fn new(config: GoogleCalendarConfig, deps: GoogleCalendarDeps) -> Self {
        let http = reqwest::Client::builder()
            .connect_timeout(config.connect_timeout)
            .timeout(config.request_timeout)
            .build()
            .unwrap_or_else(|_| reqwest::Client::new());
        let breaker =
            CircuitBreaker::new(config.breaker_failure_threshold, config.breaker_open_for);
        Self {
            config,
            http,
            vault: deps.vault,
            registrations: deps.registrations,
            oauth: deps.oauth,
            clock: deps.clock,
            breaker,
        }
    }

    fn url(&self, path: &str) -> String {
        format!(
            "{}{}",
            self.config.calendar_base_url.trim_end_matches('/'),
            path
        )
    }

    fn calendar_path(&self, suffix: &str) -> String {
        let calendar_id = encode_query_component(&self.config.calendar_id);
        self.url(&format!("/calendars/{calendar_id}{suffix}"))
    }

    async fn token_for(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
    ) -> Result<Option<String>, CalendarServiceError> {
        let Some(mut credentials) = self.vault.load(user_id, connector_id).await? else {
            return Ok(None);
        };
        let now = self.clock.now();
        let expires_soon = credentials
            .expires_at_unix
            .is_some_and(|expires_at| expires_at <= now.timestamp() + REFRESH_LEEWAY_SECS);
        if credentials.api_token.is_empty() || expires_soon {
            let tokens = self.oauth.refresh(&credentials, now).await?;
            credentials.api_token = tokens.access_token;
            if let Some(refresh_token) = tokens.refresh_token {
                credentials.refresh_token = Some(refresh_token);
            }
            credentials.expires_at_unix = Some(tokens.expires_at_unix);
            self.vault
                .store(user_id, connector_id, &credentials)
                .await?;
        }
        if credentials.api_token.is_empty() {
            return Ok(None);
        }
        Ok(Some(credentials.api_token))
    }

    /// Resolves access tokens for every connected Google account, refreshing
    /// expired tokens individually. A failing account is skipped while at
    /// least one other account yields a token.
    async fn access_tokens(&self, user_id: Uuid) -> Result<Vec<String>, CalendarServiceError> {
        let connector_ids = self.registrations.list(user_id).await?;
        let mut tokens = Vec::new();
        let mut first_error = None;
        for connector_id in connector_ids {
            match self.token_for(user_id, connector_id).await {
                Ok(Some(token)) => tokens.push(token),
                Ok(None) => {}
                Err(error) => {
                    if first_error.is_none() {
                        first_error = Some(error);
                    }
                }
            }
        }
        if tokens.is_empty() {
            return Err(first_error.unwrap_or(CalendarServiceError::NotConnected));
        }
        Ok(tokens)
    }

    /// Primary (oldest registered) connected account token used for writes.
    async fn access_token(&self, user_id: Uuid) -> Result<String, CalendarServiceError> {
        self.access_tokens(user_id)
            .await?
            .into_iter()
            .next()
            .ok_or(CalendarServiceError::NotConnected)
    }

    async fn send_with_retry(
        &self,
        method: Method,
        url: &str,
        token: &str,
        body: Option<&Value>,
    ) -> Result<reqwest::Response, NetError> {
        self.breaker.before_request()?;
        let attempts = self.config.max_attempts.max(1);
        let mut last_error = NetError::Transport("no request attempt was made".to_owned());
        for attempt in 0..attempts {
            let mut builder = self.http.request(method.clone(), url).bearer_auth(token);
            if let Some(payload) = body {
                builder = builder.json(payload);
            }
            match builder.send().await {
                Ok(response) => {
                    let status = response.status().as_u16();
                    if status == 429 || status >= 500 {
                        last_error = NetError::Status { status };
                    } else {
                        self.breaker.on_success();
                        return Ok(response);
                    }
                }
                Err(error) => {
                    last_error = if error.is_timeout() {
                        NetError::Timeout
                    } else {
                        NetError::Transport(error.to_string())
                    };
                }
            }
            if attempt + 1 < attempts {
                let shift = attempt.min(6);
                tokio::time::sleep(self.config.retry_base_delay * (1_u32 << shift)).await;
            }
        }
        self.breaker.on_failure();
        Err(last_error)
    }

    async fn send_json(
        &self,
        method: Method,
        url: &str,
        token: &str,
        body: Option<&Value>,
    ) -> Result<(u16, Value), CalendarServiceError> {
        let response = self.send_with_retry(method, url, token, body).await?;
        let status = response.status().as_u16();
        if status == 204 {
            return Ok((status, Value::Null));
        }
        let text = response
            .text()
            .await
            .map_err(|error| NetError::Transport(error.to_string()))?;
        let value = if text.trim().is_empty() {
            Value::Null
        } else {
            serde_json::from_str(&text)
                .map_err(|error| NetError::InvalidResponse(error.to_string()))?
        };
        Ok((status, value))
    }
}

fn encode_query_component(value: &str) -> String {
    let mut encoded = String::with_capacity(value.len());
    for byte in value.bytes() {
        match byte {
            b'A'..=b'Z' | b'a'..=b'z' | b'0'..=b'9' | b'-' | b'_' | b'.' | b'~' => {
                encoded.push(char::from(byte));
            }
            _ => {
                const HEX: &[u8; 16] = b"0123456789ABCDEF";
                encoded.push('%');
                encoded.push(char::from(HEX[usize::from(byte >> 4)]));
                encoded.push(char::from(HEX[usize::from(byte & 0x0F)]));
            }
        }
    }
    encoded
}

fn status_error(status: u16) -> CalendarServiceError {
    match status {
        404 => CalendarServiceError::NotFound("calendar event not found".to_owned()),
        401 => CalendarServiceError::Auth(AuthError::InvalidToken),
        other => CalendarServiceError::Net(NetError::Status { status: other }),
    }
}

fn rfc3339(instant: DateTime<Utc>) -> String {
    instant.to_rfc3339_opts(SecondsFormat::Secs, true)
}

#[async_trait]
impl CalendarProvider for GoogleCalendarProvider {
    async fn list_events(
        &self,
        user_id: Uuid,
        start: DateTime<Utc>,
        end: DateTime<Utc>,
    ) -> Result<Vec<CalendarEvent>, CalendarServiceError> {
        let tokens = self.access_tokens(user_id).await?;
        let url = format!(
            "{}?timeMin={}&timeMax={}&singleEvents=true&orderBy=startTime&maxResults=250",
            self.calendar_path("/events"),
            encode_query_component(&rfc3339(start)),
            encode_query_component(&rfc3339(end)),
        );
        let mut events = Vec::new();
        let mut any_success = false;
        let mut first_error: Option<CalendarServiceError> = None;
        for token in &tokens {
            match self.send_json(Method::GET, &url, token, None).await {
                Ok((200, body)) => match parse_event_list(&body, &self.config.calendar_id) {
                    Ok(parsed) => {
                        any_success = true;
                        events.extend(parsed);
                    }
                    Err(error) => {
                        if first_error.is_none() {
                            first_error = Some(CalendarServiceError::from(error));
                        }
                    }
                },
                Ok((status, _)) => {
                    if first_error.is_none() {
                        first_error = Some(status_error(status));
                    }
                }
                Err(error) => {
                    if first_error.is_none() {
                        first_error = Some(error);
                    }
                }
            }
        }
        if !any_success {
            if let Some(error) = first_error {
                return Err(error);
            }
        }
        Ok(events)
    }

    async fn get_event(
        &self,
        user_id: Uuid,
        event_id: &str,
    ) -> Result<CalendarEvent, CalendarServiceError> {
        let tokens = self.access_tokens(user_id).await?;
        let url = self.calendar_path(&format!("/events/{}", encode_query_component(event_id)));
        let mut last_error = CalendarServiceError::NotFound("calendar event not found".to_owned());
        for token in &tokens {
            match self.send_json(Method::GET, &url, token, None).await {
                Ok((200, body)) => {
                    return parse_google_event(&body, &self.config.calendar_id)
                        .map_err(CalendarServiceError::from);
                }
                Ok((status, _)) => last_error = status_error(status),
                Err(error) => last_error = error,
            }
        }
        Err(last_error)
    }

    async fn freebusy_query(
        &self,
        user_id: Uuid,
        start: DateTime<Utc>,
        end: DateTime<Utc>,
    ) -> Result<Vec<BusyInterval>, CalendarServiceError> {
        let tokens = self.access_tokens(user_id).await?;
        let url = self.url("/freeBusy");
        let payload = json!({
            "timeMin": rfc3339(start),
            "timeMax": rfc3339(end),
            "items": [{ "id": self.config.calendar_id }],
        });
        let mut busy = Vec::new();
        let mut any_success = false;
        let mut first_error: Option<CalendarServiceError> = None;
        for token in &tokens {
            match self
                .send_json(Method::POST, &url, token, Some(&payload))
                .await
            {
                Ok((200, body)) => match parse_freebusy(&body) {
                    Ok(parsed) => {
                        any_success = true;
                        busy.extend(parsed);
                    }
                    Err(error) => {
                        if first_error.is_none() {
                            first_error = Some(CalendarServiceError::from(error));
                        }
                    }
                },
                Ok((status, _)) => {
                    if first_error.is_none() {
                        first_error = Some(status_error(status));
                    }
                }
                Err(error) => {
                    if first_error.is_none() {
                        first_error = Some(error);
                    }
                }
            }
        }
        if !any_success {
            if let Some(error) = first_error {
                return Err(error);
            }
        }
        busy.sort_by_key(|interval| interval.start);
        busy.dedup_by(|left, right| {
            left.start == right.start
                && left.end == right.end
                && left.calendar_id == right.calendar_id
        });
        Ok(busy)
    }

    async fn insert_event(
        &self,
        user_id: Uuid,
        draft: &NewCalendarEvent,
    ) -> Result<CalendarEvent, CalendarServiceError> {
        let token = self.access_token(user_id).await?;
        let url = self.calendar_path("/events");
        let payload = to_google_event_payload(draft);
        let (status, body) = self
            .send_json(Method::POST, &url, &token, Some(&payload))
            .await?;
        if status != 200 && status != 201 {
            return Err(status_error(status));
        }
        let event = parse_google_event(&body, &self.config.calendar_id)?;
        if event.lifeos_event_id != Some(draft.lifeos_event_id) {
            return Err(CalendarServiceError::Net(NetError::InvalidResponse(
                "inserted event is missing the lifeos_event_id tag".to_owned(),
            )));
        }
        Ok(event)
    }

    async fn patch_event(
        &self,
        user_id: Uuid,
        event_id: &str,
        patch: &EventPatch,
    ) -> Result<CalendarEvent, CalendarServiceError> {
        let tokens = self.access_tokens(user_id).await?;
        let url = self.calendar_path(&format!("/events/{}", encode_query_component(event_id)));
        let payload = to_google_patch_payload(patch);
        let mut last_error = CalendarServiceError::NotFound("calendar event not found".to_owned());
        for token in &tokens {
            match self
                .send_json(Method::PATCH, &url, token, Some(&payload))
                .await
            {
                Ok((200, body)) => {
                    return parse_google_event(&body, &self.config.calendar_id)
                        .map_err(CalendarServiceError::from);
                }
                Ok((status, _)) => last_error = status_error(status),
                Err(error) => last_error = error,
            }
        }
        Err(last_error)
    }

    async fn delete_event(
        &self,
        user_id: Uuid,
        event_id: &str,
    ) -> Result<(), CalendarServiceError> {
        let tokens = self.access_tokens(user_id).await?;
        let url = self.calendar_path(&format!("/events/{}", encode_query_component(event_id)));
        let mut last_error = CalendarServiceError::NotFound("calendar event not found".to_owned());
        for token in &tokens {
            match self.send_json(Method::DELETE, &url, token, None).await {
                Ok((200 | 204, _)) => return Ok(()),
                Ok((status, _)) => last_error = status_error(status),
                Err(error) => last_error = error,
            }
        }
        Err(last_error)
    }
}
