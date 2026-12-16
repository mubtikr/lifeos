//! Identity use-case layer (TASK-101): profile, pillar floors and season goals
//! behind ports. No SQL, no HTTP (Doc 06 §2.2).

pub mod error;
pub mod event;
pub mod ports;
pub mod service;

pub use error::IdentityError;
pub use event::IdentityEvent;
pub use ports::{
    GoalRecord, IdentityEventPublisher, IdentityProfile, IdentityStore, NewGoalRecord,
    NewIdentityProfile, NewPillarFloor, PillarState,
};
pub use service::{IdentityService, PutGoalsCommand, PutProfileCommand};

pub use lifeos_domain::identity::OnboardingCompletion;
