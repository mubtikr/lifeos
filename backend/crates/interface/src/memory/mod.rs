//! `/api/v1/memory/*` HTTP surface for the AI Memory Inspector (TASK-406).

pub mod dto;
pub mod error;
pub mod routes;

pub use routes::{memory_routes, pin_fact, unpin_fact};
