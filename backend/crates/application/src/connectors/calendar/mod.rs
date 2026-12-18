//! Calendar sync use-case layer (TASK-205B; Doc 02 §2.4).

pub mod error;
pub mod ports;
pub mod service;

pub use error::CalendarServiceError;
pub use ports::{
    CalendarConnection, CalendarConnectionRepository, CalendarOAuth, CalendarOAuthStateStore,
    CalendarProposal, CalendarProposalRepository, CalendarProvider, CalendarRegistrationRepository,
    OAuthTokenSet,
};
pub use service::{
    AuthorizationUrl, CalendarPorts, CalendarService, CalendarWindow, CleanupSummary,
    GoogleCalendarStatus, ScheduledEvent, CLEANUP_LOOKBACK_DAYS, OAUTH_STATE_TTL_SECS,
};
