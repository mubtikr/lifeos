//! Tangible asset registry use-case layer (TASK-503A; Doc 03 §4.5).

pub mod error;
pub mod ports;
pub mod service;

pub use error::AssetError;
pub use ports::*;
pub use service::{
    report_field, report_map, report_to_json, AssetOverview, AssetView, AssetsService,
    AutoLinkResult, CreateAssetCommand, CreateAssetGoalCommand, GuardrailResult,
    NetWorthAllocation, ValuationOutcome,
};
