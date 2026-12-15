//! Domain events emitted by Module 2 time/focus (Doc 07 §3.3:
//! `highlight.locked`, `highlight.completed`, `laser.state_changed`).

use chrono::NaiveDate;
use lifeos_domain::time_focus::PauseKind;
use uuid::Uuid;

/// One Module 2 time/focus domain event.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum TimeFocusEvent {
    /// The day's Highlight was declared or re-locked (`highlight.locked`).
    Locked {
        /// Stored Highlight id.
        highlight_id: Uuid,
        /// The Highlight's calendar day.
        date: NaiveDate,
        /// Why it matters (`urgency|satisfaction|joy`).
        category: String,
    },
    /// The Evening Shutdown closed the Highlight (`highlight.completed`).
    Completed {
        /// Stored Highlight id.
        highlight_id: Uuid,
        /// The Highlight's calendar day.
        date: NaiveDate,
    },
    /// Laser Mode started or paused (`laser.state_changed`, Doc 07 §3.3).
    LaserStateChanged {
        /// Stored `laser_sessions` id.
        session_id: Uuid,
        /// True when the session started, false when it paused.
        active: bool,
        /// `standard|deep_lock|research`.
        mode: String,
        /// Why a session paused (`user|prayer|system`); `None` on start.
        pause_kind: Option<PauseKind>,
    },
}

/// Payload fanned out to paired devices as a `laser.sync` WS envelope
/// (Doc 07 §3.1-4) and as the APNs silent-push fallback body (Doc 02 §2.2).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LaserSyncEnvelope {
    /// Stored `laser_sessions` id.
    pub session_id: Uuid,
    /// True when the session is now active.
    pub active: bool,
    /// `standard|deep_lock|research`.
    pub mode: String,
    /// Why a session paused; `None` on start.
    pub pause_kind: Option<PauseKind>,
    /// Server timestamp of the transition (RFC 3339).
    pub changed_at: chrono::DateTime<chrono::Utc>,
}

impl LaserSyncEnvelope {
    /// Serializes the typed `{type, payload}` envelope the WS hub relays.
    #[must_use]
    pub fn to_ws_envelope(&self) -> String {
        serde_json::json!({
            "type": "laser.sync",
            "payload": {
                "session_id": self.session_id,
                "active": self.active,
                "mode": self.mode,
                "pause_kind": self.pause_kind.map(PauseKind::as_str),
                "changed_at": self.changed_at.to_rfc3339(),
            },
        })
        .to_string()
    }

    /// The structured APNs silent-push payload (`lifeos` custom key).
    #[must_use]
    pub fn to_push_payload(&self) -> serde_json::Value {
        serde_json::json!({
            "event": "laser.sync",
            "session_id": self.session_id,
            "active": self.active,
            "mode": self.mode,
            "pause_kind": self.pause_kind.map(PauseKind::as_str),
            "changed_at": self.changed_at.to_rfc3339(),
        })
    }
}
