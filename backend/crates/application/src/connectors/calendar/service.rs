//! Calendar sync use-case service (TASK-205B; Doc 02 §2.4):
//! - Google Calendar OAuth connect/status through the vaulted credentials,
//! - read-through freebusy + event window for the Horizon timeline,
//! - idempotent write of approved `calendar_proposals` with the deterministic
//!   `lifeos_event_id = lifeos:<proposal_id>` tag,
//! - **Ownership Guardrail** on every update/delete/cleanup path: external
//!   events without `lifeos_event_id` are refused (mapped to HTTP 403).

use std::sync::Arc;

use crate::connectors::ports::ConnectorClock;
use chrono::{DateTime, Duration, Utc};
use lifeos_domain::connectors::calendar::{
    ensure_owned, BusyInterval, CalendarEvent, EventPatch, LifeOsEventId, NewCalendarEvent,
    OwnershipViolation,
};
use uuid::Uuid;

use super::error::CalendarServiceError;
use super::ports::{
    CalendarConnection, CalendarConnectionRepository, CalendarOAuth, CalendarOAuthStateStore,
    CalendarProposal, CalendarProposalRepository, CalendarProvider, CalendarRegistrationRepository,
    OAuthTokenSet,
};
use crate::connectors::ports::{ConnectorCredentials, TokenVault};

/// How far back the automated cleanup looks for expired blocks.
pub const CLEANUP_LOOKBACK_DAYS: i64 = 30;

/// Lifetime of a single-use OAuth `state` value (10 minutes, T-P4-01).
pub const OAUTH_STATE_TTL_SECS: i64 = 600;

/// All ports the calendar service depends on (Doc 06 §2.2).
pub struct CalendarPorts {
    /// Provider adapter (Google Calendar API v3).
    pub provider: Arc<dyn CalendarProvider>,
    /// Google OAuth2 authorization-code/refresh client.
    pub oauth: Arc<dyn CalendarOAuth>,
    /// `mcp_servers` Google registration persistence.
    pub registrations: Arc<dyn CalendarRegistrationRepository>,
    /// Server-side single-use OAuth state persistence.
    pub oauth_states: Arc<dyn CalendarOAuthStateStore>,
    /// Connection metadata shown by the status endpoint.
    pub connections: Arc<dyn CalendarConnectionRepository>,
    /// `calendar_proposals` persistence.
    pub proposals: Arc<dyn CalendarProposalRepository>,
    /// AES-256-GCM credential vault.
    pub vault: Arc<dyn TokenVault>,
    /// Injected clock.
    pub clock: Arc<dyn ConnectorClock>,
}

/// Authorization URL plus the single-use state nonce and its expiry.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AuthorizationUrl {
    /// Google consent URL the client opens.
    pub url: String,
    /// High-entropy single-use CSRF state token echoed back to the callback.
    pub state: String,
    /// Expiry of the state token (10 minutes after issue).
    pub expires_at: DateTime<Utc>,
}

/// Connection status of the user's Google Calendar registration.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct GoogleCalendarStatus {
    /// Whether encrypted credentials are stored for this user.
    pub connected: bool,
    /// Google account email, when known.
    pub email: Option<String>,
    /// Synced Google calendar id (`primary` by default).
    pub calendar_id: Option<String>,
    /// When the account was connected (or reconnected).
    pub connected_at: Option<DateTime<Utc>>,
    /// When the calendar was last synced.
    pub last_sync_at: Option<DateTime<Utc>>,
    /// Whether the stored access token expiry has passed.
    pub token_expired: bool,
    /// Last recorded OAuth/provider error message (never contains tokens).
    pub last_error: Option<String>,
}

impl GoogleCalendarStatus {
    fn disconnected(connection: Option<CalendarConnection>) -> Self {
        let connection = connection.unwrap_or_default();
        Self {
            connected: false,
            email: connection.email,
            calendar_id: connection.calendar_id,
            connected_at: connection.connected_at,
            last_sync_at: connection.last_sync_at,
            token_expired: false,
            last_error: connection.last_error,
        }
    }
}

/// Read-through Horizon window: busy blocks plus provider events.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CalendarWindow {
    /// Busy blocks from `freebusy.query`.
    pub busy: Vec<BusyInterval>,
    /// Events in the window (owned and external).
    pub events: Vec<CalendarEvent>,
}

/// Kind of one deduped timeline entry (A6).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TimelineKind {
    /// LifeOS-owned event (`lifeos_event_id` present).
    Owned,
    /// External provider event without LifeOS ownership.
    External,
    /// Free/busy block not covered by an event.
    Busy,
    /// Pending/approved calendar proposal not yet written.
    Proposal,
}

impl TimelineKind {
    /// Stable wire label.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Owned => "owned",
            Self::External => "external",
            Self::Busy => "busy",
            Self::Proposal => "proposal",
        }
    }
}

/// One deduped calendar timeline entry (A6).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TimelineEntry {
    /// Stable entry id.
    pub id: String,
    /// Entry kind.
    pub kind: TimelineKind,
    /// Display title (never empty).
    pub title: String,
    /// Start instant.
    pub start: DateTime<Utc>,
    /// End instant.
    pub end: DateTime<Utc>,
    /// Calendar id, when known.
    pub calendar_id: Option<String>,
    /// All-day event flag.
    pub all_day: bool,
    /// Optional location.
    pub location: Option<String>,
    /// Optional notes/rationale.
    pub notes: Option<String>,
    /// Whether the entry is a LifeOS-owned editable event.
    pub editable: bool,
    /// Optional color key hint.
    pub color_key: Option<String>,
}

/// Provider availability for the timeline response (A6/A7).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct TimelineProviderStatus {
    /// Google Calendar connected state.
    pub google_connected: bool,
    /// Apple Calendar allowed flag (native bridge supplied by the client).
    pub apple_allowed: bool,
}

/// Deduped timeline response (A6).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CalendarTimeline {
    /// Generation instant.
    pub generated_at: DateTime<Utc>,
    /// Provider availability snapshot.
    pub provider_status: TimelineProviderStatus,
    /// All-day entries (also present in `entries` with `all_day = true`).
    pub all_day_events: Vec<TimelineEntry>,
    /// Deduped timeline entries ordered by start.
    pub entries: Vec<TimelineEntry>,
}

/// Outcome of one approved proposal written to the calendar.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ScheduledEvent {
    /// The created (or idempotently reused) provider event.
    pub event: CalendarEvent,
    /// Source proposal id.
    pub proposal_id: Uuid,
}

