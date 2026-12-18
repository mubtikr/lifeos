//! SQLx/Valkey adapters implementing the application ports (Doc 06 §2.2).

#![forbid(unsafe_code)]

use lifeos_application::DependencyProbe;
use lifeos_domain::DependencyState;
use redis::Client;
use sqlx::PgPool;

pub mod account;
pub mod ai_orchestrator;
pub mod assets;
pub mod auth;
pub mod calendar_supervisor;
pub mod connectors;
pub mod db;
pub mod dependency_diagnostics;
pub mod finance;
pub mod health_habits;
pub mod identity;
pub mod knowledge;
pub mod laya;
pub mod mcp_hub;
pub mod memory;
pub mod notifications;
pub mod sensory;
pub mod spiritual_relations;
pub mod time_focus;

/// PostgreSQL readiness adapter.
pub struct PgProbe {
    pool: PgPool,
}

impl PgProbe {
    /// Wraps an existing connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait::async_trait]
impl DependencyProbe for PgProbe {
    async fn check(&self) -> DependencyState {
        sqlx::query("SELECT 1")
            .execute(&self.pool)
            .await
            .map_or(DependencyState::Unavailable, |_| DependencyState::Ready)
    }
}

/// Valkey (Redis-compatible) readiness adapter.
pub struct ValkeyProbe {
    client: Client,
}

impl ValkeyProbe {
    /// Wraps an existing Valkey client.
    #[must_use]
    pub const fn new(client: Client) -> Self {
        Self { client }
    }
}

#[async_trait::async_trait]
impl DependencyProbe for ValkeyProbe {
    async fn check(&self) -> DependencyState {
        let Ok(mut connection) = self.client.get_multiplexed_async_connection().await else {
            return DependencyState::Unavailable;
        };
        redis::cmd("PING")
            .query_async::<String>(&mut connection)
            .await
            .map_or(DependencyState::Unavailable, |pong| {
                if pong == "PONG" {
                    DependencyState::Ready
                } else {
                    DependencyState::Unavailable
                }
            })
    }
}
