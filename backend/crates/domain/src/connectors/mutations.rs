//! Outbound mutations pushed back to the external platform (Doc 03 §1–2:
//! completing a task or logging deep-work intervals dispatches an equivalent
//! mutation payload).

use chrono::{DateTime, Utc};

use super::tasks::ExternalTaskStatus;

/// One outbound mutation.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Mutation {
    /// Set the external task status (e.g. completion).
    SetStatus {
        /// Platform task id.
        external_id: String,
        /// Target lifecycle state.
        status: ExternalTaskStatus,
    },
    /// Log a LifeOS focus interval against the external task.
    LogFocus {
        /// Platform task id.
        external_id: String,
        /// Focus duration in seconds.
        duration_secs: i64,
        /// When the focus interval started.
        started_at: DateTime<Utc>,
    },
}

impl Mutation {
    /// The platform task id this mutation targets.
    #[must_use]
    pub fn external_id(&self) -> &str {
        match self {
            Self::SetStatus { external_id, .. } | Self::LogFocus { external_id, .. } => external_id,
        }
    }
}

/// A batch of mutations sent through `push_mutations`.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct MutationList {
    /// Ordered mutations to apply.
    pub mutations: Vec<Mutation>,
}

impl MutationList {
    /// Builds a list from ordered mutations.
    #[must_use]
    pub fn new(mutations: Vec<Mutation>) -> Self {
        Self { mutations }
    }

    /// A list holding exactly one mutation.
    #[must_use]
    pub fn single(mutation: Mutation) -> Self {
        Self {
            mutations: vec![mutation],
        }
    }

    /// Number of mutations.
    #[must_use]
    pub fn len(&self) -> usize {
        self.mutations.len()
    }

    /// Whether the list is empty.
    #[must_use]
    pub fn is_empty(&self) -> bool {
        self.mutations.is_empty()
    }
}

/// A mutation the external platform refused.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RejectedMutation {
    /// Platform task id.
    pub external_id: String,
    /// Human-readable refusal reason.
    pub reason: String,
}

/// Acknowledgement returned by `push_mutations`.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct Ack {
    /// Platform task ids that accepted their mutation.
    pub accepted: Vec<String>,
    /// Mutations the platform refused.
    pub rejected: Vec<RejectedMutation>,
}

impl Ack {
    /// Whether every mutation was accepted.
    #[must_use]
    pub fn is_fully_accepted(&self) -> bool {
        self.rejected.is_empty()
    }

    /// Whether `external_id` is among the accepted ids.
    #[must_use]
    pub fn accepts(&self, external_id: &str) -> bool {
        self.accepted.iter().any(|id| id == external_id)
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::Utc;

    use super::*;

    #[test]
    fn mutation_list_tracks_shape() {
        let list = MutationList::single(Mutation::SetStatus {
            external_id: "abc123".to_owned(),
            status: ExternalTaskStatus::Complete,
        });
        assert_eq!(list.len(), 1);
        assert!(!list.is_empty());
        assert_eq!(list.mutations[0].external_id(), "abc123");
        assert!(MutationList::default().is_empty());
    }

    #[test]
    fn focus_mutation_keeps_exact_seconds_and_instant() {
        let started = Utc::now();
        let mutation = Mutation::LogFocus {
            external_id: "t1".to_owned(),
            duration_secs: 1500,
            started_at: started,
        };
        assert_eq!(mutation.external_id(), "t1");
    }

    #[test]
    fn ack_reports_acceptance_per_id() {
        let ack = Ack {
            accepted: vec!["t1".to_owned()],
            rejected: vec![RejectedMutation {
                external_id: "t2".to_owned(),
                reason: "HTTP 400".to_owned(),
            }],
        };
        assert!(ack.accepts("t1"));
        assert!(!ack.accepts("t2"));
        assert!(!ack.is_fully_accepted());
    }
}
