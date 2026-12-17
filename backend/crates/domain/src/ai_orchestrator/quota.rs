//! Quota budget allocation math for OpenCode Go System 2 calls
//! (Doc 04 §3.1-24, TASK-404 AC2).
//!
//! Rolling windows (20% per 5 hours, 50% per week, 100% per month) map to
//! token caps on the monthly pool; the budget is split 60% interactive &
//! rituals, 30% off-peak Weekly Life Review, 10% urgent escalations.

use serde::{Deserialize, Serialize};

/// Rolling quota window enforced by OpenCode Go (Doc 04 §3.1-24).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum QuotaWindow {
    /// 5-hour rolling window (20% of the monthly pool).
    FiveHour,
    /// 7-day rolling window (50% of the monthly pool).
    Week,
    /// 30-day rolling window (100% of the monthly pool).
    Month,
}

impl QuotaWindow {
    /// Stable wire/ledger label.
    #[must_use]
    pub const fn label(self) -> &'static str {
        match self {
            Self::FiveHour => "5h",
            Self::Week => "week",
            Self::Month => "month",
        }
    }

    /// PostgreSQL interval literal for the rolling window.
    #[must_use]
    pub const fn sql_interval(self) -> &'static str {
        match self {
            Self::FiveHour => "5 hours",
            Self::Week => "7 days",
            Self::Month => "30 days",
        }
    }

    /// Token cap for this window from [`QuotaCaps`].
    #[must_use]
    pub const fn cap(self, caps: &QuotaCaps) -> u64 {
        match self {
            Self::FiveHour => caps.five_hour_tokens,
            Self::Week => caps.week_tokens,
            Self::Month => caps.month_tokens,
        }
    }
}

/// Token caps of the rolling windows. Defaults mirror the 20/50/100 ratios of
/// Doc 04 §3.1-24 on a 100k monthly token pool.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct QuotaCaps {
    /// 5-hour window cap (default 20,000 tokens).
    pub five_hour_tokens: u64,
    /// 7-day window cap (default 50,000 tokens).
    pub week_tokens: u64,
    /// 30-day window cap (default 100,000 tokens).
    pub month_tokens: u64,
}

impl Default for QuotaCaps {
    fn default() -> Self {
        Self {
            five_hour_tokens: 20_000,
            week_tokens: 50_000,
            month_tokens: 100_000,
        }
    }
}

/// The three budget buckets of the allocator (Doc 04 §3.1-24).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum QuotaPurpose {
    /// Interactive chats + Morning/Evening rituals (60% reserved).
    Interactive,
    /// Weekly Life Review & strategy synthesis, scheduled off-peak (30%).
    WeeklyReview,
    /// Urgent System 1 escalations (10% buffer).
    Escalation,
}

impl QuotaPurpose {
    /// Stable wire string stored in `ai_quota_usage.purpose`.
    #[must_use]
    pub const fn wire_value(self) -> &'static str {
        match self {
            Self::Interactive => "interactive",
            Self::WeeklyReview => "weekly_review",
            Self::Escalation => "escalation",
        }
    }

    /// Parses the wire string; unknown values map to `None`.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        match raw.trim() {
            "interactive" => Some(Self::Interactive),
            "weekly_review" => Some(Self::WeeklyReview),
            "escalation" => Some(Self::Escalation),
            _ => None,
        }
    }

    /// Reserved share of the quota in percent (60 / 30 / 10).
    #[must_use]
    pub const fn bucket_cap_pct(self) -> u8 {
        match self {
            Self::Interactive => 60,
            Self::WeeklyReview => 30,
            Self::Escalation => 10,
        }
    }

    /// True only for the urgent escalation buffer.
    #[must_use]
    pub const fn is_urgent(self) -> bool {
        matches!(self, Self::Escalation)
    }

    /// Background work is non-interactive and can move off-peak.
    #[must_use]
    pub const fn is_background(self) -> bool {
        matches!(self, Self::WeeklyReview)
    }
}

