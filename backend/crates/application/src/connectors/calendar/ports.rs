//! Calendar use-case ports (Doc 06 §2.2): the provider adapter, Google OAuth,
//! registration/proposal persistence, and the shared credential vault.

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_domain::connectors::calendar::{
    BusyInterval, CalendarEvent, EventPatch, NewCalendarEvent,
};
use uuid::Uuid;

use super::error::CalendarServiceError;
use crate::connectors::ports::ConnectorCredentials;

/// Token response of the Google OAuth2 authorization-code / refresh flows.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OAuthTokenSet {
    /// Bearer access token.
    pub access_token: String,
    /// Rotated refresh token, when the provider returned one.
    pub refresh_token: Option<String>,
    /// Access-token expiry as a Unix timestamp (seconds).
    pub expires_at_unix: i64,
    /// Google account email parsed from the ID token, when present.
    pub email: Option<String>,
}

/// Persisted connection metadata shown by the status endpoint.
///
/// `id` is the stable per-connection identifier; it also matches the
/// encrypted `mcp_servers` registration row id for this Google account.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct CalendarConnection {
    /// Per-connection id (matches the registration row id).
    pub id: Uuid,
    /// Google account email, when known.
    pub email: Option<String>,
    /// Synced Google calendar id (`primary` by default).
    pub calendar_id: Option<String>,
    /// When the account was connected (or reconnected).
    pub connected_at: Option<DateTime<Utc>>,
    /// When the calendar was last synced.
    pub last_sync_at: Option<DateTime<Utc>>,
    /// Last recorded OAuth/provider error message (never contains tokens).
    pub last_error: Option<String>,
}

/// One `calendar_proposals` row (Module 2 baseline, Doc 07 §2).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CalendarProposal {
    /// Proposal id (also the deterministic `lifeos_event_id` UUID).
    pub id: Uuid,
    /// Owning user.
    pub user_id: Uuid,
    /// Module that produced the proposal.
    pub source_module: String,
    /// Proposed event title.
    pub title: String,
    /// Proposed start instant (UTC).
    pub proposed_start: DateTime<Utc>,
    /// Proposed end instant (UTC).
    pub proposed_end: DateTime<Utc>,
    /// Human-readable rationale shown on the proposal card.
    pub rationale: Option<String>,
    /// Lifecycle status (`pending|approved|shifted|dismissed`).
    pub status: String,
    /// Provider event id after a calendar write.
    pub external_event_id: Option<String>,
    /// Deterministic LifeOS ownership UUID after a calendar write.
    pub lifeos_event_id: Option<Uuid>,
}

/// Google Calendar OAuth2 port.
#[async_trait]
pub trait CalendarOAuth: Send + Sync {
    /// Builds the Google consent URL bound to `user_id` via `state`.
    fn authorization_url(&self, user_id: Uuid, state: &str)
        -> Result<String, CalendarServiceError>;
    /// Exchanges an authorization code for tokens.
    async fn exchange_code(&self, code: &str) -> Result<OAuthTokenSet, CalendarServiceError>;
    /// Refreshes an expired access token using the stored refresh token.
    async fn refresh(
        &self,
        credentials: &ConnectorCredentials,
        now: DateTime<Utc>,
    ) -> Result<OAuthTokenSet, CalendarServiceError>;
    /// Best-effort token revocation at the provider (disconnect flow).
    async fn revoke(&self, token: &str) -> Result<(), CalendarServiceError>;
}

/// Server-side single-use OAuth state store (T-P4-01).
#[async_trait]
pub trait CalendarOAuthStateStore: Send + Sync {
    /// Stores a fresh high-entropy state bound to `user_id` until `expires_at`.
    async fn save(
        &self,
        user_id: Uuid,
        state: &str,
        expires_at: DateTime<Utc>,
        now: DateTime<Utc>,
    ) -> Result<(), CalendarServiceError>;

    /// Atomically consumes `state` once, returning the bound user id.
    ///
    /// Fails with [`CalendarServiceError::InvalidState`] for unknown or
    /// already-consumed states and [`CalendarServiceError::StateExpired`]
    /// when the TTL elapsed.
    async fn consume(&self, state: &str, now: DateTime<Utc>) -> Result<Uuid, CalendarServiceError>;
}

/// Persistence of Google Calendar connection metadata shown by `status`.
#[async_trait]
pub trait CalendarConnectionRepository: Send + Sync {
    /// Lists all Google connections owned by `user_id` (oldest first).
    async fn list(&self, user_id: Uuid) -> Result<Vec<CalendarConnection>, CalendarServiceError>;

