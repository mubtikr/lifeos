//! Module 5 (knowledge) SQLx/Valkey/HTTP adapters implementing the
//! application ports (Doc 06 §2.2, TASK-402A).

pub mod apalis_jobs;
pub mod audit_runtime;
pub mod budget_reader;
pub mod config;
pub mod event_publisher;
pub mod finance_ledger;
pub mod habit_creator;
pub mod identity_reader;
pub mod item_repo;
pub mod recommendation_repo;
pub mod search;
pub mod subscription_repo;
pub mod task_exporter;
pub mod telemetry_reader;

#[cfg(test)]
mod tests;

pub use apalis_jobs::{
    spawn_knowledge_catalog_runtime, ApalisCatalogResearchQueue, DeferredCatalogResearchQueue,
    SubscriptionCatalogResearchJob, UnavailableCatalogResearchQueue,
};
pub use audit_runtime::{knowledge_audit_interval_from_env, spawn_knowledge_audit_runtime};
pub use budget_reader::PgBudgetReader;
pub use config::KnowledgeSettings;
pub use event_publisher::TracingKnowledgeEventPublisher;
pub use finance_ledger::PgFinanceLedgerReader;
pub use habit_creator::HabitServiceHabitCreator;
pub use identity_reader::PgSeasonReader;
pub use item_repo::PgKnowledgeItemRepository;
pub use recommendation_repo::PgAcquisitionRepository;
pub use search::{build_search_provider, SearchRouter};
pub use subscription_repo::PgSubscriptionRepository;
pub use task_exporter::UnavailablePrivateTaskCreator;
pub use telemetry_reader::PgUsageTelemetryReader;
