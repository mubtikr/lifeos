//! Natural-language quick-add grammar (Doc 03 §4.2 Channel 3-8).
//!
//! `"50 taxi cash"` → amount 50 EGP, merchant "taxi", cash wallet, essential
//! transit (Doc 03 §4.3 "essential transit" is an Essential Need).

use rust_decimal::Decimal;

use super::intent::IntentBucket;
use super::money::{Currency, Money, MoneyError};
use super::text::{normalise_digits, normalize_for_search};

/// Wallet hint inferred from the trailing keyword.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum WalletHint {
    /// `cash` / `كاش` → physical cash wallet.
    Cash,
    /// `card` / `بطاقة` → card account.
    Card,
    /// `bank` / `بنك` → bank account.
    Bank,
    /// No wallet keyword; the caller's default account applies.
    Default,
}

impl WalletHint {
    /// Stable wire string.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Cash => "cash",
            Self::Card => "card",
            Self::Bank => "bank",
            Self::Default => "default",
        }
    }
}

/// One parsed quick-add sentence.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ParsedQuickAdd {
    /// Exact amount.
    pub amount: Decimal,
    /// Denomination (user default, EGP unless overridden).
    pub currency: Currency,
    /// Merchant / description words.
    pub merchant: String,
    /// Wallet hint for account resolution.
    pub wallet: WalletHint,
    /// Intent hint when a known keyword matched.
    pub intent_hint: Option<IntentBucket>,
}

/// Quick-add failures.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum QuickAddError {
    /// The first token is not an amount.
    #[error("quick-add must start with an amount, e.g. \"50 taxi cash\"")]
    MissingAmount,
    /// The amount literal is invalid.
    #[error(transparent)]
    Money(#[from] MoneyError),
    /// No description words after the amount.
    #[error("quick-add needs a merchant or description")]
    MissingMerchant,
    /// Zero is not a valid capture amount.
    #[error("quick-add amount must be greater than zero")]
    ZeroAmount,
}

/// Parses a natural-language quick-add sentence.
pub fn parse_quick_add(
    input: &str,
    default_currency: Currency,
) -> Result<ParsedQuickAdd, QuickAddError> {
    // Arabic-Indic digits (`٥٠ تاكسي كاش`) are normalised before tokenising.
    let normalised = normalise_digits(input);
    let mut words = normalised.split_whitespace();
    let amount_word = words.next().ok_or(QuickAddError::MissingAmount)?;
    if !amount_word
        .chars()
        .next()
        .is_some_and(|character| character.is_ascii_digit())
    {
        return Err(QuickAddError::MissingAmount);
    }
    let money = Money::parse(amount_word, default_currency)?;
    if money.amount < Decimal::ZERO {
        return Err(QuickAddError::Money(MoneyError::NegativeAmount));
    }
    if money.amount.is_zero() {
        return Err(QuickAddError::ZeroAmount);
    }

    let mut merchant_words: Vec<&str> = Vec::new();
    let mut wallet = WalletHint::Default;
    for word in words {
        match normalize_for_search(word).as_str() {
            "cash" | "كاش" => wallet = WalletHint::Cash,
            "card" | "بطاقه" => wallet = WalletHint::Card,
            "bank" | "بنك" => wallet = WalletHint::Bank,
            _ => merchant_words.push(word),
        }
    }
    if merchant_words.is_empty() {
        return Err(QuickAddError::MissingMerchant);
    }
    let merchant = merchant_words.join(" ");

    Ok(ParsedQuickAdd {
        amount: money.amount,
        currency: money.currency,
        intent_hint: quick_add_intent(&merchant),
        merchant,
        wallet,
    })
}

