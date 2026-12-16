//! Health HTTP surface (TASK-301, TASK-303A, TASK-304A): biometric ingest,
//! conditions CRUD, habits, medication regimens and lab results.

pub mod dto;
pub mod error;
pub mod regimen_dto;
pub mod regimen_routes;
pub mod routes;

pub use routes::health_habits_routes;
