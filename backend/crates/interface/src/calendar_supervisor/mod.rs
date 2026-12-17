//! AI Calendar Supervisor HTTP surface (TASK-501; Doc 07 §3.1, Doc 02 §2.4).

pub mod dto;
pub mod error;
pub mod routes;

pub use routes::supervisor_routes;
