//! Calendar HTTP DTOs (TASK-205B; Doc 07 §3.1).

use chrono::{DateTime, Utc};
use lifeos_application::connectors::calendar::{
    AuthorizationUrl, CalendarTimeline, CalendarWindow, GoogleCalendarStatus, ScheduledEvent,
    TimelineEntry, TimelineProviderStatus,
};
use lifeos_domain::connectors::calendar::{BusyInterval, CalendarEvent, CalendarEventKind};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

/// `POST /api/v1/connectors/google-calendar/callback` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct OAuthCallbackRequest {
    /// Authorization code returned by Google.
    pub code: String,
    /// State nonce issued by the authorize-url endpoint (binds to the user).
    pub state: String,
}

/// Consent URL plus the single-use state nonce and its expiry.
#[derive(Debug, Serialize, ToSchema)]
pub struct AuthorizeUrlResponse {
    /// Google consent URL to open in the client.
    pub url: String,
    /// Single-use CSRF state token echoed back on the callback.
    pub state: String,
    /// Instant after which the state token is rejected (10-minute TTL).
    pub expires_at: DateTime<Utc>,
}

impl From<AuthorizationUrl> for AuthorizeUrlResponse {
    fn from(source: AuthorizationUrl) -> Self {
        Self {
            url: source.url,
            state: source.state,
            expires_at: source.expires_at,
        }
    }
}

