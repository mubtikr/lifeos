//! Module 5 knowledge application layer (TASK-402A): ports, events and the
//! use-case service.

pub mod events;
pub mod ports;
pub mod service;

#[cfg(test)]
mod tests;

pub use events::KnowledgeEvent;
pub use service::{
    AcquisitionOutcome, AuditTickSummary, ConvertExperimentCommand, ConvertExperimentOutcome,
    CreateItemCommand, KnowledgePorts, KnowledgeService, PaidOption, RegisterSubscriptionCommand,
    RenewalAuditSummary, RenewalWarning, SubscriptionSummary, SyncSummary, UpdateItemCommand,
};
