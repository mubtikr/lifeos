//! Hourly Focus Curve with the Days 1–14 cold-start preset (TASK-501;
//! Doc 02 §2.4-11).
//!
//! Until 14 full days of passive Mac telemetry exist, the curve is the
//! onboarding chronotype preset (default: post-Fajr/morning `deep_creative`,
//! midday `operational_work`, post-Asr `physical_errand`, post-Maghrib
//! `social_relational`). On Day 15 the learned telemetry-weighted curve
//! takes over.

use crate::identity::ChronotypePreset;

use super::profile::CognitiveProfile;

/// Hours in one civil day.
pub const HOURS_PER_DAY: usize = 24;
/// Days of telemetry required before the learned curve replaces the preset.
pub const COLD_START_MIN_DAYS: u32 = 14;

/// Weighted focus minutes per local hour (`[u32; 24]`).
pub type FocusHistogram = [u32; HOURS_PER_DAY];

/// Post-Fajr default preset: morning deep_creative peak, midday operational
/// work, post-Asr errand dip, post-Maghrib social window.
const POST_FAJR_CURVE: [u8; HOURS_PER_DAY] = [
    10, 10, 10, 10, 10, 40, 85, 95, 95, 95, 90, 75, 70, 70, 65, 50, 45, 45, 40, 55, 55, 50, 40, 20,
];

/// Mid-morning preset: the deep-work peak shifts to 09:00–12:00.
const MID_MORNING_CURVE: [u8; HOURS_PER_DAY] = [
    10, 10, 10, 10, 10, 30, 55, 70, 85, 95, 95, 95, 85, 70, 65, 50, 45, 45, 40, 55, 55, 50, 40, 20,
];

/// Evening preset: the deep-work peak moves after Isha (18:00–22:00).
const EVENING_CURVE: [u8; HOURS_PER_DAY] = [
    10, 10, 10, 10, 10, 25, 40, 50, 55, 60, 60, 65, 65, 65, 65, 55, 55, 60, 85, 95, 95, 90, 70, 40,
];

/// A 24-hour focus curve with per-hour scores in `0..=100`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct HourlyFocusCurve {
    scores: [u8; HOURS_PER_DAY],
}

impl HourlyFocusCurve {
    /// Wraps an explicit 24-value curve.
    #[must_use]
    pub const fn new(scores: [u8; HOURS_PER_DAY]) -> Self {
        Self { scores }
    }

    /// The raw hourly scores.
    #[must_use]
    pub const fn scores(&self) -> &[u8; HOURS_PER_DAY] {
        &self.scores
    }

    /// The curve value for a local hour (`0..24`); out-of-range hours read 0.
    #[must_use]
    pub fn score_at_hour(&self, hour: u8) -> u8 {
        self.scores.get(usize::from(hour)).copied().unwrap_or(0)
    }

    /// The curve value for a local minute of day.
    #[must_use]
    pub fn score_at_minute(&self, local_minute: u16) -> u8 {
        let hour = u8::try_from((local_minute / 60).min(23)).unwrap_or(23);
        self.score_at_hour(hour)
    }

    /// The cold-start curve for onboarding Days 1–14 (Doc 02 §2.4-11).
    #[must_use]
    pub const fn from_chronotype(preset: ChronotypePreset) -> Self {
        let scores = match preset {
            ChronotypePreset::PostFajr => POST_FAJR_CURVE,
            ChronotypePreset::MidMorning => MID_MORNING_CURVE,
            ChronotypePreset::Evening => EVENING_CURVE,
        };
        Self { scores }
    }

    /// The learned curve from 14+ days of weighted focus minutes. Returns
    /// `None` when the histogram holds no focus at all (caller keeps the
    /// chronotype preset).
    #[must_use]
    pub fn from_histogram(histogram: &FocusHistogram) -> Option<Self> {
        let max = histogram.iter().copied().max().unwrap_or(0);
        if max == 0 {
            return None;
        }
        let mut scores = [0_u8; HOURS_PER_DAY];
        for (hour, minutes) in histogram.iter().enumerate() {
            let scaled = u64::from(*minutes) * 100 / u64::from(max);
            scores[hour] = u8::try_from(scaled.min(100)).unwrap_or(100);
        }
        Some(Self { scores })
    }

