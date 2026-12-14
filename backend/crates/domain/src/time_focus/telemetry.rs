//! Passive telemetry rules (TASK-106; Doc 02 §2.2 macOS Daemon, Doc 07 §2):
//! 1-minute aggregated activity blocks classified into the three focus
//! buckets of Doc 01 §6A.23 (Deep Work, Work Maintenance, Drift) plus `other`.
//! Query strings are stripped here so no URL secret can ever be persisted.

use chrono::{DateTime, Utc};

/// Maximum activity blocks accepted in one flush batch.
pub const MAX_BATCH_ITEMS: usize = 500;
/// Bounds on one aggregated block's duration.
pub const MIN_DURATION_SECS: i32 = 1;
/// Upper bound for a single block (defensive; blocks are ≈60s).
pub const MAX_DURATION_SECS: i32 = 3600;
/// Maximum characters in `activity_sessions.client_event_id`.
pub const MAX_CLIENT_EVENT_ID_CHARS: usize = 128;
/// Maximum characters in `activity_sessions.app_bundle_id`.
pub const MAX_APP_BUNDLE_ID_CHARS: usize = 200;
/// Maximum characters in `activity_sessions.sanitized_domain`.
pub const MAX_DOMAIN_CHARS: usize = 500;
/// Clock skew tolerated for `started_at`.
pub const MAX_FUTURE_SKEW_SECS: i64 = 300;

/// The popover's live focus breakdown buckets (Doc 01 §6A.23).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FocusClass {
    /// Deep Work.
    DeepWork,
    /// Work Maintenance.
    WorkMaintenance,
    /// Drift.
    Drift,
    /// Unclassified context.
    Other,
}

impl FocusClass {
    /// Stable database/wire value.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::DeepWork => "deep_work",
            Self::WorkMaintenance => "work_maintenance",
            Self::Drift => "drift",
            Self::Other => "other",
        }
    }

    /// Parses a wire value.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        match raw.trim() {
            "deep_work" => Some(Self::DeepWork),
            "work_maintenance" => Some(Self::WorkMaintenance),
            "drift" => Some(Self::Drift),
            "other" => Some(Self::Other),
            _ => None,
        }
    }
}

/// Removes the query string and fragment: everything from the first `?` or
/// `#` onward. This is the server-side defense-in-depth twin of the Swift
/// daemon's `Sanitizer` (task AC1: "zero query-string secrets stored").
#[must_use]
pub fn strip_query_params(raw: &str) -> &str {
    let end = raw.find(['?', '#']).unwrap_or(raw.len());
    &raw[..end]
}

/// Normalises a domain/URL sample into the stored `sanitized_domain`:
/// trimmed, lowercase, scheme dropped, query string/fragment stripped,
/// trailing slash removed. Returns `None` for an empty result.
#[must_use]
pub fn normalize_domain(raw: &str) -> Option<String> {
    let stripped = strip_query_params(raw.trim());
    let lowered = stripped.to_lowercase();
    let without_scheme = lowered
        .strip_prefix("https://")
        .or_else(|| lowered.strip_prefix("http://"))
        .unwrap_or(&lowered);
    let normalised = without_scheme.trim_end_matches('/').trim();
    if normalised.is_empty() {
        return None;
    }
    Some(normalised.to_owned())
}

/// An invalid telemetry block.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("{0}")]
pub struct TelemetryError(pub String);

/// A validated telemetry block ready for persistence.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TelemetryBlockDraft {
    /// Client-generated deduplication key (unique per user + started_at).
    pub client_event_id: String,
    /// Block start with an offset-aware timestamp.
    pub started_at: DateTime<Utc>,
    /// Block length in seconds.
    pub duration_sec: i32,
    /// Originating macOS device, when known.
    pub device_id: Option<uuid::Uuid>,
    /// Frontmost application bundle id.
    pub app_bundle_id: Option<String>,
    /// Browser domain with query params stripped (never a full URL secret).
    pub sanitized_domain: Option<String>,
    /// Focus bucket.
    pub focus_class: FocusClass,
}