/// Google Calendar connection status.
#[derive(Debug, Serialize, ToSchema)]
pub struct GoogleCalendarStatusResponse {
    /// Per-connection id (used for per-account disconnect), when known.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub connection_id: Option<Uuid>,
    /// Whether encrypted credentials are stored for this connection.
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

impl From<GoogleCalendarStatus> for GoogleCalendarStatusResponse {
    fn from(source: GoogleCalendarStatus) -> Self {
        Self {
            connection_id: source.connection_id,
            connected: source.connected,
            email: source.email,
            calendar_id: source.calendar_id,
            connected_at: source.connected_at,
            last_sync_at: source.last_sync_at,
            token_expired: source.token_expired,
            last_error: source.last_error,
        }
    }
}

/// All Google Calendar connections for the signed-in user.
#[derive(Debug, Serialize, ToSchema)]
pub struct GoogleCalendarConnectionsResponse {
    /// Connected and stored Google accounts.
    pub connections: Vec<GoogleCalendarStatusResponse>,
}

impl From<Vec<GoogleCalendarStatus>> for GoogleCalendarConnectionsResponse {
    fn from(statuses: Vec<GoogleCalendarStatus>) -> Self {
        Self {
            connections: statuses
                .into_iter()
                .map(GoogleCalendarStatusResponse::from)
                .collect(),
        }
    }
}

/// One calendar event (owned or external).
#[derive(Debug, Serialize, ToSchema)]
pub struct CalendarEventDto {
    /// Provider-native event id.
    pub provider_event_id: Option<String>,
    /// Calendar id (`primary` for Google).
    pub calendar_id: Option<String>,
    /// Ownership tag (`lifeos:<uuid>`), absent on external events.
    pub lifeos_event_id: Option<String>,
    /// Event title.
    pub title: String,
    /// Start instant (UTC).
    pub start: DateTime<Utc>,
    /// End instant (UTC).
    pub end: DateTime<Utc>,
    /// Optional notes.
    pub notes: Option<String>,
    /// Optional location.
    pub location: Option<String>,
    /// All-day flag.
    pub all_day: bool,
    /// True when LifeOS created the event (carries `lifeos_event_id`).
    pub is_owned: bool,
}

impl From<CalendarEvent> for CalendarEventDto {
    fn from(event: CalendarEvent) -> Self {
        let is_owned = event.kind() == CalendarEventKind::LifeOsOwned;
        Self {
            provider_event_id: event.provider_event_id,
            calendar_id: event.calendar_id,
            lifeos_event_id: event.lifeos_event_id.map(|id| id.tag()),
            title: event.title,
            start: event.start,
            end: event.end,
            notes: event.notes,
            location: event.location,
            all_day: event.all_day,
            is_owned,
        }
    }
}

/// One busy block reported by `freebusy.query`.
#[derive(Debug, Serialize, ToSchema)]
pub struct BusyIntervalDto {
    /// Block start (UTC).
    pub start: DateTime<Utc>,
    /// Block end (UTC).
    pub end: DateTime<Utc>,
    /// Calendar that owns the block.
    pub calendar_id: Option<String>,
}

impl From<BusyInterval> for BusyIntervalDto {
    fn from(interval: BusyInterval) -> Self {
        Self {
            start: interval.start,
            end: interval.end,
            calendar_id: interval.calendar_id,
        }
    }
}

/// Horizon window: busy blocks plus events in the requested range.
#[derive(Debug, Serialize, ToSchema)]
pub struct CalendarWindowResponse {
    /// Events in the window.
    pub events: Vec<CalendarEventDto>,
    /// Busy blocks in the window.
    pub busy: Vec<BusyIntervalDto>,
}

impl From<CalendarWindow> for CalendarWindowResponse {
    fn from(window: CalendarWindow) -> Self {
        Self {
            events: window
                .events
                .into_iter()
                .map(CalendarEventDto::from)
                .collect(),
            busy: window.busy.into_iter().map(BusyIntervalDto::from).collect(),
        }
    }
}

/// `PATCH /api/v1/calendar/events/{event_id}` body (partial update).
#[derive(Debug, Deserialize, ToSchema)]
pub struct PatchCalendarEventRequest {
    /// New title, when changing it.
    pub title: Option<String>,
    /// New start instant (RFC3339), when changing it.
    pub start: Option<DateTime<Utc>>,
    /// New end instant (RFC3339), when changing it.
    pub end: Option<DateTime<Utc>>,
    /// New notes, when changing them.
    pub notes: Option<String>,
    /// New location, when changing it.
    pub location: Option<String>,
}

/// `POST /api/v1/calendar/events` body: write one approved proposal.
#[derive(Debug, Deserialize, ToSchema)]
pub struct ScheduleProposalRequest {
    /// Approved `calendar_proposals` id.
    pub proposal_id: Uuid,
}

/// Result of writing an approved proposal.
#[derive(Debug, Serialize, ToSchema)]
pub struct ScheduledEventResponse {
    /// The created (or idempotently reused) event.
    pub event: CalendarEventDto,
    /// Source proposal id.
    pub proposal_id: Uuid,
}

impl From<ScheduledEvent> for ScheduledEventResponse {
    fn from(scheduled: ScheduledEvent) -> Self {
        Self {
            event: CalendarEventDto::from(scheduled.event),
            proposal_id: scheduled.proposal_id,
        }
    }
}

/// `POST /api/v1/calendar/cleanup` body.
#[derive(Debug, Deserialize, ToSchema, Default)]
pub struct CleanupRequest {
    /// Blocks ending before this RFC3339 instant are expired (defaults to now).
    pub cutoff_iso: Option<String>,
}

/// Outcome of one automated cleanup run.
#[derive(Debug, Serialize, ToSchema)]
pub struct CleanupSummaryResponse {
    /// Expired LifeOS-owned events deleted.
    pub deleted: u64,
}

/// Result of deleting a LifeOS-owned event.
#[derive(Debug, Serialize, ToSchema)]
pub struct DeleteEventResponse {
    /// Always true on a successful delete.
    pub deleted: bool,
}

/// One deduped timeline entry (A6).
#[derive(Debug, Serialize, ToSchema)]
pub struct TimelineEntryDto {
    /// Stable entry id (owned: `lifeos:<uuid>`, busy/proposal prefixed).
    pub id: String,
    /// Kind: `owned|external|busy|proposal`.
    pub kind: String,
    /// Display title (never empty).
    pub title: String,
    /// Start instant.
    pub start: DateTime<Utc>,
    /// End instant.
    pub end: DateTime<Utc>,
    /// Calendar id, when known.
    pub calendar_id: Option<String>,
    /// All-day flag.
    pub all_day: bool,
    /// Optional location.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub location: Option<String>,
    /// Optional notes/rationale.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub notes: Option<String>,
    /// Whether this is a LifeOS-owned editable event.
    pub editable: bool,
    /// Optional color key hint.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub color_key: Option<String>,
}

impl From<TimelineEntry> for TimelineEntryDto {
    fn from(entry: TimelineEntry) -> Self {
        Self {
            id: entry.id,
            kind: entry.kind.as_str().to_owned(),
            title: entry.title,
            start: entry.start,
            end: entry.end,
            calendar_id: entry.calendar_id,
            all_day: entry.all_day,
            location: entry.location,
            notes: entry.notes,
            editable: entry.editable,
            color_key: entry.color_key,
        }
    }
}

/// Provider availability snapshot attached to the timeline (A6).
#[derive(Debug, Serialize, ToSchema)]
pub struct TimelineProviderStatusDto {
    /// Google Calendar connection state.
    pub google: GoogleCalendarStatusResponse,
    /// Apple Calendar availability (native client bridge).
    pub apple: AppleCalendarStatusDto,
}

/// Apple Calendar availability flag.
#[derive(Debug, Serialize, ToSchema)]
pub struct AppleCalendarStatusDto {
    /// Whether the client is allowed to read/write EventKit calendars.
    pub allowed: bool,
}

impl From<TimelineProviderStatus> for TimelineProviderStatusDto {
    fn from(status: TimelineProviderStatus) -> Self {
        Self {
            google: GoogleCalendarStatusResponse {
                connection_id: None,
                connected: status.google_connected,
                email: None,
                calendar_id: None,
                connected_at: None,
                last_sync_at: None,
                token_expired: false,
                last_error: None,
            },
            apple: AppleCalendarStatusDto {
                allowed: status.apple_allowed,
            },
        }
    }
}

/// Deduped calendar timeline response (A6).
#[derive(Debug, Serialize, ToSchema)]
pub struct CalendarTimelineResponse {
    /// Generation instant.
    pub generated_at: DateTime<Utc>,
    /// Provider availability.
    pub provider_status: TimelineProviderStatusDto,
    /// All-day entries (also present in `entries` with `all_day = true`).
    pub all_day_events: Vec<TimelineEntryDto>,
    /// Deduped entries ordered by start.
    pub entries: Vec<TimelineEntryDto>,
}

impl From<CalendarTimeline> for CalendarTimelineResponse {
    fn from(timeline: CalendarTimeline) -> Self {
        Self {
            generated_at: timeline.generated_at,
            provider_status: TimelineProviderStatusDto::from(timeline.provider_status),
            all_day_events: timeline
                .all_day_events
                .into_iter()
                .map(TimelineEntryDto::from)
                .collect(),
            entries: timeline
                .entries
                .into_iter()
                .map(TimelineEntryDto::from)
                .collect(),
        }
    }
}
