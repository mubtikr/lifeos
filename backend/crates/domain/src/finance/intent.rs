//! The 5-bucket intent taxonomy plus the two isolation buckets required by the
//! task (Doc 03 §4.3, Doc 04 §2.2 schema 1, Doc 07 §4.1 fixture 22).

/// One intent bucket stored in `transactions.intent_bucket` / `budgets`.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum IntentBucket {
    /// Contractual obligations, rent, utilities, clinical maintenance,
    /// essential transit (Doc 03 §4.3 "Essential Needs").
    EssentialNeed,
    /// Infrastructure, tooling, domains, advertising capital.
    BusinessInvestment,
    /// Books, courses, mentorship, fitness equipment.
    SelfGrowth,
    /// Zakat, sadaqah, familial maintenance.
    CharityFamily,
    /// Discretionary hospitality, entertainment, retail.
    LifestyleWant,
    /// Paired internal liquidity routing (Doc 07 §4.1-22).
    InternalTransfer,
    /// Loans / corporate advances / IOUs isolated from spending (Doc 03 §4.4-8).
    DebtReimbursable,
}

impl IntentBucket {
    /// Wire form stored in PostgreSQL.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::EssentialNeed => "essential_need",
            Self::BusinessInvestment => "business_investment",
            Self::SelfGrowth => "self_growth",
            Self::CharityFamily => "charity_family",
            Self::LifestyleWant => "lifestyle_want",
            Self::InternalTransfer => "internal_transfer",
            Self::DebtReimbursable => "debt_reimbursable",
        }
    }

    /// Parses the wire form (used for Laya choices and stored rows).
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        match value {
            "essential_need" => Some(Self::EssentialNeed),
            "business_investment" => Some(Self::BusinessInvestment),
            "self_growth" => Some(Self::SelfGrowth),
            "charity_family" => Some(Self::CharityFamily),
            "lifestyle_want" => Some(Self::LifestyleWant),
            "internal_transfer" => Some(Self::InternalTransfer),
            "debt_reimbursable" => Some(Self::DebtReimbursable),
            _ => None,
        }
    }

    /// Buckets excluded from spending totals: paired transfers have zero net
    /// spend impact (Doc 07 §4.1-22) and Debt/IOU stays in the
    /// receivable-liability ledger (Doc 03 §4.4-8).
    #[must_use]
    pub const fn is_net_spend(self) -> bool {
        !matches!(self, Self::InternalTransfer | Self::DebtReimbursable)
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    const ALL: [IntentBucket; 7] = [
        IntentBucket::EssentialNeed,
        IntentBucket::BusinessInvestment,
        IntentBucket::SelfGrowth,
        IntentBucket::CharityFamily,
        IntentBucket::LifestyleWant,
        IntentBucket::InternalTransfer,
        IntentBucket::DebtReimbursable,
    ];

    #[test]
    fn wire_roundtrip_covers_all_seven_buckets() {
        for bucket in ALL {
            assert_eq!(IntentBucket::parse(bucket.as_str()), Some(bucket));
        }
        assert_eq!(IntentBucket::parse("savings"), None);
    }

    #[test]
    fn only_isolated_buckets_are_excluded_from_net_spend() {
        assert!(IntentBucket::EssentialNeed.is_net_spend());
        assert!(IntentBucket::BusinessInvestment.is_net_spend());
        assert!(IntentBucket::SelfGrowth.is_net_spend());
        assert!(IntentBucket::CharityFamily.is_net_spend());
        assert!(IntentBucket::LifestyleWant.is_net_spend());
        assert!(!IntentBucket::InternalTransfer.is_net_spend());
        assert!(!IntentBucket::DebtReimbursable.is_net_spend());
    }
}
