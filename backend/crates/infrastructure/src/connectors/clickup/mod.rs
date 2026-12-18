//! ClickUp adapter implementation of the ConnectorAdapter SDK (TASK-205A).

pub mod client;
pub mod discovery;
pub mod factory;
pub mod mapping;
pub mod webhook;

pub use client::{CircuitBreaker, ClickUpConfig, ClickUpConnector, ClickUpDeps};
pub use discovery::{HttpClickUpDiscovery, HttpClickUpOAuth};
pub use factory::ClickUpAdapterFactory;
pub use webhook::ClickUpWebhookCodec;
