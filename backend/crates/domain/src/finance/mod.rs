//! Pure finance domain (TASK-203A, Doc 03 §4): ledger math, intent taxonomy,
//! Egyptian SMS parsing, quick-add grammar, transfer pairing and recurrence.
//!
//! Zero IO, zero framework imports (Doc 06 §2.2). Money is always
//! `rust_decimal::Decimal` — floating point is forbidden (Doc 03 §4.3).

pub mod impulse;
pub mod intent;
pub mod ledger;
pub mod money;
pub mod parser;
pub mod quick_add;
pub mod recurring;
pub mod text;
pub mod transfer_pair;
