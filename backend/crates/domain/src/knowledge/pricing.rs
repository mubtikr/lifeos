//! Exact EGP/USD price extraction from Tier-4 web-search snippets
//! (Doc 03 §5.2-13: the Acquisition ROI Card shows the exact price in EGP/USD
//! and picks the cheapest quality paid option). Never uses floats.

use std::str::FromStr;
use std::sync::OnceLock;

use regex::Regex;
use rust_decimal::Decimal;

use crate::finance::money::Currency;

fn price_patterns() -> &'static Vec<Regex> {
    static PATTERNS: OnceLock<Vec<Regex>> = OnceLock::new();
    PATTERNS.get_or_init(|| {
        [
            // "299 EGP" / "1,250.00 EGP" / "350 جنيه" / "39.99 USD"
            r"(?i)(\d[\d,]*(?:\.\d{1,2})?)\s*(EGP|USD|EUR|SAR|ج\.م|جنيه|دولار)",
            // "$39.99" / "EGP 299"
            r"(?i)(EGP|USD|EUR|SAR|\$)\s*(\d[\d,]*(?:\.\d{1,2})?)",
        ]
        .iter()
        .filter_map(|pattern| Regex::new(pattern).ok())
        .collect()
    })
}

fn currency_from_token(token: &str) -> Option<Currency> {
    match token.trim().to_uppercase().as_str() {
        "EGP" | "ج.م" | "جنيه" => Some(Currency::Egp),
        "USD" | "$" | "دولار" => Some(Currency::Usd),
        "EUR" => Some(Currency::Eur),
        "SAR" => Some(Currency::Sar),
        _ => None,
    }
}

fn parse_amount(raw: &str) -> Option<Decimal> {
    let cleaned = raw.trim().replace(',', "");
    Decimal::from_str(&cleaned)
        .ok()
        .filter(|amount| amount.is_sign_positive() || amount.is_zero())
}

/// Extracts the first exact price mentioned in `text` (amount + currency).
/// Returns `None` when no EGP/USD/EUR/SAR price is present.
#[must_use]
pub fn extract_price(text: &str) -> Option<(Decimal, Currency)> {
    for pattern in price_patterns() {
        let Some(captures) = pattern.captures(text) else {
            continue;
        };
        let (first, second) = (captures.get(1)?.as_str(), captures.get(2)?.as_str());
        if let Some(currency) = currency_from_token(second) {
            if let Some(amount) = parse_amount(first) {
                return Some((amount, currency));
            }
        }
        if let Some(currency) = currency_from_token(first) {
            if let Some(amount) = parse_amount(second) {
                return Some((amount, currency));
            }
        }
    }
    None
}

/// Canonical price label for the ROI card (e.g. `"25.0000 USD"`).
#[must_use]
pub fn format_price((amount, currency): (Decimal, Currency)) -> String {
    format!("{amount} {}", currency.as_char3())
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn extracts_egp_usd_and_arabic_prices() {
        assert_eq!(
            extract_price("Udemy pricing course — 299 EGP this week"),
            Some((Decimal::from(299), Currency::Egp))
        );
        assert_eq!(
            extract_price("Only $39.99 today"),
            Some((Decimal::from_str("39.99").unwrap(), Currency::Usd))
        );
        assert_eq!(
            extract_price("Coursera Plus USD 1,250.00 / year"),
            Some((Decimal::from(1250), Currency::Usd))
        );
        assert_eq!(
            extract_price("دورة التسعير 350 جنيه"),
            Some((Decimal::from(350), Currency::Egp))
        );
        assert_eq!(extract_price("No price named here"), None);
    }
}
