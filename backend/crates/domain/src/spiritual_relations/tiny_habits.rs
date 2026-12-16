//! Quran/Adhkar tiny-habit presets (Doc 02 §6.2-5, TASK-401).
//!
//! Pure constants: micro-habit scaffolding attaches small spiritual habits to
//! biological / liturgical anchors (1 page of Quran immediately following Fajr
//! prayer; morning Adhkar following breakfast). Creating the habit itself
//! flows through the existing TASK-303A habits API — this module only owns the
//! preset vocabulary so the UI never invents copy.

/// One micro-habit preset attached to a daily anchor.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct TinyHabitPreset {
    /// Stable preset key.
    pub key: &'static str,
    /// English title.
    pub title_en: &'static str,
    /// Arabic title.
    pub title_ar: &'static str,
    /// Anchor event key the habit attaches to.
    pub anchor_event: &'static str,
    /// The tiny seed action (BJ Fogg micro-step).
    pub seed_action: &'static str,
}

/// The Doc 02 §6.2-5 scaffolding presets.
pub const TINY_HABIT_PRESETS: [TinyHabitPreset; 2] = [
    TinyHabitPreset {
        key: "quran_after_fajr",
        title_en: "1 page of Quran after Fajr",
        title_ar: "صفحة من القرآن بعد الفجر",
        anchor_event: "after_fajr",
        seed_action: "Read 1 page of Quran",
    },
    TinyHabitPreset {
        key: "morning_adhkar_after_breakfast",
        title_en: "Morning Adhkar after breakfast",
        title_ar: "أذكار الصباح بعد الفطور",
        anchor_event: "after_breakfast",
        seed_action: "Read morning Adhkar",
    },
];

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::TINY_HABIT_PRESETS;

    #[test]
    fn tiny_habit_presets_match_doc_02_scaffolding_wording() {
        assert_eq!(TINY_HABIT_PRESETS.len(), 2);
        let quran = TINY_HABIT_PRESETS
            .iter()
            .find(|preset| preset.key == "quran_after_fajr")
            .unwrap();
        assert!(quran.title_en.contains("Quran"));
        assert!(quran.title_en.contains("Fajr"));
        assert_eq!(quran.anchor_event, "after_fajr");

        let adhkar = TINY_HABIT_PRESETS
            .iter()
            .find(|preset| preset.key == "morning_adhkar_after_breakfast")
            .unwrap();
        assert!(adhkar.title_en.contains("Adhkar"));
        assert!(adhkar.title_en.contains("breakfast"));
        assert_eq!(adhkar.anchor_event, "after_breakfast");

        for preset in TINY_HABIT_PRESETS {
            assert!(!preset.title_en.is_empty());
            assert!(!preset.title_ar.is_empty());
            assert!(!preset.seed_action.is_empty());
        }
    }
}
