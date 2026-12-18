//! SQLx/HTTP adapters for the tangible asset registry (TASK-503A).

pub mod proposal_sink;
pub mod providers;
pub mod repo;

pub use proposal_sink::PgMaintenanceProposalSink;
pub use providers::{
    parse_listings_payload, CompositeMarketValuationProvider, MarketProviderConfig,
    UnconfiguredMarketValuationProvider,
};
pub use repo::PgAssetRepository;
