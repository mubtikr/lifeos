//! Finance use-case layer (TASK-203A): capture pipeline, ledger ports,
//! recurring scheduler and ledger summaries. No SQL, no HTTP (Doc 06 §2.2).

pub mod error;
pub mod ports;
pub mod service;
pub mod summary;

pub use error::FinanceError;
