//! Active Season rules (Doc 02 §1.2 Stage 3; `identity.season_changed`
//! gating for TASK-101).

/// Maximum characters in `identity_profiles.active_season_name`.
pub const MAX_SEASON_CHARS: usize = 64;

/// A validated Active Season name.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ActiveSeason(String);

impl ActiveSeason {
    /// Parses and trims a season name; blank or overlong names are rejected.
    pub fn parse(raw: &str) -> Result<Self, SeasonError> {
        let trimmed = raw.trim();
        if trimmed.is_empty() || trimmed.chars().count() > MAX_SEASON_CHARS {
            return Err(SeasonError(trimmed.to_owned()));
        }
        Ok(Self(trimmed.to_owned()))
    }

    /// The stored season name.
    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

/// An invalid Active Season name.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("an Active Season needs 1–{MAX_SEASON_CHARS} characters, got \"{0}\"")]
pub struct SeasonError(pub String);

/// True when the stored season differs from the submitted one — i.e. when
/// `identity.season_changed` must be emitted.
#[must_use]
pub fn season_changed(previous: Option<&str>, next: &str) -> bool {
    previous.map(str::trim) != Some(next.trim())
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn blank_and_overlong_names_are_rejected() {
        assert!(ActiveSeason::parse("   ").is_err());
        assert!(ActiveSeason::parse(&"x".repeat(MAX_SEASON_CHARS + 1)).is_err());
    }

    #[test]
    fn names_are_trimmed() {
        let season = ActiveSeason::parse("  Seed Capitalisation Sprint ").expect("valid season");
        assert_eq!(season.as_str(), "Seed Capitalisation Sprint");
    }

    #[test]
    fn change_detection_covers_first_set_and_no_op() {
        assert!(season_changed(None, "Seed Capitalisation Sprint"));
        assert!(season_changed(
            Some("Relational Repair"),
            "Seed Capitalisation Sprint"
        ));
        assert!(!season_changed(
            Some("Seed Capitalisation Sprint"),
            " Seed Capitalisation Sprint "
        ));
    }
}
