//! Google Calendar connector adapters (TASK-205B; Doc 02 §2.4).

pub mod event_mapping;
pub mod google_client;
pub mod google_oauth;
pub mod oauth_state_repo;
pub mod proposal_repo;
pub mod registration_repo;

pub use event_mapping::{
    parse_event_list, parse_freebusy, parse_google_event, to_google_event_payload,
    to_google_patch_payload, LIFEOS_EVENT_ID_KEY,
};
pub use google_client::{
    GoogleCalendarConfig, GoogleCalendarDeps, GoogleCalendarProvider,
    DEFAULT_GOOGLE_CALENDAR_BASE_URL, DEFAULT_GOOGLE_CALENDAR_ID,
};
pub use google_oauth::{
    GoogleOAuthConfig, HttpGoogleOAuth, DEFAULT_GOOGLE_AUTH_URL, DEFAULT_GOOGLE_REDIRECT_URI,
    DEFAULT_GOOGLE_REVOKE_URL, DEFAULT_GOOGLE_TOKEN_URL, GOOGLE_CALENDAR_SCOPES,
};
pub use oauth_state_repo::{PgCalendarConnectionRepository, PgCalendarOAuthStateStore};
pub use proposal_repo::PgCalendarProposalRepository;
pub use registration_repo::{
    PgCalendarRegistrationRepository, GOOGLE_CALENDAR_ENDPOINT, GOOGLE_CALENDAR_REGISTRATION_NAME,
};

#[cfg(test)]
mod tests;
