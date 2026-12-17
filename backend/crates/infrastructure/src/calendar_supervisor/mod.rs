//! SQLx/telemetry adapters implementing the Calendar Supervisor ports
//! (TASK-501; Doc 06 §2.2).

pub mod calendar_gateway;
pub mod event_publisher;
pub mod focus_curve_repo;
pub mod profile_source;
pub mod proposal_repo;
pub mod rules_repo;
pub mod tool_registry;

#[cfg(test)]
mod tests;

pub use calendar_gateway::CalendarSupervisorCalendarGateway;
pub use event_publisher::TracingSupervisorEventPublisher;
pub use focus_curve_repo::PgFocusCurveSource;
pub use proposal_repo::PgSupervisorProposalRepository;
pub use rules_repo::PgSupervisorRulesRepository;
pub use tool_registry::SupervisorAwareToolRegistry;
