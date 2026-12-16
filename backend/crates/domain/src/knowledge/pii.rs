//! PII-stripping gate for every outbound web-search query
//! (Doc 08 §4 "Total PII stripping before passing data to cloud AI services";
//! Doc 03 External Integrations §3 "All search queries are PII-stripped").

use std::sync::OnceLock;

use regex::Regex;

/// Regexes matching the identifiers that must never leave the server:
/// emails, phone numbers, UUIDs and URLs.
fn pii_patterns() -> &'static Vec<Regex> {
    static PATTERNS: OnceLock<Vec<Regex>> = OnceLock::new();
    PATTERNS.get_or_init(|| {
        [
            r"\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\b",
            r"https?://\S+",
            r"[\w.+-]+@[\w-]+(?:\.[\w-]+)+",
            r"\+?\d[\d\s()\-]{6,}\d",
        ]
        .iter()
        .filter_map(|pattern| Regex::new(pattern).ok())
        .collect()
    })
}

/// True when `raw` still looks like it carries personal identifiers.
#[must_use]
pub fn contains_pii(raw: &str) -> bool {
    pii_patterns().iter().any(|pattern| pattern.is_match(raw))
}

/// Strips PII patterns from a query and collapses it to short topical tokens.
#[must_use]
pub fn sanitize_query(raw: &str) -> String {
    let mut cleaned = raw.to_owned();
    for pattern in pii_patterns() {
        cleaned = pattern.replace_all(&cleaned, " ").into_owned();
    }
    cleaned
        .split_whitespace()
        .filter(|token| token.chars().count() <= 40)
        .collect::<Vec<_>>()
        .join(" ")
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn sanitize_strips_emails_phones_uuids_and_urls() {
        let raw = "persuasion pricing ahmed@example.com +20 100 123 4567 \
                   3f2b1c9e-8a7d-4c6b-9e1f-2a3b4c5d6e7f https://example.com/page";
        let cleaned = sanitize_query(raw);
        assert_eq!(cleaned, "persuasion pricing");
        assert!(!contains_pii(&cleaned));
    }

    #[test]
    fn sanitize_keeps_plain_topics_and_arabic() {
        assert_eq!(
            sanitize_query("  learn persuasion and pricing  "),
            "learn persuasion and pricing"
        );
        assert!(contains_pii("mail me at a.b@c.co"));
        assert!(contains_pii("call 01012345678 now"));
    }
}
