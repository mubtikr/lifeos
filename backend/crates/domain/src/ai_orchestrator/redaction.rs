//! PII Redaction Middleware core (TASK-404 AC1; Doc 04 §3.1-23; Doc 08 §4
//! "Total PII stripping before passing data to cloud AI services").
//!
//! Runs on every outbound System 2 prompt before the LiteLLM gateway: Egyptian
//! phone numbers (international and local forms), 13–19 digit bank account or
//! card runs, and English/Arabic street addresses are replaced with typed
//! placeholders while the prompt structure survives.
//!
//! Fork note: `knowledge::pii` is a detect-only gate for web-search queries
//! (UUIDs/URLs/emails/phones, no card or address categories). System 2 needs
//! replacement semantics plus the two extra categories, so this module is a
//! deliberate fork instead of widening the search behaviour.

use std::sync::OnceLock;

use regex::Regex;

/// What kinds of identifiers were stripped from one prompt.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct RedactionReport {
    /// Egyptian phone numbers replaced.
    pub phone_hits: u32,
    /// Bank account / card digit runs replaced.
    pub card_hits: u32,
    /// Street addresses replaced.
    pub address_hits: u32,
}

impl RedactionReport {
    /// Total replacements performed.
    #[must_use]
    pub const fn total(self) -> u32 {
        self.phone_hits + self.card_hits + self.address_hits
    }

    /// True when the prompt carried no PII at all.
    #[must_use]
    pub const fn is_clean(self) -> bool {
        self.total() == 0
    }
}

/// Placeholder written in place of an Egyptian phone number.
pub const PHONE_PLACEHOLDER: &str = "[REDACTED:phone]";
/// Placeholder written in place of bank account / card digits.
pub const CARD_PLACEHOLDER: &str = "[REDACTED:card]";
/// Placeholder written in place of a street address.
pub const ADDRESS_PLACEHOLDER: &str = "[REDACTED:address]";

fn phone_patterns() -> &'static [Regex] {
    static PATTERNS: OnceLock<Vec<Regex>> = OnceLock::new();
    PATTERNS.get_or_init(|| {
        [
            // International Egyptian form: +20 100 123 4567 / 0020 2 1234 5678.
            r"(?:\+20|0020)[\s\-]?(?:\(?\d{1,4}\)?[\s\-]?)?\d[\d\s\-]{6,12}\d",
            // Local mobile form: 010/011/012/015 followed by 8 digits.
            r"\b01[0125][\s\-]?\d[\d\s\-]{5,11}\d\b",
        ]
        .iter()
        .filter_map(|pattern| Regex::new(pattern).ok())
        .collect()
    })
}

fn card_pattern() -> Option<&'static Regex> {
    static PATTERN: OnceLock<Option<Regex>> = OnceLock::new();
    PATTERN
        .get_or_init(|| Regex::new(r"\b(?:\d[ \-]?){12,18}\d\b").ok())
        .as_ref()
}

fn address_patterns() -> &'static [Regex] {
    static PATTERNS: OnceLock<Vec<Regex>> = OnceLock::new();
    PATTERNS.get_or_init(|| {
        [
            // Arabic: "12 شارع التحرير القاهرة" / "شارع ..." with optional building number.
            r"\d{1,4}\s*(?:شارع|ميدان|طريق|عمارة)\s+[\p{Arabic}]+(?:\s+[\p{Arabic}]+){0,5}",
            r"(?:شارع|ميدان|طريق)\s+[\p{Arabic}]+(?:\s+[\p{Arabic}]+){0,4}",
            // English: "12 El Tahrir Street", "5 Road 9", "20 Garden Avenue".
            r"(?i)\b\d{1,4}\s+(?:[A-Za-z][A-Za-z'.\-]*\s+){0,5}(?:street|st\.?|road|rd\.?|avenue|ave\.?|boulevard|blvd\.?|lane|ln\.?|drive|dr\.?|square|sq\.?)\b",
        ]
        .iter()
        .filter_map(|pattern| Regex::new(pattern).ok())
        .collect()
    })
}

