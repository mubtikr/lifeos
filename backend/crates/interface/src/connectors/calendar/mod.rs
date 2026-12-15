//! Google Calendar OAuth + two-way calendar sync HTTP surface (TASK-205B).

pub mod dto;
pub mod error;
pub mod routes;

pub use routes::calendar_routes;
