//! Module 5 Knowledge domain: owned resources, active subscriptions, the
//! 4-tier value-first waterfall, PII stripping, the renewal audit and the
//! experiment converter (Doc 03 §5.2, TASK-402A).

pub mod audit;
pub mod error;
pub mod experiment;
pub mod item;
pub mod pii;
pub mod pricing;
pub mod relevance;
pub mod subscription;
pub mod waterfall;

pub use error::KnowledgeError;