fn replace_all(pattern: &Regex, text: &str, placeholder: &str) -> (String, u32) {
    let hits = u32::try_from(pattern.find_iter(text).count()).unwrap_or(u32::MAX);
    if hits == 0 {
        return (text.to_owned(), 0);
    }
    (pattern.replace_all(text, placeholder).into_owned(), hits)
}

fn redact_cards(text: &str) -> (String, u32) {
    let Some(pattern) = card_pattern() else {
        return (text.to_owned(), 0);
    };
    let mut hits = 0_u32;
    let redacted = pattern
        .replace_all(text, |captures: &regex::Captures<'_>| {
            let matched = captures.get(0).map_or("", |found| found.as_str());
            let digit_count = matched.chars().filter(char::is_ascii_digit).count();
            if (13..=19).contains(&digit_count) {
                hits = hits.saturating_add(1);
                CARD_PLACEHOLDER.to_owned()
            } else {
                matched.to_owned()
            }
        })
        .into_owned();
    (redacted, hits)
}

/// Runs the full PII Redaction Middleware over one outbound prompt.
///
/// Returns the redacted prompt plus a count report per category.
#[must_use]
pub fn redact_prompt(raw: &str) -> (String, RedactionReport) {
    let mut report = RedactionReport::default();
    let mut text = raw.to_owned();
    for pattern in phone_patterns() {
        let (next, hits) = replace_all(pattern, &text, PHONE_PLACEHOLDER);
        report.phone_hits = report.phone_hits.saturating_add(hits);
        text = next;
    }
    let (next, card_hits) = redact_cards(&text);
    report.card_hits = card_hits;
    text = next;
    for pattern in address_patterns() {
        let (next, hits) = replace_all(pattern, &text, ADDRESS_PLACEHOLDER);
        report.address_hits = report.address_hits.saturating_add(hits);
        text = next;
    }
    (text, report)
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn redact_prompt_strips_egyptian_phone_bank_card_and_street_address() {
        let raw = "Call me on +20 100 123 4567, card 4111 1111 1111 1111, \
                   and visit 12 شارع التحرير القاهرة tomorrow.";
        let (redacted, report) = redact_prompt(raw);
        assert!(!redacted.contains("+20"));
        assert!(!redacted.contains("100 123 4567"));
        assert!(!redacted.contains("4111"));
        assert!(!redacted.contains("شارع التحرير"));
        assert!(redacted.contains(PHONE_PLACEHOLDER));
        assert!(redacted.contains(CARD_PLACEHOLDER));
        assert!(redacted.contains(ADDRESS_PLACEHOLDER));
        assert_eq!(report.phone_hits, 1);
        assert_eq!(report.card_hits, 1);
        assert!(report.address_hits >= 1);
        assert!(report.total() >= 3);
        assert!(!report.is_clean());
    }

    #[test]
    fn redact_prompt_strips_local_phone_english_address_and_passes_clean_text() {
        let local = "My mobile is 01012345678 and my flat is 14 El Tahrir Street in Cairo.";
        let (redacted, report) = redact_prompt(local);
        assert!(!redacted.contains("01012345678"));
        assert!(!redacted.contains("El Tahrir Street"));
        assert!(report.phone_hits >= 1);
        assert!(report.address_hits >= 1);
        assert!(redacted.contains(PHONE_PLACEHOLDER));
        assert!(redacted.contains(ADDRESS_PLACEHOLDER));

        let clean = "Plan my week around deep work and prayer.";
        let (untouched, clean_report) = redact_prompt(clean);
        assert_eq!(untouched, clean);
        assert!(clean_report.is_clean());
    }

    #[test]
    fn redact_prompt_keeps_short_numbers_and_iso_dates_intact() {
        let raw = "Review on 2026-12-17 at 03:00 and read pages 12 to 30.";
        let (redacted, report) = redact_prompt(raw);
        assert_eq!(redacted, raw);
        assert!(report.is_clean());
    }
}
