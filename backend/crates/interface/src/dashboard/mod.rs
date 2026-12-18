//! Aggregate dashboard HTTP surface (TASK-API-05): `/horizon/dashboard` and
//! `/war-room/dashboard` bundle the per-screen reads into one round-trip.

pub mod dto;
pub mod routes;

pub use routes::dashboard_routes;