/// Outcome counts of one automated cleanup run.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct CleanupSummary {
    /// Expired LifeOS-owned events deleted.
    pub deleted: u64,
}

/// Calendar write/read use-case service.
pub struct CalendarService {
    ports: CalendarPorts,
}

impl CalendarService {
    /// Builds the service from its ports.
    #[must_use]
    pub fn new(ports: CalendarPorts) -> Self {
        Self { ports }
    }

    /// Issues a high-entropy single-use `state` bound to `user_id` (10-minute
    /// TTL) and builds the Google consent URL that embeds it (T-P4-01).
    pub async fn authorization_url(
        &self,
        user_id: Uuid,
    ) -> Result<AuthorizationUrl, CalendarServiceError> {
        // 2 × 128-bit random UUIDs => 64 hex chars of high-entropy state.
        let state = format!("{}{}", Uuid::new_v4().simple(), Uuid::new_v4().simple());
        let now = self.ports.clock.now();
        let expires_at = now + Duration::seconds(OAUTH_STATE_TTL_SECS);
        self.ports
            .oauth_states
            .save(user_id, &state, expires_at, now)
            .await?;
        let url = self.ports.oauth.authorization_url(user_id, &state)?;
        Ok(AuthorizationUrl {
            url,
            state,
            expires_at,
        })
    }

    /// Completes the OAuth code exchange for the authenticated native flow:
    /// consumes the single-use state, verifies it belongs to `user_id`, stores
    /// the encrypted credentials and records the connection metadata.
    pub async fn complete_oauth(
        &self,
        user_id: Uuid,
        code: &str,
        state: &str,
    ) -> Result<GoogleCalendarStatus, CalendarServiceError> {
        let code = code.trim();
        if code.is_empty() {
            return Err(CalendarServiceError::Validation(
                "authorization code must not be empty".to_owned(),
            ));
        }
        let state = state.trim();
        if state.is_empty() {
            return Err(CalendarServiceError::InvalidState);
        }
        let now = self.ports.clock.now();
        let bound_user = self.ports.oauth_states.consume(state, now).await?;
        if bound_user != user_id {
            return Err(CalendarServiceError::InvalidState);
        }
        let tokens = exchange_code(&*self.ports.oauth, code).await?;
        self.store_credentials(user_id, &tokens, now).await?;
        self.status(user_id).await
    }

    /// Completes the browser-facing GET callback flow (no bearer JWT):
    /// handles `error=access_denied`, missing state/code, state validation and
    /// the code exchange with structured error codes (T-P4-01).
    pub async fn complete_oauth_browser(
        &self,
        code: Option<&str>,
        state: Option<&str>,
        error: Option<&str>,
    ) -> Result<GoogleCalendarStatus, CalendarServiceError> {
        if let Some(error) = error.map(str::trim).filter(|value| !value.is_empty()) {
            return if error == "access_denied" {
                Err(CalendarServiceError::AccessDenied)
            } else {
                Err(CalendarServiceError::OAuthExchangeFailed(format!(
                    "google returned error={error}"
                )))
            };
        }
        let Some(state) = state.map(str::trim).filter(|value| !value.is_empty()) else {
            return Err(CalendarServiceError::InvalidState);
        };
        let Some(code) = code.map(str::trim).filter(|value| !value.is_empty()) else {
            return Err(CalendarServiceError::Validation(
                "authorization code is missing from the callback".to_owned(),
            ));
        };
        let now = self.ports.clock.now();
        let user_id = self.ports.oauth_states.consume(state, now).await?;
        let tokens = exchange_code(&*self.ports.oauth, code).await?;
        self.store_credentials(user_id, &tokens, now).await?;
        self.status(user_id).await
    }

    /// Disconnects Google Calendar: best-effort token revocation at Google,
    /// clears the vault entry, deletes the registration row and connection
    /// metadata.
    pub async fn disconnect(
        &self,
        user_id: Uuid,
    ) -> Result<GoogleCalendarStatus, CalendarServiceError> {
        if let Some(connector_id) = self.ports.registrations.find(user_id).await? {
            if let Some(stored) = self.ports.vault.load(user_id, connector_id).await? {
                let token = stored
                    .refresh_token
                    .as_deref()
                    .filter(|value| !value.is_empty())
                    .unwrap_or(stored.api_token.as_str());
                if !token.is_empty() {
                    // Best effort: a provider revoke failure must not block
                    // local disconnect.
                    let _ = self.ports.oauth.revoke(token).await;
                }
            }
            self.ports.vault.delete(user_id, connector_id).await?;
            self.ports.registrations.delete(user_id).await?;
        }
        self.ports.connections.clear(user_id).await?;
        Ok(GoogleCalendarStatus::disconnected(None))
    }

    /// Stores the encrypted tokens on the user's Google registration and
    /// records connection metadata.
    async fn store_credentials(
        &self,
        user_id: Uuid,
        tokens: &OAuthTokenSet,
        now: DateTime<Utc>,
    ) -> Result<(), CalendarServiceError> {
        let connector_id = self.ports.registrations.ensure(user_id).await?;
        let credentials = ConnectorCredentials {
            workspace_tag: "google_calendar".to_owned(),
            pillar_key: "time_focus".to_owned(),
            api_token: tokens.access_token.clone(),
            refresh_token: tokens.refresh_token.clone(),
            expires_at_unix: Some(tokens.expires_at_unix),
            webhook_secret: String::new(),
            team_id: "primary".to_owned(),
            list_ids: Vec::new(),
            webhook_endpoint: None,
            oauth_client_id: None,
            oauth_client_secret: None,
        };
        self.ports
            .vault
            .store(user_id, connector_id, &credentials)
            .await?;
        self.ports
            .connections
            .upsert_connected(user_id, tokens.email.as_deref(), Some("primary"), now)
            .await?;
        Ok(())
    }

    /// Reports whether the user has stored, non-empty Google credentials plus
    /// the connection metadata (email, calendar id, timestamps, expiry, last
    /// error).
    pub async fn status(
        &self,
        user_id: Uuid,
    ) -> Result<GoogleCalendarStatus, CalendarServiceError> {
        let connection = self.ports.connections.get(user_id).await?;
        let Some(connector_id) = self.ports.registrations.find(user_id).await? else {
            return Ok(GoogleCalendarStatus::disconnected(connection));
        };
        let credentials = self.ports.vault.load(user_id, connector_id).await?;
        let now_unix = self.ports.clock.now().timestamp();
        let (connected, token_expired) = match credentials {
            Some(stored) => {
                let connected = !stored.api_token.is_empty() || stored.refresh_token.is_some();
                let expired = connected
                    && stored
                        .expires_at_unix
                        .is_some_and(|expiry| expiry <= now_unix);
                (connected, expired)
            }
            None => (false, false),
        };
        let connection = connection.unwrap_or_default();
        Ok(GoogleCalendarStatus {
            connected,
            email: connection.email,
            calendar_id: connection.calendar_id,
            connected_at: connection.connected_at,
            last_sync_at: connection.last_sync_at,
            token_expired,
            last_error: connection.last_error,
        })
    }

