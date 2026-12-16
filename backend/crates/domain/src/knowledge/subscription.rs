//! Active subscription value objects and exact annual-savings math
//! (Doc 03 §5.2-14/15, Doc 06 §2.3-4: `Decimal`, never float).

use rust_decimal::Decimal;

use super::error::KnowledgeError;

/// Maximum characters of a subscription provider name.
pub const MAX_PROVIDER_CHARS: usize = 120;

/// How often a subscription renews.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum BillingCycle {
    /// Billed every week.
    Weekly,
    /// Billed every month.
    Monthly,
    /// Billed every quarter.
    Quarterly,
    /// Billed every year.
    Yearly,
}

impl BillingCycle {
    /// Every accepted billing cycle.
    pub const ALL: [Self; 4] = [Self::Weekly, Self::Monthly, Self::Quarterly, Self::Yearly];

    /// The `subscriptions.billing_cycle` wire string.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Weekly => "weekly",
            Self::Monthly => "monthly",
            Self::Quarterly => "quarterly",
            Self::Yearly => "yearly",
        }
    }

    /// Parses the wire string (case-insensitive).
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        match raw.trim().to_ascii_lowercase().as_str() {
            "weekly" => Some(Self::Weekly),
            "monthly" => Some(Self::Monthly),
            "quarterly" => Some(Self::Quarterly),
            "yearly" => Some(Self::Yearly),
            _ => None,
        }
    }

    /// Renewals per year used by the annual-savings math.
    #[must_use]
    pub const fn renewals_per_year(self) -> u32 {
        match self {
            Self::Weekly => 52,
            Self::Monthly => 12,
            Self::Quarterly => 4,
            Self::Yearly => 1,
        }
    }
}

/// Exact annual cost of `cost` at `cycle` (Doc 03 §5.2-15 "save X EGP/year").
pub fn annual_cost(cost: Decimal, cycle: BillingCycle) -> Result<Decimal, KnowledgeError> {
    if cost.is_sign_negative() {
        return Err(KnowledgeError::Validation(
            "subscription cost must be non-negative".to_owned(),
        ));
    }
    cost.checked_mul(Decimal::from(cycle.renewals_per_year()))
        .ok_or_else(|| KnowledgeError::Validation("annual subscription cost overflowed".to_owned()))
}

/// Validates and trims a provider name: 1..=`MAX_PROVIDER_CHARS` characters.
pub fn validate_provider(raw: &str) -> Result<String, KnowledgeError> {
    let trimmed = raw.trim();
    if trimmed.is_empty() || trimmed.chars().count() > MAX_PROVIDER_CHARS {
        return Err(KnowledgeError::Validation(format!(
            "provider_name needs 1–{MAX_PROVIDER_CHARS} characters"
        )));
    }
    Ok(trimmed.to_owned())
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::str::FromStr;

    use super::*;

    fn dec(raw: &str) -> Decimal {
        Decimal::from_str(raw).unwrap()
    }

    #[test]
    fn annual_savings_math_is_exact_per_cycle() {
        assert_eq!(
            annual_cost(dec("299.0000"), BillingCycle::Monthly).unwrap(),
            dec("3588.0000")
        );
        assert_eq!(
            annual_cost(dec("99.9900"), BillingCycle::Quarterly).unwrap(),
            dec("399.9600")
        );
        assert_eq!(
            annual_cost(dec("1200.0000"), BillingCycle::Yearly).unwrap(),
            dec("1200.0000")
        );
        assert_eq!(
            annual_cost(dec("25.0000"), BillingCycle::Weekly).unwrap(),
            dec("1300.0000")
        );
    }

    #[test]
    fn negative_cost_and_blank_provider_are_rejected() {
        assert!(annual_cost(dec("-1"), BillingCycle::Monthly).is_err());
        assert!(validate_provider("   ").is_err());
        assert_eq!(validate_provider(" almentor.net ").unwrap(), "almentor.net");
    }

    #[test]
    fn cycle_wire_strings_round_trip() {
        for cycle in BillingCycle::ALL {
            assert_eq!(BillingCycle::parse(cycle.as_str()), Some(cycle));
        }
        assert_eq!(BillingCycle::parse("biweekly"), None);
    }
}
