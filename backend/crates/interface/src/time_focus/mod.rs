//! `/api/v1/highlights/*` and `/api/v1/memory-anchors*` HTTP surface
//! (TASK-103A).

pub mod dto;
pub mod error;
pub mod routes;

pub use routes::time_focus_routes;