/// One raw block as uploaded by the daemon.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TelemetryBlockInput {
    /// Client-generated deduplication key.
    pub client_event_id: String,
    /// Block start.
    pub started_at: DateTime<Utc>,
    /// Block length in seconds.
    pub duration_sec: i32,
    /// Originating device id, when known.
    pub device_id: Option<uuid::Uuid>,
    /// Frontmost application bundle id.
    pub app_bundle_id: Option<String>,
    /// Browser domain/URL sample.
    pub sanitized_domain: Option<String>,
    /// Parsed focus bucket.
    pub focus_class: FocusClass,
}

/// Validates and normalises one telemetry block (Doc 06 §2.1-4).
pub fn validate_block(
    input: &TelemetryBlockInput,
    now: DateTime<Utc>,
) -> Result<TelemetryBlockDraft, TelemetryError> {
    let client_event_id = input.client_event_id.trim().to_owned();
    if client_event_id.is_empty() {
        return Err(TelemetryError("client_event_id is required".to_owned()));
    }
    if client_event_id.chars().count() > MAX_CLIENT_EVENT_ID_CHARS {
        return Err(TelemetryError(format!(
            "client_event_id must be at most {MAX_CLIENT_EVENT_ID_CHARS} characters"
        )));
    }
    if input.duration_sec < MIN_DURATION_SECS || input.duration_sec > MAX_DURATION_SECS {
        return Err(TelemetryError(format!(
            "duration_sec must be between {MIN_DURATION_SECS} and {MAX_DURATION_SECS}"
        )));
    }
    if (input.started_at - now).num_seconds() > MAX_FUTURE_SKEW_SECS {
        return Err(TelemetryError(
            "started_at cannot be in the future".to_owned(),
        ));
    }
    let app_bundle_id = input
        .app_bundle_id
        .as_deref()
        .map(str::trim)
        .filter(|value| !value.is_empty())
        .map(str::to_owned);
    if let Some(bundle) = &app_bundle_id {
        // Defense in depth: a bundle id is a reverse-DNS identifier, so any
        // URL syntax (query/fragment/path) is rejected rather than stored.
        if bundle.contains(['?', '#', '/', ':']) {
            return Err(TelemetryError(
                "app_bundle_id must be a reverse-DNS bundle identifier".to_owned(),
            ));
        }
        if bundle.chars().count() > MAX_APP_BUNDLE_ID_CHARS {
            return Err(TelemetryError(format!(
                "app_bundle_id must be at most {MAX_APP_BUNDLE_ID_CHARS} characters"
            )));
        }
    }
    let sanitized_domain = match input.sanitized_domain.as_deref() {
        Some(raw) => {
            let normalised = normalize_domain(raw)
                .ok_or_else(|| TelemetryError("sanitized_domain must not be blank".to_owned()))?;
            if normalised.chars().count() > MAX_DOMAIN_CHARS {
                return Err(TelemetryError(format!(
                    "sanitized_domain must be at most {MAX_DOMAIN_CHARS} characters"
                )));
            }
            Some(normalised)
        }
        None => None,
    };
    Ok(TelemetryBlockDraft {
        client_event_id,
        started_at: input.started_at,
        duration_sec: input.duration_sec,
        device_id: input.device_id,
        app_bundle_id,
        sanitized_domain,
        focus_class: input.focus_class,
    })
}

