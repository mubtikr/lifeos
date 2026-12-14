//! Stage 1's 3-Year Vision: one non-blank target per life pillar
//! (Doc 02 §1.2 "3-Year Vision Target across 7 core pillars").

use crate::identity::pillar::{PillarKey, ALL_PILLARS};

/// Maximum characters in one pillar's vision entry.
pub const MAX_VISION_TEXT_CHARS: usize = 500;

/// One pillar's 3-Year Vision entry.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PillarVision {
    /// The pillar this entry describes.
    pub pillar: PillarKey,
    /// The target "Ordinary Tuesday" narrative for the pillar.
    pub text: String,
}

/// Vision-coverage violations.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum VisionError {
    /// A pillar has no vision entry.
    #[error("the 3-Year Vision is missing the {0} pillar")]
    MissingPillar(PillarKey),
    /// A pillar appeared twice.
    #[error("the 3-Year Vision repeats the {0} pillar")]
    DuplicatePillar(PillarKey),
    /// An entry was blank.
    #[error("the {0} pillar vision cannot be blank")]
    BlankText(PillarKey),
    /// An entry exceeded [`MAX_VISION_TEXT_CHARS`].
    #[error("the {0} pillar vision must be at most {MAX_VISION_TEXT_CHARS} characters")]
    TextTooLong(PillarKey),
}

/// Requires exactly one non-blank entry for each of the seven pillars.
pub fn validate_vision(entries: &[PillarVision]) -> Result<(), VisionError> {
    for pillar in ALL_PILLARS {
        let matches: Vec<&PillarVision> = entries
            .iter()
            .filter(|entry| entry.pillar == pillar)
            .collect();
        match matches.len() {
            0 => return Err(VisionError::MissingPillar(pillar)),
            1 => {}
            _ => return Err(VisionError::DuplicatePillar(pillar)),
        }
        if let Some(entry) = matches.first() {
            let text = entry.text.trim();
            if text.is_empty() {
                return Err(VisionError::BlankText(pillar));
            }
            if text.chars().count() > MAX_VISION_TEXT_CHARS {
                return Err(VisionError::TextTooLong(pillar));
            }
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    fn complete_vision() -> Vec<PillarVision> {
        ALL_PILLARS
            .into_iter()
            .map(|pillar| PillarVision {
                pillar,
                text: format!("An ordinary Tuesday that honours {pillar}"),
            })
            .collect()
    }

    #[test]
    fn a_complete_seven_pillar_vision_passes() {
        assert!(validate_vision(&complete_vision()).is_ok());
    }

    #[test]
    fn a_missing_pillar_is_rejected() {
        let mut entries = complete_vision();
        entries.retain(|entry| entry.pillar != PillarKey::Finance);
        assert_eq!(
            validate_vision(&entries),
            Err(VisionError::MissingPillar(PillarKey::Finance))
        );
    }

    #[test]
    fn duplicate_and_blank_entries_are_rejected() {
        let mut entries = complete_vision();
        entries.push(PillarVision {
            pillar: PillarKey::Deen,
            text: "again".to_owned(),
        });
        assert_eq!(
            validate_vision(&entries),
            Err(VisionError::DuplicatePillar(PillarKey::Deen))
        );

        let mut blank = complete_vision();
        blank[0].text = "   ".to_owned();
        assert_eq!(
            validate_vision(&blank),
            Err(VisionError::BlankText(blank[0].pillar))
        );
    }

    #[test]
    fn an_overlong_entry_is_rejected() {
        let mut entries = complete_vision();
        entries[1].text = "x".repeat(MAX_VISION_TEXT_CHARS + 1);
        assert_eq!(
            validate_vision(&entries),
            Err(VisionError::TextTooLong(entries[1].pillar))
        );
    }
}
