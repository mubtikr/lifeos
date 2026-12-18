//! Finance application layer: capture pipeline, ledger use cases, recurring
//! schedules, summaries, budgets, categories and shortcut templates/events.

pub mod error;
pub mod ports;
pub mod service;
pub mod shortcuts;
pub mod summary;

pub use error::FinanceError;
