//! 3-Tier Bi-Temporal Hybrid AI Memory use cases (TASK-406, Doc 04 §5).

pub mod ports;
pub mod service;

pub use lifeos_domain::memory::MemoryError;
pub use ports::{
    CoreBlock, Embedder, EpisodeDraft, FactBrowseQuery, FactBrowseResult, FactCursor, FactEdit,
    FactFacets, FactHistory, FactHistoryItem, FactScope, FactSearchQuery, FactSort,
    FactStatsCounts, KnowledgeChunkHit, MemoryRepository, ModuleSnapshotReader, NewFactRecord,
    RankedFactHit, RecentTurnsReader, SimilarFact, StoredFact,
};
pub use service::{
    BrowseFactsResult, BulkFactAction, BulkFactOutcome, ConsolidationReport, EditFactCommand,
    FactView, IngestFactCommand, MemoryPorts, MemoryService, MemoryStatsView, SearchMemoryQuery,
};

#[cfg(test)]
mod tests;
