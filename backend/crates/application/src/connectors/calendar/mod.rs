//! Calendar sync use-case layer (TASK-205B; Doc 02 §2.4).

pub mod error;
pub mod ports;
pub mod service;

pub use error::CalendarServiceError;
pub use ports::{
    CalendarOAuth, CalendarProposal, CalendarProposalRepository, CalendarProvider,
    CalendarRegistrationRepository, OAuthTokenSet,
};
pub use service::{
    AuthorizationUrl, CalendarPorts, CalendarService, CalendarTimeline, CalendarWindow,
    CleanupSummary, GoogleCalendarStatus, ScheduledEvent, TimelineEntry, TimelineKind,
    TimelineProviderStatus, CLEANUP_LOOKBACK_DAYS,
};
