//! Domain events emitted by Module 1 (Doc 02 module metadata: the identity
//! module emits `identity.season_changed`).

/// One identity domain event.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum IdentityEvent {
    /// The Active Season was set or replaced (TASK-101).
    SeasonChanged {
        /// The new Active Season name.
        season_name: String,
    },
}