    /// Read-through Horizon window: busy blocks plus provider events inside
    /// `[start, end)`.
    pub async fn window(
        &self,
        user_id: Uuid,
        start: DateTime<Utc>,
        end: DateTime<Utc>,
    ) -> Result<CalendarWindow, CalendarServiceError> {
        validate_range(start, end)?;
        let busy = self
            .ports
            .provider
            .freebusy_query(user_id, start, end)
            .await?;
        let events = self.ports.provider.list_events(user_id, start, end).await?;
        Ok(CalendarWindow { busy, events })
    }

    /// Builds the deduped Horizon calendar timeline (A6): merges owned and
    /// external events, suppress duplicate events/busy blocks, fills missing
    /// titles, preserves all-day events, and surfaces pending/approved
    /// proposals not yet written to the calendar.
    pub async fn timeline(
        &self,
        user_id: Uuid,
        start: DateTime<Utc>,
        end: DateTime<Utc>,
    ) -> Result<CalendarTimeline, CalendarServiceError> {
        validate_range(start, end)?;
        let status = self.status(user_id).await?;
        let window = if status.connected {
            self.window(user_id, start, end).await?
        } else {
            CalendarWindow {
                busy: Vec::new(),
                events: Vec::new(),
            }
        };
        let proposals = self
            .ports
            .proposals
            .list_window(user_id, start, end)
            .await?;
        Ok(build_timeline(
            &window.events,
            &window.busy,
            &proposals,
            TimelineProviderStatus {
                google_connected: status.connected,
                apple_allowed: false,
            },
            self.ports.clock.now(),
        ))
    }

