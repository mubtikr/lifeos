//! Health HTTP surface (TASK-301): biometric ingest and conditions CRUD.

pub mod dto;
pub mod error;
pub mod routes;

pub use routes::health_habits_routes;
