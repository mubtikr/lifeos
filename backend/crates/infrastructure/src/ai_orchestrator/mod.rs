//! System 2 AI orchestrator infrastructure adapters (TASK-404; Doc 06 §2.2):
//! LiteLLM gateway client, PostgreSQL quota ledger, MCP-cache tool registry
//! and the off-peak Weekly Life Review apalis runtime.

pub mod apalis_jobs;
pub mod card_resolver;
pub mod coach_repo;
pub mod config;
pub mod context_reader;
pub mod litellm_client;
pub mod quota_repo;
#[cfg(test)]
mod tests;
pub mod tool_registry;

pub use apalis_jobs::{spawn_ai_orchestrator_runtime, AiRuntimeHandles, WeeklyReviewJob};
pub use card_resolver::PgCoachCardEnricher;
pub use coach_repo::PgCoachRepository;
pub use config::{System2Env, System2Settings};
pub use context_reader::PgCoachContextReader;
pub use litellm_client::{LiteLlmClient, LiteLlmClientConfig};
pub use quota_repo::PgQuotaLedger;
pub use tool_registry::CachedMcpToolRegistry;
