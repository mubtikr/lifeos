//! Identity infrastructure (TASK-101): the SQLx store and the event publisher.

pub mod event_publisher;
pub mod store;

pub use event_publisher::TracingIdentityEventPublisher;
pub use store::PgIdentityStore;
