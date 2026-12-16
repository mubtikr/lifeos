//! Memory engine adapters: PostgreSQL three-tier repository, hybrid RRF
//! search SQL, laya-service embedding client, context readers and the nightly
//! apalis Sleep-Time Consolidation runtime (TASK-406, Doc 04 §5).

pub mod apalis_jobs;
pub mod config;
pub mod embedder;
pub mod hybrid_search;
pub mod reader;
pub mod repo;

pub use apalis_jobs::{spawn_memory_consolidation_runtime, ConsolidationJob, MemoryRuntimeHandles};
pub use config::{
    EmbedderSettings, MemorySettings, CONSOLIDATION_QUEUE, DEFAULT_CONSOLIDATION_HOUR,
    DEFAULT_EMBED_BASE_URL, DEFAULT_EMBED_TIMEOUT,
};
pub use embedder::{EmbedderClientConfig, HttpEmbedder};
pub use reader::{PgModuleSnapshotReader, PgRecentTurnsReader};
pub use repo::PgMemoryRepository;

#[cfg(test)]
mod tests;
