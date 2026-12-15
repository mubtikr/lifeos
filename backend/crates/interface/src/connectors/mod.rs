//! Connector SDK HTTP surface (TASK-205A): workspace registration, delta
//! sync, signed webhooks, external tasks.

pub mod calendar;
pub mod dto;
pub mod error;
pub mod routes;

pub use routes::connectors_routes;