    /// Writes one approved proposal to the calendar. The `lifeos_event_id` is
    /// deterministic (`lifeos:<proposal_id>`), so retries return the existing
    /// event instead of inserting a duplicate (Doc 06 §2.3-5).
    pub async fn schedule_proposal(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<ScheduledEvent, CalendarServiceError> {
        let proposal = self
            .ports
            .proposals
            .find(user_id, proposal_id)
            .await?
            .ok_or_else(|| {
                CalendarServiceError::NotFound("calendar proposal not found".to_owned())
            })?;
        if proposal.status != "approved" {
            return Err(CalendarServiceError::Validation(
                "only approved calendar proposals can be written to the calendar".to_owned(),
            ));
        }
        if let (Some(external_id), Some(_)) =
            (&proposal.external_event_id, &proposal.lifeos_event_id)
        {
            let event = self.ports.provider.get_event(user_id, external_id).await?;
            return Ok(ScheduledEvent { event, proposal_id });
        }
        let lifeos_event_id = proposal.lifeos_event_id.map_or_else(
            || LifeOsEventId::from_proposal(proposal.id),
            LifeOsEventId::from_uuid,
        );
        let draft = NewCalendarEvent {
            lifeos_event_id,
            title: proposal.title.clone(),
            start: proposal.proposed_start,
            end: proposal.proposed_end,
            notes: proposal.rationale.clone(),
            location: None,
            all_day: false,
        };
        draft.validate()?;
        let event = self.ports.provider.insert_event(user_id, &draft).await?;
        if let Some(provider_event_id) = &event.provider_event_id {
            self.ports
                .proposals
                .stamp_external_event(
                    user_id,
                    proposal_id,
                    provider_event_id,
                    lifeos_event_id.as_uuid(),
                )
                .await?;
        }
        Ok(ScheduledEvent { event, proposal_id })
    }

    /// Updates a LifeOS-owned event. External events are refused by the
    /// Ownership Guardrail before any provider mutation is sent.
    pub async fn update_owned_event(
        &self,
        user_id: Uuid,
        event_id: &str,
        patch: &EventPatch,
    ) -> Result<CalendarEvent, CalendarServiceError> {
        if patch.is_empty() {
            return Err(CalendarServiceError::Validation(
                "at least one field must be patched".to_owned(),
            ));
        }
        if let (Some(start), Some(end)) = (patch.start, patch.end) {
            validate_range(start, end)?;
        }
        let current = self.ports.provider.get_event(user_id, event_id).await?;
        ensure_owned(&current)?;
        let patched = self
            .ports
            .provider
            .patch_event(user_id, event_id, patch)
            .await?;
        patched.validate()?;
        Ok(patched)
    }

    /// Deletes a LifeOS-owned event. External events are refused by the
    /// Ownership Guardrail before any provider mutation is sent.
    pub async fn delete_owned_event(
        &self,
        user_id: Uuid,
        event_id: &str,
    ) -> Result<(), CalendarServiceError> {
        let current = self.ports.provider.get_event(user_id, event_id).await?;
        ensure_owned(&current)?;
        self.ports.provider.delete_event(user_id, event_id).await?;
        Ok(())
    }

    /// Automated cleanup of blocks that ended before `cutoff`.
    ///
    /// The cleanup attempts a delete on every expired block; the Ownership
    /// Guardrail rejects any external event without `lifeos_event_id`. When
    /// at least one such refusal happens the call fails with
    /// [`CalendarServiceError::Guardrail`] (HTTP 403 at the edge) — TASK-205B
    /// acceptance criterion 1.
    pub async fn cleanup_expired_blocks(
        &self,
        user_id: Uuid,
        cutoff: DateTime<Utc>,
    ) -> Result<CleanupSummary, CalendarServiceError> {
        let lookback = cutoff - Duration::days(CLEANUP_LOOKBACK_DAYS);
        let events = self
            .ports
            .provider
            .list_events(user_id, lookback, cutoff)
            .await?;
        let mut deleted = 0_u64;
        let mut refusal: Option<OwnershipViolation> = None;
        for event in &events {
            if event.end > cutoff {
                continue;
            }
            match ensure_owned(event) {
                Ok(()) => {
                    if let Some(provider_event_id) = &event.provider_event_id {
                        self.ports
                            .provider
                            .delete_event(user_id, provider_event_id)
                            .await?;
                        deleted += 1;
                    }
                }
                Err(violation) => {
                    if refusal.is_none() {
                        refusal = Some(violation);
                    }
                }
            }
        }
        if let Some(violation) = refusal {
            return Err(CalendarServiceError::Guardrail(violation));
        }
        Ok(CleanupSummary { deleted })
    }
}

#[allow(clippy::too_many_lines)] // linear event/busy/proposal timeline merge
fn build_timeline(
    events: &[CalendarEvent],
    busy: &[BusyInterval],
    proposals: &[CalendarProposal],
    provider_status: TimelineProviderStatus,
    generated_at: DateTime<Utc>,
) -> CalendarTimeline {
    let mut entries: Vec<TimelineEntry> = Vec::new();
    let mut seen_keys: std::collections::HashSet<String> = std::collections::HashSet::new();
    let mut seen_provider_ids: std::collections::HashSet<String> = std::collections::HashSet::new();

    // Prefer LifeOS-owned records when both variants arrive for one provider
    // id (e.g. the events list and an ownership-tagged duplicate).
    let mut ordered: Vec<&CalendarEvent> = events.iter().collect();
    ordered.sort_by_key(|event| {
        event.kind() != lifeos_domain::connectors::calendar::CalendarEventKind::LifeOsOwned
    });
    for event in ordered {
        if let Some(provider_id) = event.provider_event_id.as_deref() {
            if seen_provider_ids.contains(provider_id) {
                continue;
            }
        }
        let owned =
            event.kind() == lifeos_domain::connectors::calendar::CalendarEventKind::LifeOsOwned;
        let title = clean_title(&event.title, "Untitled event");
        let key = dedupe_key(event, &title);
        if !seen_keys.insert(key) {
            continue;
        }
        if let Some(provider_id) = &event.provider_event_id {
            seen_provider_ids.insert(provider_id.clone());
        }
        let kind = if owned {
            TimelineKind::Owned
        } else {
            TimelineKind::External
        };
        let id = entry_id(event, kind);
        entries.push(TimelineEntry {
            id,
            kind,
            title,
            start: event.start,
            end: event.end,
            calendar_id: event.calendar_id.clone(),
            all_day: event.all_day,
            location: event.location.clone(),
            notes: event.notes.clone(),
            editable: owned,
            color_key: Some(kind.as_str().to_owned()),
        });
    }

    // Busy blocks are kept only when no event covers them; duplicates merge.
    let mut seen_busy: std::collections::HashSet<(Option<String>, DateTime<Utc>, DateTime<Utc>)> =
        std::collections::HashSet::new();
    for interval in busy {
        if interval.end <= interval.start {
            continue;
        }
        if entries
            .iter()
            .any(|entry| entry.start < interval.end && entry.end > interval.start)
        {
            continue;
        }
        if !seen_busy.insert((interval.calendar_id.clone(), interval.start, interval.end)) {
            continue;
        }
        let calendar = interval
            .calendar_id
            .clone()
            .unwrap_or_else(|| "primary".to_owned());
        entries.push(TimelineEntry {
            id: format!(
                "busy:{calendar}:{}:{}",
                interval.start.timestamp_millis(),
                interval.end.timestamp_millis()
            ),
            kind: TimelineKind::Busy,
            title: "Busy".to_owned(),
            start: interval.start,
            end: interval.end,
            calendar_id: interval.calendar_id.clone(),
            all_day: false,
            location: None,
            notes: None,
            editable: false,
            color_key: Some("busy".to_owned()),
        });
    }

    // Proposals not yet materialized as owned events.
    for proposal in proposals {
        if proposal.status == "dismissed" {
            continue;
        }
        let already_written = entries.iter().any(|entry| {
            entry.kind == TimelineKind::Owned
                && ((proposal
                    .lifeos_event_id
                    .is_some_and(|id| entry.id == LifeOsEventId::from_uuid(id).tag()))
                    || (proposal
                        .external_event_id
                        .as_deref()
                        .is_some_and(|external| entry.id == external))
                    || (entry.start == proposal.proposed_start
                        && entry.end == proposal.proposed_end
                        && entry.title == clean_title(&proposal.title, "Untitled event")))
        });
        if already_written {
            continue;
        }
        let title = clean_title(&proposal.title, "Untitled event");
        entries.push(TimelineEntry {
            id: format!("proposal:{}", proposal.id),
            kind: TimelineKind::Proposal,
            title,
            start: proposal.proposed_start,
            end: proposal.proposed_end,
            calendar_id: None,
            all_day: false,
            location: None,
            notes: proposal.rationale.clone(),
            editable: false,
            color_key: Some("proposal".to_owned()),
        });
    }

    entries.sort_by(|left, right| {
        left.start
            .cmp(&right.start)
            .then_with(|| left.end.cmp(&right.end))
            .then_with(|| left.id.cmp(&right.id))
    });
    let all_day_events: Vec<TimelineEntry> = entries
        .iter()
        .filter(|entry| entry.all_day)
        .cloned()
        .collect();
    CalendarTimeline {
        generated_at,
        provider_status,
        all_day_events,
        entries,
    }
}

fn clean_title(raw: &str, fallback: &str) -> String {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        fallback.to_owned()
    } else {
        trimmed.to_owned()
    }
}

fn dedupe_key(event: &CalendarEvent, title: &str) -> String {
    if let Some(tag) = &event.lifeos_event_id {
        return format!("lifeos:{}", tag.tag());
    }
    if let Some(provider_id) = &event.provider_event_id {
        return format!("provider:{provider_id}");
    }
    format!(
        "content:{}:{}:{}:{}",
        title.to_ascii_lowercase(),
        event.start.timestamp_millis(),
        event.end.timestamp_millis(),
        event.all_day
    )
}

fn entry_id(event: &CalendarEvent, kind: TimelineKind) -> String {
    if let Some(tag) = &event.lifeos_event_id {
        return tag.tag();
    }
    if let Some(provider_id) = &event.provider_event_id {
        return provider_id.clone();
    }
    let calendar = event.calendar_id.as_deref().unwrap_or("primary");
    let suffix = if kind == TimelineKind::Owned {
        "owned"
    } else {
        "external"
    };
    format!(
        "{suffix}:{calendar}:{}:{}",
        event.start.timestamp_millis(),
        event.end.timestamp_millis()
    )
}

fn validate_range(start: DateTime<Utc>, end: DateTime<Utc>) -> Result<(), CalendarServiceError> {
    if end <= start {
        return Err(CalendarServiceError::Validation(
            "end_iso must be after start_iso".to_owned(),
        ));
    }
    Ok(())
}