/// Keyword → intent mapping for quick-add descriptions.
#[must_use]
pub fn quick_add_intent(merchant: &str) -> Option<IntentBucket> {
    let lower = normalize_for_search(merchant);
    let has_word = |word: &str| lower.split_whitespace().any(|token| token == word);
    if lower.contains("taxi")
        || lower.contains("uber")
        || lower.contains("careem")
        || lower.contains("petrol")
        || lower.contains("fuel")
        || lower.contains("pharmacy")
        || [
            "تاكسي",
            "اوبر",
            "كريم",
            "بنزين",
            "وقود",
            "صيدليه",
            "مترو",
            "كهرباء",
            "مياه",
        ]
        .iter()
        .any(|needle| lower.contains(needle))
    {
        return Some(IntentBucket::EssentialNeed);
    }
    if lower.contains("book")
        || lower.contains("course")
        || lower.contains("gym")
        || has_word("كتب")
        || ["كتاب", "كورس", "دوره", "جيم", "رياضه"]
            .iter()
            .any(|needle| lower.contains(needle))
    {
        return Some(IntentBucket::SelfGrowth);
    }
    if lower.contains("zakat")
        || lower.contains("sadaqah")
        || lower.contains("charity")
        || ["صدقه", "زكاه", "تبرع", "زكاة"]
            .iter()
            .any(|needle| lower.contains(needle))
    {
        return Some(IntentBucket::CharityFamily);
    }
    if lower.contains("lunch")
        || lower.contains("dinner")
        || lower.contains("coffee")
        || ["قهوه", "غداء", "عشاء", "مطعم", "سينما", "كافيه"]
            .iter()
            .any(|needle| lower.contains(needle))
    {
        return Some(IntentBucket::LifestyleWant);
    }
    None
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::str::FromStr;

    use super::*;

    #[test]
    fn parses_the_documented_fifty_taxi_cash_example() {
        let parsed = parse_quick_add("50 taxi cash", Currency::default_egp()).unwrap();
        assert_eq!(parsed.amount, Decimal::from_str("50").unwrap());
        assert_eq!(parsed.merchant, "taxi");
        assert_eq!(parsed.wallet, WalletHint::Cash);
        assert_eq!(parsed.intent_hint, Some(IntentBucket::EssentialNeed));
    }

    #[test]
    fn keeps_multi_word_merchants() {
        let parsed = parse_quick_add("120 lunch downtown", Currency::default_egp()).unwrap();
        assert_eq!(parsed.merchant, "lunch downtown");
        assert_eq!(parsed.wallet, WalletHint::Default);
        assert_eq!(parsed.intent_hint, Some(IntentBucket::LifestyleWant));
    }

    #[test]
    fn rejects_missing_amounts_and_merchants() {
        assert_eq!(
            parse_quick_add("taxi cash", Currency::default_egp()),
            Err(QuickAddError::MissingAmount)
        );
        assert_eq!(
            parse_quick_add("50 cash", Currency::default_egp()),
            Err(QuickAddError::MissingMerchant)
        );
    }

    #[test]
    fn parses_arabic_indic_digits_and_keywords() {
        let parsed = parse_quick_add("٥٠ تاكسي كاش", Currency::default_egp()).unwrap();
        assert_eq!(parsed.amount, Decimal::from_str("50").unwrap());
        assert_eq!(parsed.currency, Currency::Egp);
        assert_eq!(parsed.merchant, "تاكسي");
        assert_eq!(parsed.wallet, WalletHint::Cash);
        assert_eq!(parsed.intent_hint, Some(IntentBucket::EssentialNeed));

        let coffee = parse_quick_add("١٢٠ قهوة", Currency::default_egp()).unwrap();
        assert_eq!(coffee.intent_hint, Some(IntentBucket::LifestyleWant));
        let zakat = parse_quick_add("200 صدقة", Currency::default_egp()).unwrap();
        assert_eq!(zakat.intent_hint, Some(IntentBucket::CharityFamily));
        let course = parse_quick_add("399 كورس", Currency::default_egp()).unwrap();
        assert_eq!(course.intent_hint, Some(IntentBucket::SelfGrowth));
    }

    #[test]
    fn rejects_zero_amounts() {
        assert_eq!(
            parse_quick_add("0 taxi cash", Currency::default_egp()),
            Err(QuickAddError::ZeroAmount)
        );
        assert_eq!(
            parse_quick_add("٠ تاكسي", Currency::default_egp()),
            Err(QuickAddError::ZeroAmount)
        );
    }
}
