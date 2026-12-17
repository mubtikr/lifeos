//! Universal MCP Client Hub infrastructure adapters (TASK-504A; Doc 03 §4).

pub mod circuit_breaker;
pub mod config;
pub mod credentials;
pub mod embedder;
pub mod http_transport;
pub mod oauth;
pub mod oauth_client;
pub mod poller;
pub mod repos;
pub mod subscriptions;

pub use circuit_breaker::McpCircuitBreaker;
pub use config::McpHubSettings;
pub use credentials::{PgMcpCredentialVault, MCP_NAME_PREFIX};
pub use embedder::LayaToolEmbedder;
pub use http_transport::RmcpHttpTransport;
pub use oauth::{build_authorize_url, exchange_code, refresh_tokens, PkcePair};
pub use oauth_client::HttpOAuth21Client;
pub use poller::{spawn_mcp_metric_poller, McpPollerHandles, MetricPollJob};
pub use repos::{
    PgApprovalStore, PgGoalBindingStore, PgHabitVerifier, PgMcpEventPublisher, PgMcpServerStore,
    PgMetricStore, PgToolIndexStore,
};
pub use subscriptions::{spawn_mcp_subscription_runtime, ReconnectBudget};

#[cfg(test)]
mod tests;
