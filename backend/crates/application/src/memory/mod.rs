//! 3-Tier Bi-Temporal Hybrid AI Memory use cases (TASK-406, Doc 04 §5).

pub mod ports;
pub mod service;

pub use lifeos_domain::memory::MemoryError;
pub use ports::{
    CoreBlock, Embedder, EpisodeDraft, FactEdit, FactScope, FactSearchQuery, KnowledgeChunkHit,
    MemoryRepository, ModuleSnapshotReader, NewFactRecord, RankedFactHit, RecentTurnsReader,
    SimilarFact, StoredFact,
};
pub use service::{
    ConsolidationReport, EditFactCommand, FactView, IngestFactCommand, MemoryPorts, MemoryService,
    SearchMemoryQuery,
};

#[cfg(test)]
mod tests;
