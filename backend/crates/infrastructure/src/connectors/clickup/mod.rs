//! ClickUp adapter implementation of the ConnectorAdapter SDK (TASK-205A).

pub mod client;
pub mod factory;
pub mod mapping;
pub mod webhook;

pub use client::{ClickUpConfig, ClickUpConnector};
pub use factory::ClickUpAdapterFactory;
pub use webhook::ClickUpWebhookCodec;
