//! Module 5 knowledge application layer (TASK-402A): ports, events and the
//! use-case service.

pub mod events;
pub mod ports;
pub mod service;

#[cfg(test)]
mod tests;

pub use events::KnowledgeEvent;
pub use service::{
    AcquisitionCandidate, AcquisitionOutcome, AcquisitionStatus, AuditTickSummary,
    ConvertExperimentCommand, ConvertExperimentOutcome, CreateItemCommand, ItemPage,
    KnowledgePorts, KnowledgeService, ListItemsCommand, PaidOption, RegisterSubscriptionCommand,
    RenewalAuditSummary, RenewalWarning, SkippedTier, SubscriptionSummary, SyncSummary,
    UpdateItemCommand, UpdateSubscriptionCommand,
};