/// Deferral threshold: non-urgent background work defers above 85% of the
/// 5-hour rolling window while interactive capacity is preserved (TASK-404 AC2).
pub const DEFER_THRESHOLD_PCT: f64 = 85.0;

/// Usage percentage of a window against its cap (`0.0`..=`100.0+`).
#[must_use]
pub fn usage_pct(used_tokens: u64, cap_tokens: u64) -> f64 {
    if cap_tokens == 0 {
        return 100.0;
    }
    #[allow(clippy::cast_precision_loss)]
    let pct = (used_tokens as f64 / cap_tokens as f64) * 100.0;
    pct
}

/// AC2: non-urgent background jobs defer automatically once usage exceeds 85%
/// of the 5-hour rolling window. Interactive and urgent purposes never defer.
#[must_use]
pub fn defer_needed(five_hour_pct: f64, purpose: QuotaPurpose) -> bool {
    purpose.is_background() && !purpose.is_urgent() && five_hour_pct > DEFER_THRESHOLD_PCT
}

/// A window is exhausted once usage reaches its cap.
#[must_use]
pub fn window_exhausted(pct: f64) -> bool {
    pct >= 100.0
}

/// A purpose's reserved bucket is exhausted once its 30-day usage reaches its
/// share of the monthly cap (60% interactive, 30% weekly review, 10%
/// escalations — Doc 04 §3.1-24).
#[must_use]
pub fn bucket_exhausted(purpose: QuotaPurpose, bucket_pct: f64) -> bool {
    bucket_pct >= f64::from(purpose.bucket_cap_pct())
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn non_urgent_purposes_defer_above_85_pct_of_five_hour_window() {
        assert!(defer_needed(85.1, QuotaPurpose::WeeklyReview));
        assert!(defer_needed(90.0, QuotaPurpose::WeeklyReview));
        assert!(!defer_needed(85.0, QuotaPurpose::WeeklyReview));
        assert!(!defer_needed(50.0, QuotaPurpose::WeeklyReview));
        // Interactive chats and urgent escalations never defer.
        assert!(!defer_needed(99.0, QuotaPurpose::Interactive));
        assert!(!defer_needed(99.0, QuotaPurpose::Escalation));
    }

    #[test]
    fn buckets_and_caps_match_doc_04() {
        assert_eq!(QuotaPurpose::Interactive.bucket_cap_pct(), 60);
        assert_eq!(QuotaPurpose::WeeklyReview.bucket_cap_pct(), 30);
        assert_eq!(QuotaPurpose::Escalation.bucket_cap_pct(), 10);
        assert!(QuotaPurpose::Escalation.is_urgent());
        assert_eq!(
            QuotaPurpose::parse("weekly_review"),
            Some(QuotaPurpose::WeeklyReview)
        );
        assert_eq!(QuotaPurpose::parse("other"), None);
        let caps = QuotaCaps::default();
        assert_eq!(QuotaWindow::FiveHour.cap(&caps), 20_000);
        assert_eq!(QuotaWindow::Week.cap(&caps), 50_000);
        assert_eq!(QuotaWindow::Month.cap(&caps), 100_000);
        assert!((usage_pct(17_100, 20_000) - 85.5).abs() < 1e-9);
        assert!(window_exhausted(100.0));
        assert!(!window_exhausted(99.9));
    }

    #[test]
    fn reserved_buckets_enforce_60_30_10_shares() {
        assert!(!bucket_exhausted(QuotaPurpose::Interactive, 59.9));
        assert!(bucket_exhausted(QuotaPurpose::Interactive, 60.0));
        assert!(!bucket_exhausted(QuotaPurpose::WeeklyReview, 29.9));
        assert!(bucket_exhausted(QuotaPurpose::WeeklyReview, 30.0));
        assert!(!bucket_exhausted(QuotaPurpose::Escalation, 9.9));
        assert!(bucket_exhausted(QuotaPurpose::Escalation, 10.0));
    }
}
