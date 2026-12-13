//! Finance HTTP surface (TASK-203A): capture, ledger, accounts, recurring.

pub mod dto;
pub mod error;
pub mod routes;

pub use routes::finance_routes;