/// Validates a whole batch: non-empty and within [`MAX_BATCH_ITEMS`].
pub fn validate_batch_len(len: usize) -> Result<(), TelemetryError> {
    if len == 0 {
        return Err(TelemetryError(
            "a telemetry batch needs at least one session block".to_owned(),
        ));
    }
    if len > MAX_BATCH_ITEMS {
        return Err(TelemetryError(format!(
            "a telemetry batch accepts at most {MAX_BATCH_ITEMS} session blocks"
        )));
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::Duration;

    use super::*;

    fn now() -> DateTime<Utc> {
        DateTime::parse_from_rfc3339("2026-12-14T12:00:00Z")
            .unwrap()
            .with_timezone(&Utc)
    }

    fn input() -> TelemetryBlockInput {
        TelemetryBlockInput {
            client_event_id: "block-1".to_owned(),
            started_at: now() - Duration::minutes(1),
            duration_sec: 60,
            device_id: None,
            app_bundle_id: Some("com.apple.Safari".to_owned()),
            sanitized_domain: Some("https://www.YouTube.com/watch?v=SECRET&token=x".to_owned()),
            focus_class: FocusClass::Drift,
        }
    }

    #[test]
    fn focus_classes_round_trip_and_reject_unknown_values() {
        for class in [
            FocusClass::DeepWork,
            FocusClass::WorkMaintenance,
            FocusClass::Drift,
            FocusClass::Other,
        ] {
            assert_eq!(FocusClass::parse(class.as_str()), Some(class));
        }
        assert_eq!(FocusClass::parse("idle"), None);
        assert_eq!(FocusClass::parse(""), None);
    }

    #[test]
    fn strip_query_params_removes_query_and_fragment() {
        assert_eq!(
            strip_query_params("youtube.com/watch?v=SECRET&token=x"),
            "youtube.com/watch"
        );
        assert_eq!(
            strip_query_params("example.com/page#section"),
            "example.com/page"
        );
        assert_eq!(strip_query_params("example.com"), "example.com");
    }

    #[test]
    fn normalize_domain_strips_scheme_query_and_slashes() {
        assert_eq!(
            normalize_domain("  https://www.YouTube.com/watch?v=SECRET&token=x  ").unwrap(),
            "www.youtube.com/watch"
        );
        assert_eq!(
            normalize_domain("http://Example.com/").unwrap(),
            "example.com"
        );
        assert_eq!(normalize_domain("   "), None);
        assert_eq!(normalize_domain("?token=secret"), None);
    }

    #[test]
    fn uppercase_scheme_is_stripped_before_storage() {
        assert_eq!(
            normalize_domain("HTTPS://Example.com/Path?token=secret").unwrap(),
            "example.com/path"
        );
    }

    #[test]
    fn url_like_bundle_ids_are_rejected() {
        let mut sneaky = input();
        sneaky.app_bundle_id = Some("com.apple.Safari?token=secret".to_owned());
        assert!(validate_block(&sneaky, now()).is_err());
        let mut path = input();
        path.app_bundle_id = Some("https://evil.example/x".to_owned());
        assert!(validate_block(&path, now()).is_err());
    }

    #[test]
    fn query_string_secrets_never_survive_validation() {
        let draft = validate_block(&input(), now()).expect("valid block");
        let domain = draft.sanitized_domain.unwrap();
        assert_eq!(domain, "www.youtube.com/watch");
        assert!(!domain.contains('?'), "no query string may be stored");
        assert!(!domain.contains("SECRET"));
    }

    #[test]
    fn invalid_blocks_are_rejected() {
        let mut zero = input();
        zero.duration_sec = 0;
        assert!(
            validate_block(&zero, now()).is_err(),
            "duration must be >= 1"
        );

        let mut overlong = input();
        overlong.duration_sec = MAX_DURATION_SECS + 1;
        assert!(validate_block(&overlong, now()).is_err());

        let mut future = input();
        future.started_at = now() + Duration::days(1);
        assert!(
            validate_block(&future, now()).is_err(),
            "future is rejected"
        );

        let mut blank = input();
        blank.client_event_id = "   ".to_owned();
        assert!(validate_block(&blank, now()).is_err());

        let mut long_id = input();
        long_id.client_event_id = "x".repeat(MAX_CLIENT_EVENT_ID_CHARS + 1);
        assert!(validate_block(&long_id, now()).is_err());

        let mut blank_domain = input();
        blank_domain.sanitized_domain = Some("   ".to_owned());
        assert!(validate_block(&blank_domain, now()).is_err());
    }

    #[test]
    fn batch_length_bounds() {
        assert!(validate_batch_len(0).is_err());
        assert!(validate_batch_len(1).is_ok());
        assert!(validate_batch_len(MAX_BATCH_ITEMS).is_ok());
        assert!(validate_batch_len(MAX_BATCH_ITEMS + 1).is_err());
    }
}
