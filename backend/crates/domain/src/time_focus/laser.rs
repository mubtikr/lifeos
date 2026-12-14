//! Laser Mode rules (TASK-106; Doc 02 §2.2 Cross-Device Blocking & Laser
//! Mode, Doc 07 §2 `laser_sessions`).

/// The three `laser_sessions.mode` values (Doc 07 §2).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum LaserMode {
    /// Standard Laser session.
    Standard,
    /// Strict deep lock.
    DeepLock,
    /// Research session.
    Research,
}

impl LaserMode {
    /// Stable database/wire value.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Standard => "standard",
            Self::DeepLock => "deep_lock",
            Self::Research => "research",
        }
    }

    /// Parses a wire value.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        match raw.trim() {
            "standard" => Some(Self::Standard),
            "deep_lock" => Some(Self::DeepLock),
            "research" => Some(Self::Research),
            _ => None,
        }
    }
}

/// What one 1-click Laser toggle should do.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum LaserAction {
    /// Start a new session for today's Highlight.
    Start,
    /// Pause the currently active session.
    Pause,
}

/// The toggle is stateless on the wire: an active session pauses, otherwise
/// a new session starts.
#[must_use]
pub const fn next_action(has_active_session: bool) -> LaserAction {
    if has_active_session {
        LaserAction::Pause
    } else {
        LaserAction::Start
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn modes_round_trip_and_reject_unknown_values() {
        for mode in [
            LaserMode::Standard,
            LaserMode::DeepLock,
            LaserMode::Research,
        ] {
            assert_eq!(LaserMode::parse(mode.as_str()), Some(mode));
        }
        assert_eq!(LaserMode::parse("turbo"), None);
    }

    #[test]
    fn toggle_pauses_an_active_session_and_starts_otherwise() {
        assert_eq!(next_action(true), LaserAction::Pause);
        assert_eq!(next_action(false), LaserAction::Start);
    }
}
