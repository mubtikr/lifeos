//! Onboarding completion state (TASK-013): the per-account fact that the
//! 3-stage excavation wizard finished server-side, so a reinstall or a new
//! device never replays it. Pure value object — zero I/O.

use chrono::{DateTime, Utc};

/// The account's server-side onboarding completion state.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct OnboardingCompletion {
    /// True once all three stages are persisted and stamped.
    pub completed: bool,
    /// When completion was stamped, when known (accounts derived complete
    /// from their persisted answers carry no stamp).
    pub completed_at: Option<DateTime<Utc>>,
}

impl OnboardingCompletion {
    /// The account has not finished the wizard yet.
    #[must_use]
    pub const fn incomplete() -> Self {
        Self {
            completed: false,
            completed_at: None,
        }
    }

    /// The account has finished the wizard.
    #[must_use]
    pub const fn completed(completed_at: Option<DateTime<Utc>>) -> Self {
        Self {
            completed: true,
            completed_at,
        }
    }
}
