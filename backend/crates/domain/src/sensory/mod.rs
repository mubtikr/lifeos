//! Ambient Sensory Ingestion Bus domain (Doc 03 §5, Doc 04 §5).

pub mod error;
pub mod gatekeeper;
pub mod privacy;

pub use error::SensoryError;
pub use gatekeeper::{
    classify, commitment_title, extract_due_at, extract_focus_terms, extract_person,
    forget_requested, normalize, pause_requested, Classification, CommitmentDirection,
    GatekeeperClass,
};
pub use privacy::{ClockWindow, SanctuaryPolicy, SanctuaryReason};
