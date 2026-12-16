//! 4-Tier Value-First Acquisition Waterfall ordering law (Doc 03 §5.2-3).

/// One rung of the value-first waterfall, in strict evaluation order.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Tier {
    /// Tier 1 — Owned inventory (hybrid RAG over books/notes/courses).
    Owned,
    /// Tier 2 — Active subscription unlock check (0 EGP extra cost).
    ActiveSubscription,
    /// Tier 3 — High-quality free alternative web search.
    FreeAlternatives,
    /// Tier 4 — Best-price / cheapest quality paid option.
    CheapestPaid,
}

impl Tier {
    /// Wire string stored in `acquisition_recommendations.tier_resolved`.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Owned => "tier_1_owned",
            Self::ActiveSubscription => "tier_2_active_subscription",
            Self::FreeAlternatives => "tier_3_free_alternatives",
            Self::CheapestPaid => "tier_4_cheapest_paid",
        }
    }

    /// 1-based tier number.
    #[must_use]
    pub const fn number(self) -> u8 {
        match self {
            Self::Owned => 1,
            Self::ActiveSubscription => 2,
            Self::FreeAlternatives => 3,
            Self::CheapestPaid => 4,
        }
    }

    /// Parses the stored wire string.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        match raw.trim() {
            "tier_1_owned" => Some(Self::Owned),
            "tier_2_active_subscription" => Some(Self::ActiveSubscription),
            "tier_3_free_alternatives" => Some(Self::FreeAlternatives),
            "tier_4_cheapest_paid" => Some(Self::CheapestPaid),
            _ => None,
        }
    }
}

/// What each tier produced before ordering is applied.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct TierEvidence {
    /// Number of Tier-1 owned hits.
    pub owned_hits: usize,
    /// Number of Tier-2 included-course hits.
    pub subscription_hits: usize,
    /// Number of Tier-3 free alternatives.
    pub free_hits: usize,
    /// Number of Tier-4 paid candidates.
    pub paid_hits: usize,
}

/// Resolves the tier in strict value-first order: `CheapestPaid` is returned
/// only when Tiers 1–3 are all empty (Doc 03 §5.2-3, AC 1).
#[must_use]
pub fn resolve_tier(evidence: TierEvidence) -> Option<Tier> {
    if evidence.owned_hits > 0 {
        Some(Tier::Owned)
    } else if evidence.subscription_hits > 0 {
        Some(Tier::ActiveSubscription)
    } else if evidence.free_hits > 0 {
        Some(Tier::FreeAlternatives)
    } else if evidence.paid_hits > 0 {
        Some(Tier::CheapestPaid)
    } else {
        None
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn paid_resolution_cannot_exist_while_higher_tier_resolves() {
        let evidence = TierEvidence {
            owned_hits: 1,
            subscription_hits: 2,
            free_hits: 3,
            paid_hits: 4,
        };
        assert_eq!(resolve_tier(evidence), Some(Tier::Owned));

        let subscribed = TierEvidence {
            owned_hits: 0,
            subscription_hits: 2,
            free_hits: 3,
            paid_hits: 4,
        };
        assert_eq!(resolve_tier(subscribed), Some(Tier::ActiveSubscription));

        let free = TierEvidence {
            paid_hits: 4,
            free_hits: 1,
            ..TierEvidence::default()
        };
        assert_eq!(resolve_tier(free), Some(Tier::FreeAlternatives));
    }

    #[test]
    fn paid_resolves_only_when_tiers_one_to_three_are_empty() {
        let paid = TierEvidence {
            paid_hits: 1,
            ..TierEvidence::default()
        };
        assert_eq!(resolve_tier(paid), Some(Tier::CheapestPaid));
        assert_eq!(resolve_tier(TierEvidence::default()), None);
    }

    #[test]
    fn tier_wire_strings_round_trip_with_numbers() {
        for tier in [
            Tier::Owned,
            Tier::ActiveSubscription,
            Tier::FreeAlternatives,
            Tier::CheapestPaid,
        ] {
            assert_eq!(Tier::parse(tier.as_str()), Some(tier));
            assert_eq!(tier.number(), tier.as_str().as_bytes()[5] - b'0');
        }
    }
}
