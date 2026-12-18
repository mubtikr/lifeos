//! Unit proofs for account validation helpers.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use super::service::{validate_locale, validate_payload, validate_theme_mode};

#[test]
fn theme_mode_and_locale_validation() {
    assert_eq!(validate_theme_mode(" dark ").unwrap(), "dark");
    assert!(validate_theme_mode("neon").is_err());
    assert_eq!(validate_locale("ar-EG").unwrap(), "ar-EG");
    assert!(validate_locale("x").is_err());
    assert!(validate_locale("en us").is_err());
}

#[test]
fn quick_capture_payload_validation() {
    assert!(validate_payload("expense", &serde_json::json!({"amount": "12.50"})).is_empty());
    assert!(validate_payload(
        "expense",
        &serde_json::json!({"amount": 12.5, "currency": "EGP"})
    )
    .is_empty());
    assert!(!validate_payload("expense", &serde_json::json!({"amount": "-2"})).is_empty());
    assert!(!validate_payload("expense", &serde_json::json!({"amount": "0"})).is_empty());
    assert!(!validate_payload(
        "expense",
        &serde_json::json!({"amount": 12.5, "currency": "EG"})
    )
    .is_empty());
    assert!(validate_payload("task", &serde_json::json!({"title": "Call mom"})).is_empty());
    assert!(!validate_payload("task", &serde_json::json!({"title": "  "})).is_empty());
    assert!(validate_payload("idea", &serde_json::json!({"text": "ship it"})).is_empty());
    assert!(!validate_payload("idea", &serde_json::json!({})).is_empty());
    assert!(validate_payload("book_quote", &serde_json::json!({"quote": "q"})).is_empty());
    assert!(!validate_payload("book_quote", &serde_json::json!({"quote": ""})).is_empty());
}