    /// Loads one connection by id, when it belongs to `user_id`.
    async fn find(
        &self,
        user_id: Uuid,
        connection_id: Uuid,
    ) -> Result<Option<CalendarConnection>, CalendarServiceError>;

    /// Loads the connection matching `email` (case-insensitive), when present.
    async fn find_by_email(
        &self,
        user_id: Uuid,
        email: &str,
    ) -> Result<Option<CalendarConnection>, CalendarServiceError>;

    /// Upserts one connection after a successful OAuth exchange.
    async fn upsert_connected(
        &self,
        user_id: Uuid,
        connection_id: Uuid,
        email: Option<&str>,
        calendar_id: Option<&str>,
        now: DateTime<Utc>,
    ) -> Result<(), CalendarServiceError>;

    /// Removes one connection row; returns true when a row was deleted.
    async fn clear(&self, user_id: Uuid, connection_id: Uuid)
        -> Result<bool, CalendarServiceError>;

    /// Removes every connection row for the user (disconnect-all flow).
    async fn clear_all(&self, user_id: Uuid) -> Result<(), CalendarServiceError>;
}

/// Persistence of the Google Calendar registration rows in `mcp_servers`.
#[async_trait]
pub trait CalendarRegistrationRepository: Send + Sync {
    /// Lists every Google Calendar registration id (connector id) for the user.
    async fn list(&self, user_id: Uuid) -> Result<Vec<Uuid>, CalendarServiceError>;

    /// Ensures a registration row exists for `connector_id` (using the same
    /// UUID as the `mcp_servers` primary key).
    async fn ensure(&self, user_id: Uuid, connector_id: Uuid) -> Result<(), CalendarServiceError>;

    /// Removes one Google registration row (disconnect flow).
    async fn delete(&self, user_id: Uuid, connector_id: Uuid)
        -> Result<bool, CalendarServiceError>;
}

/// Persistence of `calendar_proposals` rows (tenanted on every statement).
#[async_trait]
pub trait CalendarProposalRepository: Send + Sync {
    /// Loads one proposal owned by `user_id`.
    async fn find(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<Option<CalendarProposal>, CalendarServiceError>;
    /// Lists proposals overlapping `[start, end)` for the timeline (T-API-05 A6).
    async fn list_window(
        &self,
        _user_id: Uuid,
        _start: DateTime<Utc>,
        _end: DateTime<Utc>,
    ) -> Result<Vec<CalendarProposal>, CalendarServiceError> {
        Ok(Vec::new())
    }
    /// Records the provider id and LifeOS tag after a successful write.
    async fn stamp_external_event(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
        external_event_id: &str,
        lifeos_event_id: Uuid,
    ) -> Result<(), CalendarServiceError>;
}

/// Provider adapter (Google Calendar API v3; EventKit is the native bridge).
///
/// The provider is transport-only: the Ownership Guardrail is enforced by the
/// application service before any mutating call.
#[async_trait]
pub trait CalendarProvider: Send + Sync {
    /// Lists events in `[start, end)`.
    async fn list_events(
        &self,
        user_id: Uuid,
        start: DateTime<Utc>,
        end: DateTime<Utc>,
    ) -> Result<Vec<CalendarEvent>, CalendarServiceError>;
    /// Fetches one event by provider id.
    async fn get_event(
        &self,
        user_id: Uuid,
        event_id: &str,
    ) -> Result<CalendarEvent, CalendarServiceError>;
    /// Runs a `freebusy.query` for `[start, end)`.
    async fn freebusy_query(
        &self,
        user_id: Uuid,
        start: DateTime<Utc>,
        end: DateTime<Utc>,
    ) -> Result<Vec<BusyInterval>, CalendarServiceError>;
    /// Inserts a LifeOS-owned event (`lifeos_event_id` tag included).
    async fn insert_event(
        &self,
        user_id: Uuid,
        draft: &NewCalendarEvent,
    ) -> Result<CalendarEvent, CalendarServiceError>;
    /// Patches an event by provider id.
    async fn patch_event(
        &self,
        user_id: Uuid,
        event_id: &str,
        patch: &EventPatch,
    ) -> Result<CalendarEvent, CalendarServiceError>;
    /// Deletes an event by provider id.
    async fn delete_event(&self, user_id: Uuid, event_id: &str)
        -> Result<(), CalendarServiceError>;
}
