//! Extensible connector SDK value objects and deterministic rules (Doc 03
//! External Integrations §1–2; TASK-205A).
//!
//! Pure zero-IO Rust: no database, HTTP, or framework imports (Doc 06 §2.2).

pub mod budget;
pub mod calendar;
pub mod cursor;
pub mod errors;
pub mod mutations;
pub mod session;
pub mod tag;
pub mod tasks;

pub use budget::{BudgetDecision, BudgetState, RateBudget};
pub use cursor::{DeltaSet, ExternalTaskDelta, SyncCursor};
pub use errors::{AuthError, NetError};
pub use mutations::{Ack, Mutation, MutationList, RejectedMutation};
pub use session::{HookId, OAuthSession, WebhookEndpoint, WebhookEndpointError};
pub use tag::{WorkspaceTag, WorkspaceTagError};
pub use tasks::{ExternalTaskStatus, TaskPriorityHint};
