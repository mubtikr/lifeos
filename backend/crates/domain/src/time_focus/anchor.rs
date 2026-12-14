//! Evening Memory Anchor rules (Doc 02 §2.2): one sentence answering "what
//! made today distinct", optional photo key, and 1–5 Focus Integrity /
//! Energy Level ratings.

/// Maximum characters in `memory_anchors.sentence`.
pub const MAX_SENTENCE_CHARS: usize = 500;
/// Maximum characters in `memory_anchors.photo_r2_key`.
pub const MAX_PHOTO_KEY_CHARS: usize = 300;

/// A validated Evening Memory Anchor write.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MemoryAnchorDraft {
    /// The single distinguishing sentence.
    pub sentence: String,
    /// Optional object-storage key of the day's photo.
    pub photo_r2_key: Option<String>,
    /// Energy Level, 1–5.
    pub energy_rating: Option<i16>,
    /// Focus Integrity, 1–5.
    pub focus_rating: Option<i16>,
}

/// An invalid Memory Anchor write.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("{0}")]
pub struct AnchorError(pub String);

fn rating(label: &str, value: Option<i16>) -> Result<Option<i16>, AnchorError> {
    match value {
        Some(raw) if !(1..=5).contains(&raw) => Err(AnchorError(format!(
            "{label} must be between 1 and 5, got {raw}"
        ))),
        other => Ok(other),
    }
}

/// Validates and normalises a Memory Anchor write (task AC1: 1 sentence +
/// energy/focus ratings 1–5).
pub fn validate_anchor(
    sentence: &str,
    photo_r2_key: Option<&str>,
    energy_rating: Option<i16>,
    focus_rating: Option<i16>,
) -> Result<MemoryAnchorDraft, AnchorError> {
    let trimmed = sentence.trim();
    if trimmed.is_empty() {
        return Err(AnchorError("a Memory Anchor needs one sentence".to_owned()));
    }
    if trimmed.chars().count() > MAX_SENTENCE_CHARS {
        return Err(AnchorError(format!(
            "a Memory Anchor sentence must be at most {MAX_SENTENCE_CHARS} characters"
        )));
    }
    let photo = photo_r2_key.map(str::trim).filter(|key| !key.is_empty());
    if let Some(key) = photo {
        if key.chars().count() > MAX_PHOTO_KEY_CHARS {
            return Err(AnchorError(format!(
                "a photo key must be at most {MAX_PHOTO_KEY_CHARS} characters"
            )));
        }
    }
    Ok(MemoryAnchorDraft {
        sentence: trimmed.to_owned(),
        photo_r2_key: photo.map(str::to_owned),
        energy_rating: rating("energy_rating", energy_rating)?,
        focus_rating: rating("focus_rating", focus_rating)?,
    })
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn a_single_sentence_with_valid_ratings_passes() {
        let draft = validate_anchor(
            "  Walked the Nile corniche at Maghrib with baba.  ",
            Some("memory-anchors/u/2026-12-14/a.jpg"),
            Some(4),
            Some(5),
        )
        .expect("valid anchor");
        assert_eq!(
            draft.sentence,
            "Walked the Nile corniche at Maghrib with baba."
        );
        assert_eq!(draft.energy_rating, Some(4));
        assert_eq!(draft.focus_rating, Some(5));
    }

    #[test]
    fn blank_and_overlong_sentences_are_rejected() {
        assert!(validate_anchor("   ", None, None, None).is_err());
        let overlong = "x".repeat(MAX_SENTENCE_CHARS + 1);
        assert!(validate_anchor(&overlong, None, None, None).is_err());
    }

    #[test]
    fn ratings_outside_one_to_five_are_rejected() {
        for bad in [0, 6, -1] {
            assert!(
                validate_anchor("A distinct Tuesday", None, Some(bad), None).is_err(),
                "energy {bad} must be rejected"
            );
            assert!(
                validate_anchor("A distinct Tuesday", None, None, Some(bad)).is_err(),
                "focus {bad} must be rejected"
            );
        }
        for good in 1..=5 {
            assert!(validate_anchor("A distinct Tuesday", None, Some(good), Some(good)).is_ok());
        }
    }

    #[test]
    fn blank_photo_keys_normalise_to_none() {
        let draft =
            validate_anchor("A distinct Tuesday", Some("   "), None, None).expect("valid anchor");
        assert_eq!(draft.photo_r2_key, None);
    }
}
