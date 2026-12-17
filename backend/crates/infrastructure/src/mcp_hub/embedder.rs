//! Tool-description embedding adapter over the shared local laya-service
//! embedder (`HttpEmbedder`, 1024-dim Qwen3 — TASK-406 reuse).

use std::sync::Arc;

use async_trait::async_trait;
use lifeos_application::mcp_hub::ports::ToolEmbedder;
use lifeos_application::memory::ports::Embedder;
use lifeos_domain::mcp_hub::McpHubError;

use crate::memory::HttpEmbedder;

/// Expected embedding dimension (`mcp_tools_cache.embedding VECTOR(1024)`).
pub const EMBEDDING_DIMS: usize = 1024;

/// Adapter implementing [`ToolEmbedder`] over the memory [`Embedder`] client.
pub struct LayaToolEmbedder {
    inner: Arc<HttpEmbedder>,
}

impl LayaToolEmbedder {
    /// Wraps the shared embedder client.
    #[must_use]
    pub fn new(inner: Arc<HttpEmbedder>) -> Self {
        Self { inner }
    }
}

#[async_trait]
impl ToolEmbedder for LayaToolEmbedder {
    async fn embed(&self, text: &str) -> Result<Vec<f32>, McpHubError> {
        let mut vectors = self
            .inner
            .embed(&[text.to_owned()])
            .await
            .map_err(|error| McpHubError::Transport(format!("embedder unavailable: {error}")))?;
        let vector = vectors
            .pop()
            .ok_or_else(|| McpHubError::Transport("embedder returned no vector".to_owned()))?;
        if vector.len() != EMBEDDING_DIMS {
            return Err(McpHubError::Transport(format!(
                "embedder returned {} dims, expected {EMBEDDING_DIMS}",
                vector.len()
            )));
        }
        Ok(vector)
    }
}
