//! Priority Engine use-case layer (TASK-403): assembles the tenant's floor,
//! season and readiness context over existing ports and delegates the pure
//! scoring to `lifeos_domain::priority`. No SQL, no HTTP (Doc 06 §2.2).

pub mod error;
pub mod ports;
pub mod service;

#[cfg(test)]
mod tests;

pub use error::PriorityError;
pub use ports::ActionCandidate;
pub use service::PriorityService;