    /// How well `profile` fits this curve at a local minute (0–100; 100 =
    /// the hour reads exactly the profile's ideal focus level).
    #[must_use]
    pub fn profile_fit(&self, profile: CognitiveProfile, local_minute: u16) -> u8 {
        let curve = i16::from(self.score_at_minute(local_minute));
        let ideal = i16::from(profile.ideal_focus());
        let deviation = u8::try_from((curve - ideal).unsigned_abs().min(100)).unwrap_or(100);
        100_u8.saturating_sub(deviation)
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn cold_start_presets_place_their_peak_where_doc_02_says() {
        let post_fajr = HourlyFocusCurve::from_chronotype(ChronotypePreset::PostFajr);
        let morning_peak = post_fajr.score_at_hour(8);
        assert!(morning_peak >= 90);
        assert!(post_fajr.score_at_hour(3) <= 10);

        let mid = HourlyFocusCurve::from_chronotype(ChronotypePreset::MidMorning);
        assert!(mid.score_at_hour(10) >= 90);
        assert!(mid.score_at_hour(6) < mid.score_at_hour(10));

        let evening = HourlyFocusCurve::from_chronotype(ChronotypePreset::Evening);
        assert!(evening.score_at_hour(19) >= 90);
        assert!(evening.score_at_hour(8) < evening.score_at_hour(19));
    }

    #[test]
    fn histogram_curve_normalises_to_the_peak_hour() {
        let mut histogram: FocusHistogram = [0; HOURS_PER_DAY];
        histogram[9] = 240;
        histogram[14] = 120;
        let curve = HourlyFocusCurve::from_histogram(&histogram).unwrap();
        assert_eq!(curve.score_at_hour(9), 100);
        assert_eq!(curve.score_at_hour(14), 50);
        assert_eq!(curve.score_at_hour(2), 0);
        assert!(HourlyFocusCurve::from_histogram(&[0; HOURS_PER_DAY]).is_none());
    }

    #[test]
    fn minute_and_hour_lookups_agree_and_bound_out_of_range() {
        let curve =
            HourlyFocusCurve::new(std::array::from_fn(|hour| u8::try_from(hour).unwrap_or(0)));
        assert_eq!(curve.score_at_hour(5), 5);
        assert_eq!(curve.score_at_hour(24), 0);
        assert_eq!(curve.score_at_hour(255), 0);
        assert_eq!(curve.score_at_minute(5 * 60 + 59), 5);
        assert_eq!(curve.score_at_minute(23 * 60 + 30), 23);
        assert_eq!(curve.scores().len(), 24);
    }

    #[test]
    fn profile_fit_rewards_the_matching_energy_band() {
        let peak = HourlyFocusCurve::new([90; HOURS_PER_DAY]);
        assert_eq!(
            peak.profile_fit(CognitiveProfile::DeepCreative, 8 * 60),
            100
        );
        assert_eq!(peak.profile_fit(CognitiveProfile::LightAdmin, 8 * 60), 45);
        let low = HourlyFocusCurve::new([35; HOURS_PER_DAY]);
        assert_eq!(low.profile_fit(CognitiveProfile::LightAdmin, 15 * 60), 100);
        assert_eq!(low.profile_fit(CognitiveProfile::DeepCreative, 15 * 60), 45);
        let extreme = HourlyFocusCurve::new([0; HOURS_PER_DAY]);
        assert_eq!(
            extreme.profile_fit(CognitiveProfile::DeepCreative, 0),
            10,
            "0 vs ideal 90 = deviation 90 → fit 10"
        );
    }
}