/// Maps every code-exchange failure to the stable `oauth_exchange_failed`
/// code (except missing configuration, which stays `config_missing`).
async fn exchange_code(
    oauth: &dyn CalendarOAuth,
    code: &str,
) -> Result<OAuthTokenSet, CalendarServiceError> {
    oauth
        .exchange_code(code)
        .await
        .map_err(|error| match error {
            CalendarServiceError::ConfigMissing => CalendarServiceError::ConfigMissing,
            CalendarServiceError::OAuthExchangeFailed(reason) => {
                CalendarServiceError::OAuthExchangeFailed(reason)
            }
            other => CalendarServiceError::OAuthExchangeFailed(other.to_string()),
        })
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::sync::Mutex;

    use async_trait::async_trait;
    use chrono::TimeZone;
    use lifeos_domain::connectors::{AuthError, NetError};

    use super::*;
    use crate::connectors::calendar::ports::{CalendarProposal, OAuthTokenSet};

    #[derive(Default)]
    struct FakeProvider {
        events: Mutex<Vec<CalendarEvent>>,
        inserted: Mutex<Vec<NewCalendarEvent>>,
        patched: Mutex<Vec<(String, EventPatch)>>,
        deleted: Mutex<Vec<String>>,
        busy: Mutex<Vec<BusyInterval>>,
    }

    impl FakeProvider {
        fn with_events(events: Vec<CalendarEvent>) -> Self {
            Self {
                events: Mutex::new(events),
                ..Self::default()
            }
        }
    }

    #[async_trait]
    impl CalendarProvider for FakeProvider {
        async fn list_events(
            &self,
            _user_id: Uuid,
            start: DateTime<Utc>,
            end: DateTime<Utc>,
        ) -> Result<Vec<CalendarEvent>, CalendarServiceError> {
            Ok(self
                .events
                .lock()
                .unwrap()
                .iter()
                .filter(|event| event.end > start && event.start < end)
                .cloned()
                .collect())
        }

        async fn get_event(
            &self,
            _user_id: Uuid,
            event_id: &str,
        ) -> Result<CalendarEvent, CalendarServiceError> {
            self.events
                .lock()
                .unwrap()
                .iter()
                .find(|event| event.provider_event_id.as_deref() == Some(event_id))
                .cloned()
                .ok_or_else(|| CalendarServiceError::NotFound("event not found".to_owned()))
        }

        async fn freebusy_query(
            &self,
            _user_id: Uuid,
            _start: DateTime<Utc>,
            _end: DateTime<Utc>,
        ) -> Result<Vec<BusyInterval>, CalendarServiceError> {
            Ok(self.busy.lock().unwrap().clone())
        }

        async fn insert_event(
            &self,
            _user_id: Uuid,
            draft: &NewCalendarEvent,
        ) -> Result<CalendarEvent, CalendarServiceError> {
            self.inserted.lock().unwrap().push(draft.clone());
            let event = CalendarEvent {
                provider_event_id: Some(format!("google-{}", self.inserted.lock().unwrap().len())),
                calendar_id: Some("primary".to_owned()),
                lifeos_event_id: Some(draft.lifeos_event_id),
                title: draft.title.clone(),
                start: draft.start,
                end: draft.end,
                notes: draft.notes.clone(),
                location: draft.location.clone(),
                all_day: draft.all_day,
            };
            self.events.lock().unwrap().push(event.clone());
            Ok(event)
        }

        async fn patch_event(
            &self,
            _user_id: Uuid,
            event_id: &str,
            patch: &EventPatch,
        ) -> Result<CalendarEvent, CalendarServiceError> {
            self.patched
                .lock()
                .unwrap()
                .push((event_id.to_owned(), patch.clone()));
            let mut events = self.events.lock().unwrap();
            let event = events
                .iter_mut()
                .find(|event| event.provider_event_id.as_deref() == Some(event_id))
                .ok_or_else(|| CalendarServiceError::NotFound("event not found".to_owned()))?;
            if let Some(title) = &patch.title {
                event.title.clone_from(title);
            }
            if let Some(start) = patch.start {
                event.start = start;
            }
            if let Some(end) = patch.end {
                event.end = end;
            }
            if let Some(notes) = &patch.notes {
                event.notes = Some(notes.clone());
            }
            Ok(event.clone())
        }

        async fn delete_event(
            &self,
            _user_id: Uuid,
            event_id: &str,
        ) -> Result<(), CalendarServiceError> {
            self.deleted.lock().unwrap().push(event_id.to_owned());
            Ok(())
        }
    }

    struct FakeOAuth {
        exchanged: Mutex<Vec<String>>,
        revoked: Mutex<Vec<String>>,
        fail_exchange: bool,
    }

    impl FakeOAuth {
        fn new() -> Self {
            Self {
                exchanged: Mutex::new(Vec::new()),
                revoked: Mutex::new(Vec::new()),
                fail_exchange: false,
            }
        }
    }

    #[async_trait]
    impl CalendarOAuth for FakeOAuth {
        fn authorization_url(
            &self,
            _user_id: Uuid,
            state: &str,
        ) -> Result<String, CalendarServiceError> {
            Ok(format!(
                "https://accounts.google.test/o/oauth2/auth?state={state}"
            ))
        }

        async fn exchange_code(&self, code: &str) -> Result<OAuthTokenSet, CalendarServiceError> {
            self.exchanged.lock().unwrap().push(code.to_owned());
            if self.fail_exchange {
                return Err(CalendarServiceError::OAuthExchangeFailed(
                    "stub provider failure".to_owned(),
                ));
            }
            Ok(OAuthTokenSet {
                access_token: "access-token".to_owned(),
                refresh_token: Some("refresh-token".to_owned()),
                expires_at_unix: 1_900_000_000,
                email: Some("time.focus@example.com".to_owned()),
            })
        }

        async fn refresh(
            &self,
            _credentials: &ConnectorCredentials,
            _now: DateTime<Utc>,
        ) -> Result<OAuthTokenSet, CalendarServiceError> {
            Err(CalendarServiceError::Net(NetError::Timeout))
        }

        async fn revoke(&self, token: &str) -> Result<(), CalendarServiceError> {
            self.revoked.lock().unwrap().push(token.to_owned());
            Ok(())
        }
    }

    struct FakeRegistrations;

    #[async_trait]
    impl CalendarRegistrationRepository for FakeRegistrations {
        async fn ensure(&self, _user_id: Uuid) -> Result<Uuid, CalendarServiceError> {
            Ok(Uuid::from_u128(42))
        }

        async fn find(&self, _user_id: Uuid) -> Result<Option<Uuid>, CalendarServiceError> {
            Ok(Some(Uuid::from_u128(42)))
        }

        async fn delete(&self, _user_id: Uuid) -> Result<bool, CalendarServiceError> {
            Ok(true)
        }
    }

    #[derive(Default)]
    struct FakeStateStore {
        states: Mutex<Vec<(String, Uuid, DateTime<Utc>, bool)>>,
    }

    #[async_trait]
    impl CalendarOAuthStateStore for FakeStateStore {
        async fn save(
            &self,
            user_id: Uuid,
            state: &str,
            expires_at: DateTime<Utc>,
            _now: DateTime<Utc>,
        ) -> Result<(), CalendarServiceError> {
            self.states
                .lock()
                .unwrap()
                .push((state.to_owned(), user_id, expires_at, false));
            Ok(())
        }

        async fn consume(
            &self,
            state: &str,
            now: DateTime<Utc>,
        ) -> Result<Uuid, CalendarServiceError> {
            let mut states = self.states.lock().unwrap();
            let Some(entry) = states.iter_mut().find(|entry| entry.0 == state) else {
                return Err(CalendarServiceError::InvalidState);
            };
            if entry.3 {
                return Err(CalendarServiceError::InvalidState);
            }
            if entry.2 <= now {
                return Err(CalendarServiceError::StateExpired);
            }
            entry.3 = true;
            Ok(entry.1)
        }
    }

    #[derive(Default)]
    struct FakeConnections {
        connections: Mutex<std::collections::HashMap<Uuid, CalendarConnection>>,
    }

    #[async_trait]
    impl CalendarConnectionRepository for FakeConnections {
        async fn upsert_connected(
            &self,
            user_id: Uuid,
            email: Option<&str>,
            calendar_id: Option<&str>,
            now: DateTime<Utc>,
        ) -> Result<(), CalendarServiceError> {
            self.connections.lock().unwrap().insert(
                user_id,
                CalendarConnection {
                    email: email.map(str::to_owned),
                    calendar_id: calendar_id.map(str::to_owned),
                    connected_at: Some(now),
                    last_sync_at: None,
                    last_error: None,
                },
            );
            Ok(())
        }

        async fn get(
            &self,
            user_id: Uuid,
        ) -> Result<Option<CalendarConnection>, CalendarServiceError> {
            Ok(self.connections.lock().unwrap().get(&user_id).cloned())
        }

        async fn clear(&self, user_id: Uuid) -> Result<(), CalendarServiceError> {
            self.connections.lock().unwrap().remove(&user_id);
            Ok(())
        }

        async fn mark_synced(
            &self,
            user_id: Uuid,
            now: DateTime<Utc>,
        ) -> Result<(), CalendarServiceError> {
            if let Some(connection) = self.connections.lock().unwrap().get_mut(&user_id) {
                connection.last_sync_at = Some(now);
            }
            Ok(())
        }

        async fn record_error(
            &self,
            user_id: Uuid,
            message: Option<&str>,
        ) -> Result<(), CalendarServiceError> {
            if let Some(connection) = self.connections.lock().unwrap().get_mut(&user_id) {
                connection.last_error = message.map(str::to_owned);
            }
            Ok(())
        }
    }

    #[derive(Default)]
    struct FakeProposals {
        proposals: Mutex<Vec<CalendarProposal>>,
        stamps: Mutex<Vec<(Uuid, Uuid, String, Uuid)>>,
    }

    #[async_trait]
    impl CalendarProposalRepository for FakeProposals {
        async fn find(
            &self,
            user_id: Uuid,
            proposal_id: Uuid,
        ) -> Result<Option<CalendarProposal>, CalendarServiceError> {
            Ok(self
                .proposals
                .lock()
                .unwrap()
                .iter()
                .find(|proposal| proposal.id == proposal_id && proposal.user_id == user_id)
                .cloned())
        }

        async fn list_window(
            &self,
            user_id: Uuid,
            start: DateTime<Utc>,
            end: DateTime<Utc>,
        ) -> Result<Vec<CalendarProposal>, CalendarServiceError> {
            Ok(self
                .proposals
                .lock()
                .unwrap()
                .iter()
                .filter(|proposal| {
                    proposal.user_id == user_id
                        && proposal.proposed_start < end
                        && proposal.proposed_end > start
                })
                .cloned()
                .collect())
        }

        async fn stamp_external_event(
            &self,
            user_id: Uuid,
            proposal_id: Uuid,
            external_event_id: &str,
            lifeos_event_id: Uuid,
        ) -> Result<(), CalendarServiceError> {
            self.stamps.lock().unwrap().push((
                user_id,
                proposal_id,
                external_event_id.to_owned(),
                lifeos_event_id,
            ));
            for proposal in self.proposals.lock().unwrap().iter_mut() {
                if proposal.id == proposal_id && proposal.user_id == user_id {
                    proposal.external_event_id = Some(external_event_id.to_owned());
                    proposal.lifeos_event_id = Some(lifeos_event_id);
                }
            }
            Ok(())
        }
    }

    #[derive(Default)]
    struct FakeVault {
        stored: Mutex<Vec<ConnectorCredentials>>,
    }

    #[async_trait]
    impl TokenVault for FakeVault {
        async fn store(
            &self,
            _user_id: Uuid,
            _connector_id: Uuid,
            credentials: &ConnectorCredentials,
        ) -> Result<(), AuthError> {
            self.stored.lock().unwrap().push(credentials.clone());
            Ok(())
        }

        async fn load(
            &self,
            _user_id: Uuid,
            _connector_id: Uuid,
        ) -> Result<Option<ConnectorCredentials>, AuthError> {
            Ok(self.stored.lock().unwrap().last().cloned())
        }

        async fn delete(&self, _user_id: Uuid, _connector_id: Uuid) -> Result<(), AuthError> {
            self.stored.lock().unwrap().clear();
            Ok(())
        }
    }

    struct FixedClock(DateTime<Utc>);

    impl ConnectorClock for FixedClock {
        fn now(&self) -> DateTime<Utc> {
            self.0
        }
    }

    fn at(hour: u32) -> DateTime<Utc> {
        Utc.with_ymd_and_hms(2026, 12, 15, hour, 0, 0).unwrap()
    }

    fn owned_event(id: &str, start_hour: u32) -> CalendarEvent {
        CalendarEvent {
            provider_event_id: Some(id.to_owned()),
            calendar_id: Some("primary".to_owned()),
            lifeos_event_id: Some(LifeOsEventId::from_uuid(Uuid::from_u128(7))),
            title: "LifeOS block".to_owned(),
            start: at(start_hour),
            end: at(start_hour + 1),
            notes: None,
            location: None,
            all_day: false,
        }
    }

    fn external_event(id: &str, start_hour: u32) -> CalendarEvent {
        let mut event = owned_event(id, start_hour);
        event.lifeos_event_id = None;
        event
    }

    type ServiceParts = (
        CalendarService,
        Arc<FakeOAuth>,
        Arc<FakeVault>,
        Arc<FakeStateStore>,
    );

    fn service(provider: Arc<FakeProvider>, proposals: Arc<FakeProposals>) -> ServiceParts {
        let oauth = Arc::new(FakeOAuth::new());
        let vault = Arc::new(FakeVault::default());
        let states = Arc::new(FakeStateStore::default());
        let service = CalendarService::new(CalendarPorts {
            provider,
            oauth: oauth.clone(),
            registrations: Arc::new(FakeRegistrations),
            oauth_states: states.clone(),
            connections: Arc::new(FakeConnections::default()),
            proposals,
            vault: vault.clone(),
            clock: Arc::new(FixedClock(at(12))),
        });
        (service, oauth, vault, states)
    }

    #[tokio::test]
    async fn automated_cleanup_of_external_event_is_rejected() {
        let provider = Arc::new(FakeProvider::with_events(vec![external_event(
            "coworker-meeting",
            9,
        )]));
        let proposals = Arc::new(FakeProposals::default());
        let (service, _, _, _) = service(Arc::clone(&provider), proposals);
        let error = service
            .cleanup_expired_blocks(Uuid::from_u128(1), at(12))
            .await
            .unwrap_err();
        assert!(matches!(error, CalendarServiceError::Guardrail(_)));
        assert_eq!(error_code(&error), "guardrail_not_owner");
        assert!(provider.deleted.lock().unwrap().is_empty());
    }

    fn error_code(error: &CalendarServiceError) -> &'static str {
        match error {
            CalendarServiceError::Guardrail(violation) => violation.code(),
            _ => "not_guardrail",
        }
    }

    #[tokio::test]
    async fn automated_cleanup_deletes_only_expired_owned_events() {
        let provider = Arc::new(FakeProvider::with_events(vec![
            owned_event("owned-stale", 8),
            owned_event("owned-fresh", 11),
        ]));
        let proposals = Arc::new(FakeProposals::default());
        let (service, _, _, _) = service(Arc::clone(&provider), proposals);
        let summary = service
            .cleanup_expired_blocks(Uuid::from_u128(1), at(10))
            .await
            .unwrap();
        assert_eq!(summary.deleted, 1);
        assert_eq!(provider.deleted.lock().unwrap().as_slice(), ["owned-stale"]);
    }

    #[tokio::test]
    async fn update_and_delete_reject_external_event() {
        let provider = Arc::new(FakeProvider::with_events(vec![external_event(
            "coworker-meeting",
            9,
        )]));
        let proposals = Arc::new(FakeProposals::default());
        let (service, _, _, _) = service(Arc::clone(&provider), proposals);

        let patch = EventPatch {
            title: Some("Hijacked".to_owned()),
            ..EventPatch::default()
        };
        let update_error = service
            .update_owned_event(Uuid::from_u128(1), "coworker-meeting", &patch)
            .await
            .unwrap_err();
        assert!(matches!(update_error, CalendarServiceError::Guardrail(_)));

        let delete_error = service
            .delete_owned_event(Uuid::from_u128(1), "coworker-meeting")
            .await
            .unwrap_err();
        assert!(matches!(delete_error, CalendarServiceError::Guardrail(_)));

        assert!(provider.patched.lock().unwrap().is_empty());
        assert!(provider.deleted.lock().unwrap().is_empty());
    }

    #[tokio::test]
    async fn update_and_delete_allow_owned_event() {
        let provider = Arc::new(FakeProvider::with_events(vec![owned_event("owned-1", 9)]));
        let proposals = Arc::new(FakeProposals::default());
        let (service, _, _, _) = service(Arc::clone(&provider), proposals);

        let patch = EventPatch {
            title: Some("Renamed".to_owned()),
            ..EventPatch::default()
        };
        let updated = service
            .update_owned_event(Uuid::from_u128(1), "owned-1", &patch)
            .await
            .unwrap();
        assert_eq!(updated.title, "Renamed");

        service
            .delete_owned_event(Uuid::from_u128(1), "owned-1")
            .await
            .unwrap();
        assert_eq!(provider.deleted.lock().unwrap().as_slice(), ["owned-1"]);
    }

    #[tokio::test]
    async fn approved_proposal_is_written_once_and_stamped() {
        let provider = Arc::new(FakeProvider::default());
        let proposals = Arc::new(FakeProposals::default());
        let proposal_id = Uuid::from_u128(0xabc);
        let user_id = Uuid::from_u128(1);
        proposals.proposals.lock().unwrap().push(CalendarProposal {
            id: proposal_id,
            user_id,
            source_module: "time_focus".to_owned(),
            title: "Car oil change".to_owned(),
            proposed_start: at(14),
            proposed_end: at(15),
            rationale: Some("post-Asr free gap".to_owned()),
            status: "approved".to_owned(),
            external_event_id: None,
            lifeos_event_id: None,
        });
        let (service, _, _, _) = service(Arc::clone(&provider), Arc::clone(&proposals));

        let first = service
            .schedule_proposal(user_id, proposal_id)
            .await
            .unwrap();
        assert_eq!(
            first.event.lifeos_event_id,
            Some(LifeOsEventId::from_proposal(proposal_id))
        );
        assert_eq!(provider.inserted.lock().unwrap().len(), 1);
        let draft = provider.inserted.lock().unwrap()[0].clone();
        assert_eq!(draft.lifeos_event_id.as_uuid(), proposal_id);
        assert_eq!(
            proposals.stamps.lock().unwrap()[0].3,
            proposal_id,
            "stamped lifeos_event_id must be the deterministic proposal UUID"
        );

        let second = service
            .schedule_proposal(user_id, proposal_id)
            .await
            .unwrap();
        assert_eq!(
            second.event.provider_event_id,
            first.event.provider_event_id
        );
        assert_eq!(provider.inserted.lock().unwrap().len(), 1);
    }

    #[tokio::test]
    async fn pending_proposal_is_not_written() {
        let provider = Arc::new(FakeProvider::default());
        let proposals = Arc::new(FakeProposals::default());
        let proposal_id = Uuid::from_u128(0xdef);
        let user_id = Uuid::from_u128(1);
        proposals.proposals.lock().unwrap().push(CalendarProposal {
            id: proposal_id,
            user_id,
            source_module: "time_focus".to_owned(),
            title: "Pending".to_owned(),
            proposed_start: at(14),
            proposed_end: at(15),
            rationale: None,
            status: "pending".to_owned(),
            external_event_id: None,
            lifeos_event_id: None,
        });
        let (service, _, _, _) = service(Arc::clone(&provider), proposals);
        let error = service
            .schedule_proposal(user_id, proposal_id)
            .await
            .unwrap_err();
        assert!(matches!(error, CalendarServiceError::Validation(_)));
        assert!(provider.inserted.lock().unwrap().is_empty());
    }

    #[tokio::test]
    async fn complete_oauth_rejects_mismatched_state_and_stores_tokens() {
        let provider = Arc::new(FakeProvider::default());
        let proposals = Arc::new(FakeProposals::default());
        let (service, oauth, vault, _) = service(provider, proposals);
        let user_id = Uuid::from_u128(9);

        let error = service
            .complete_oauth(user_id, "auth-code", "unknown-state")
            .await
            .unwrap_err();
        assert!(matches!(error, CalendarServiceError::InvalidState));
        assert!(oauth.exchanged.lock().unwrap().is_empty());

        let issued = service.authorization_url(user_id).await.unwrap();
        // Another user presenting the issued state is rejected and the state
        // is burned (single-use).
        let cross_user = service
            .complete_oauth(Uuid::from_u128(10), "auth-code", &issued.state)
            .await
            .unwrap_err();
        assert!(matches!(cross_user, CalendarServiceError::InvalidState));
        assert!(oauth.exchanged.lock().unwrap().is_empty());

        let reissued = service.authorization_url(user_id).await.unwrap();
        let status = service
            .complete_oauth(user_id, "auth-code", &reissued.state)
            .await
            .unwrap();
        assert!(status.connected);
        assert_eq!(status.email.as_deref(), Some("time.focus@example.com"));
        assert_eq!(status.calendar_id.as_deref(), Some("primary"));
        assert!(!status.token_expired);
        assert_eq!(oauth.exchanged.lock().unwrap().as_slice(), ["auth-code"]);
        assert_eq!(vault.stored.lock().unwrap()[0].api_token, "access-token");

        // Replaying the consumed state is rejected.
        let replay = service
            .complete_oauth(user_id, "auth-code", &reissued.state)
            .await
            .unwrap_err();
        assert!(matches!(replay, CalendarServiceError::InvalidState));
        assert_eq!(oauth.exchanged.lock().unwrap().len(), 1);
    }

    #[tokio::test]
    async fn complete_oauth_rejects_expired_state() {
        let provider = Arc::new(FakeProvider::default());
        let proposals = Arc::new(FakeProposals::default());
        let (service, oauth, _, states) = service(provider, proposals);
        let user_id = Uuid::from_u128(11);
        let issued = service.authorization_url(user_id).await.unwrap();
        {
            let mut guard = states.states.lock().unwrap();
            guard[0].2 = at(11);
        }
        let error = service
            .complete_oauth(user_id, "auth-code", &issued.state)
            .await
            .unwrap_err();
        assert!(matches!(error, CalendarServiceError::StateExpired));
        assert!(oauth.exchanged.lock().unwrap().is_empty());
    }

    #[tokio::test]
    async fn browser_callback_handles_denied_error_and_missing_code() {
        let provider = Arc::new(FakeProvider::default());
        let proposals = Arc::new(FakeProposals::default());
        let (service, oauth, _, _) = service(provider, proposals);
        let user_id = Uuid::from_u128(12);

        let denied = service
            .complete_oauth_browser(None, None, Some("access_denied"))
            .await
            .unwrap_err();
        assert!(matches!(denied, CalendarServiceError::AccessDenied));

        let missing_state = service
            .complete_oauth_browser(Some("code"), None, None)
            .await
            .unwrap_err();
        assert!(matches!(missing_state, CalendarServiceError::InvalidState));

        let issued = service.authorization_url(user_id).await.unwrap();
        let missing_code = service
            .complete_oauth_browser(None, Some(&issued.state), None)
            .await
            .unwrap_err();
        assert!(matches!(missing_code, CalendarServiceError::Validation(_)));

        let status = service
            .complete_oauth_browser(Some("browser-code"), Some(&issued.state), None)
            .await
            .unwrap();
        assert!(status.connected);
        assert_eq!(oauth.exchanged.lock().unwrap().as_slice(), ["browser-code"]);
    }

    #[tokio::test]
    async fn disconnect_revokes_tokens_and_clears_status() {
        let provider = Arc::new(FakeProvider::default());
        let proposals = Arc::new(FakeProposals::default());
        let (service, oauth, vault, _) = service(provider, proposals);
        let user_id = Uuid::from_u128(13);
        let issued = service.authorization_url(user_id).await.unwrap();
        service
            .complete_oauth(user_id, "auth-code", &issued.state)
            .await
            .unwrap();
        assert_eq!(vault.stored.lock().unwrap().len(), 1);

        let status = service.disconnect(user_id).await.unwrap();
        assert!(!status.connected);
        assert!(status.email.is_none());
        assert!(vault.stored.lock().unwrap().is_empty());
        assert_eq!(oauth.revoked.lock().unwrap().as_slice(), ["refresh-token"]);

        // Status after disconnect is reported without credentials.
        let after = service.status(user_id).await.unwrap();
        assert!(!after.connected);
        assert!(!after.token_expired);
    }

    #[tokio::test]
    async fn authorization_url_issues_high_entropy_expiring_state() {
        let provider = Arc::new(FakeProvider::default());
        let proposals = Arc::new(FakeProposals::default());
        let (service, _, _, _) = service(provider, proposals);
        let user_id = Uuid::from_u128(5);
        let auth = service.authorization_url(user_id).await.unwrap();
        assert!(auth.url.contains(&auth.state));
        assert_eq!(auth.state.len(), 64, "state must be 64 hex chars");
        assert!(auth.state.chars().all(|ch| ch.is_ascii_hexdigit()));
        assert!(
            !auth.state.contains(&user_id.to_string()),
            "state must not embed the user id"
        );
        assert_eq!(
            auth.expires_at,
            at(12) + Duration::seconds(OAUTH_STATE_TTL_SECS)
        );
        let second = service.authorization_url(user_id).await.unwrap();
        assert_ne!(auth.state, second.state);
    }
}
