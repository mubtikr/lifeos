//! Calendar Supervisor use-case layer (TASK-501; Doc 02 §2.4).

pub mod error;
pub mod ports;
pub mod service;

pub use error::SupervisorServiceError;
pub use ports::{
    ApprovedProposalWriter, CalendarGateway, FocusCurveSource, FocusHistogramData,
    NewSupervisorProposal, PrayerLocation, StoredProposal, SupervisorEventPublisher,
    SupervisorProfile, SupervisorProfilePort, SupervisorProposalRepository, SupervisorRulesPort,
};
pub use service::{
    ApprovedProposal, CalendarSupervisorPorts, CalendarSupervisorService, ProposalOutcome,
    ProposeCommand, RebalanceOutcome, ShiftedProposal, DEFAULT_DURATION_MINUTES,
    DEFAULT_GOAL_IMPACT, DEFAULT_READINESS, FALLBACK_LATITUDE, FALLBACK_LONGITUDE,
    FALLBACK_UTC_OFFSET_SECONDS, MAX_TITLE_CHARS, PROPOSAL_APPROVED, PROPOSAL_DISMISSED,
    PROPOSAL_PENDING, PROPOSAL_SHIFTED, PROPOSAL_STATUSES,
};
