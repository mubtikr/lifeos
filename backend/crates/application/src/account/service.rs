//! Account/settings/quick-capture/today use cases (T-API-01).

use std::collections::BTreeMap;
use std::str::FromStr;
use std::sync::Arc;

use chrono::{DateTime, Duration, NaiveDate, Utc};
use rust_decimal::Decimal;
use serde_json::Value;
use uuid::Uuid;

use super::ports::{
    AccountError, AccountStore, ExportJob, FocusSettings, LatestExport, ModulesRecord,
    NewQuickCapture, Preferences, QuickCapture, TodaySnapshot,
};
use crate::auth::{AuthError, AuthStore};

/// Current export schema version.
pub const EXPORT_SCHEMA_VERSION: i32 = 1;
/// Only JSON exports are approved.
pub const EXPORT_FORMAT: &str = "json";
/// Grace mode default length when no explicit `until` is sent.
const GRACE_DEFAULT_DAYS: i64 = 7;
/// Maximum accepted quick-capture payload size.
const QUICK_CAPTURE_PAYLOAD_MAX_BYTES: usize = 32 * 1024;
/// Maximum accepted client event / idempotency key length.
const QUICK_CAPTURE_KEY_MAX_CHARS: usize = 128;

/// Account summary view with plan and latest export metadata.
#[derive(Debug, Clone)]
pub struct SummaryView {
    /// Login email.
    pub email: String,
    /// Optional display name.
    pub display_name: Option<String>,
    /// Subscription plan (`free` until billing lands).
    pub plan: &'static str,
    /// IANA timezone.
    pub timezone: String,
    /// UI locale.
    pub locale: String,
    /// Account creation timestamp.
    pub created_at: DateTime<Utc>,
    /// Metadata of the latest ready export job, when one exists.
    pub latest_export: Option<LatestExport>,
}

/// Export summary view returned before/without downloading the payload.
#[derive(Debug, Clone)]
pub struct ExportSummaryView {
    /// `json`.
    pub format: &'static str,
    /// Export schema version.
    pub schema_version: i32,
    /// When the summary was computed.
    pub generated_at: DateTime<Utc>,
    /// Serialized full export size in bytes.
    pub size_bytes: usize,
    /// Row counts per exported table.
    pub counts: BTreeMap<String, usize>,
}

/// Quick-capture input before validation.
#[derive(Debug, Clone)]
pub struct QuickCaptureCommand {
    /// `expense`, `task`, `idea` or `book_quote`.
    pub kind: String,
    /// Module-specific payload object.
    pub payload: Value,
    /// Client-generated event id.
    pub client_event_id: String,
    /// RFC 3339 capture timestamp.
    pub captured_at: String,
    /// Optional source surface.
    pub source: Option<String>,
    /// Optional `Idempotency-Key` header value.
    pub idempotency_key: Option<String>,
    /// Optional `X-Device-Id` header value already parsed as UUID.
    pub device_id: Option<Uuid>,
}

/// Today's aggregate with resolved date.
#[derive(Debug, Clone)]
pub struct TodayView {
    /// Resolved local date.
    pub date: NaiveDate,
    /// Raw aggregate.
    pub snapshot: TodaySnapshot,
}

/// Module counters with resolved date.
#[derive(Debug, Clone)]
pub struct ModulesView {
    /// Resolved local date.
    pub date: NaiveDate,
    /// Raw counters.
    pub record: ModulesRecord,
}

/// Orchestrates account/settings/quick-capture/today over the injected ports.
pub struct AccountService {
    store: Arc<dyn AccountStore>,
    auth: Arc<dyn AuthStore>,
}

fn store_failure(error: &AuthError) -> AccountError {
    AccountError::Store(error.to_string())
}

pub(super) fn validate_theme_mode(value: &str) -> Result<String, AccountError> {
    let trimmed = value.trim();
    if matches!(trimmed, "system" | "light" | "dark") {
        Ok(trimmed.to_owned())
    } else {
        Err(AccountError::field(
            "theme_mode",
            "theme_mode must be system, light or dark",
        ))
    }
}

pub(super) fn validate_locale(value: &str) -> Result<String, AccountError> {
    let trimmed = value.trim();
    let valid = (2..=35).contains(&trimmed.chars().count())
        && trimmed
            .chars()
            .all(|ch| ch.is_ascii_alphanumeric() || ch == '-' || ch == '_');
    if valid {
        Ok(trimmed.to_owned())
    } else {
        Err(AccountError::field(
            "locale",
            "locale must be a 2 to 35 character language tag",
        ))
    }
}

fn today_utc(now: DateTime<Utc>) -> NaiveDate {
    now.date_naive()
}

fn grace_active(grace_mode: bool, until: Option<NaiveDate>, now: DateTime<Utc>) -> bool {
    grace_mode && until.is_some_and(|date| date >= today_utc(now))
}

fn focus_view(grace_mode: bool, until: Option<NaiveDate>, now: DateTime<Utc>) -> FocusSettings {
    FocusSettings {
        grace_mode,
        until,
        active: grace_active(grace_mode, until, now),
    }
}

fn parse_decimal_amount(value: &Value) -> Option<Decimal> {
    match value {
        Value::String(text) => Decimal::from_str(text.trim()).ok(),
        Value::Number(number) => Decimal::from_str(&number.to_string()).ok(),
        _ => None,
    }
}

fn non_empty_string(payload: &Value, keys: &[&str], max_len: usize) -> bool {
    keys.iter().any(|key| {
        payload
            .get(*key)
            .and_then(Value::as_str)
            .is_some_and(|text| {
                let trimmed = text.trim();
                !trimmed.is_empty() && trimmed.chars().count() <= max_len
            })
    })
}

pub(super) fn validate_payload(kind: &str, payload: &Value) -> BTreeMap<String, String> {
    let mut fields = BTreeMap::new();
    if !payload.is_object() {
        fields.insert(
            "payload".to_owned(),
            "payload must be a JSON object".to_owned(),
        );
        return fields;
    }
    let serialized_len = serde_json::to_vec(payload).map_or(0, |bytes| bytes.len());
    if serialized_len > QUICK_CAPTURE_PAYLOAD_MAX_BYTES {
        fields.insert("payload".to_owned(), "payload is too large".to_owned());
        return fields;
    }
    match kind {
        "expense" => {
            let Some(amount) = payload.get("amount") else {
                fields.insert("payload.amount".to_owned(), "amount is required".to_owned());
                return fields;
            };
            match parse_decimal_amount(amount) {
                Some(decimal) if decimal > Decimal::ZERO => {}
                _ => {
                    fields.insert(
                        "payload.amount".to_owned(),
                        "amount must be a positive decimal".to_owned(),
                    );
                }
            }
            if let Some(currency) = payload.get("currency") {
                let valid = currency.as_str().is_some_and(|code| {
                    code.len() == 3 && code.chars().all(|c| c.is_ascii_alphabetic())
                });
                if !valid {
                    fields.insert(
                        "payload.currency".to_owned(),
                        "currency must be a three-letter code".to_owned(),
                    );
                }
            }
        }
        "task" if !non_empty_string(payload, &["title"], 280) => {
            fields.insert(
                "payload.title".to_owned(),
                "title must be 1 to 280 characters".to_owned(),
            );
        }
        "idea" if !non_empty_string(payload, &["text", "title"], 4000) => {
            fields.insert(
                "payload.text".to_owned(),
                "text must be 1 to 4000 characters".to_owned(),
            );
        }
        "book_quote" if !non_empty_string(payload, &["quote", "text"], 4000) => {
            fields.insert(
                "payload.quote".to_owned(),
                "quote must be 1 to 4000 characters".to_owned(),
            );
        }
        _ => {}
    }
    fields
}

impl AccountService {
    /// Builds the service over its persistence ports.
    pub fn new(store: Arc<dyn AccountStore>, auth: Arc<dyn AuthStore>) -> Self {
        Self { store, auth }
    }

    /// Account summary (email/display/plan/export metadata).
    pub async fn summary(&self, user_id: Uuid) -> Result<SummaryView, AccountError> {
        let summary = self
            .store
            .summary(user_id)
            .await?
            .ok_or(AccountError::NotFound)?;
        let latest_export = self.store.latest_export(user_id).await?;
        Ok(SummaryView {
            email: summary.email,
            display_name: summary.display_name,
            plan: "free",
            timezone: summary.timezone,
            locale: summary.locale,
            created_at: summary.created_at,
            latest_export,
        })
    }

    async fn export_tables(&self, user_id: Uuid) -> Result<Value, AccountError> {
        self.auth
            .export_user_data(user_id)
            .await
            .map_err(|error| match error {
                AuthError::UserNotFound => AccountError::NotFound,
                other => store_failure(&other),
            })
    }

    fn export_document(tables: Value, generated_at: DateTime<Utc>) -> Value {
        let mut document = match tables {
            Value::Object(map) => map,
            other => {
                let mut map = serde_json::Map::new();
                map.insert("data".to_owned(), other);
                map
            }
        };
        document.insert("format".to_owned(), Value::String(EXPORT_FORMAT.to_owned()));
        document.insert(
            "schema_version".to_owned(),
            Value::from(EXPORT_SCHEMA_VERSION),
        );
        document.insert(
            "generated_at".to_owned(),
            Value::String(generated_at.to_rfc3339()),
        );
        Value::Object(document)
    }

    /// Full JSON export document with format/schema metadata.
    pub async fn export_document_for(
        &self,
        user_id: Uuid,
        format: Option<&str>,
    ) -> Result<Value, AccountError> {
        if let Some(raw) = format {
            if raw.trim() != EXPORT_FORMAT {
                return Err(AccountError::field("format", "format must be json"));
            }
        }
        let tables = self.export_tables(user_id).await?;
        Ok(Self::export_document(tables, Utc::now()))
    }

    /// Summary of the export payload (table counts + size) without a job row.
    pub async fn export_summary(&self, user_id: Uuid) -> Result<ExportSummaryView, AccountError> {
        let generated_at = Utc::now();
        let tables = self.export_tables(user_id).await?;
        let mut counts = BTreeMap::new();
        if let Value::Object(map) = &tables {
            for (key, value) in map {
                if let Value::Array(rows) = value {
                    counts.insert(key.clone(), rows.len());
                }
            }
        }
        let document = Self::export_document(tables, generated_at);
        let size_bytes = serde_json::to_vec(&document)
            .map_err(|_| AccountError::Store("export encode failure".to_owned()))?
            .len();
        Ok(ExportSummaryView {
            format: EXPORT_FORMAT,
            schema_version: EXPORT_SCHEMA_VERSION,
            generated_at,
            size_bytes,
            counts,
        })
    }

    /// Creates a ready export job for the account's current data.
    pub async fn create_export(
        &self,
        user_id: Uuid,
        format: Option<&str>,
    ) -> Result<ExportJob, AccountError> {
        if let Some(raw) = format {
            if raw.trim() != EXPORT_FORMAT {
                return Err(AccountError::field("format", "format must be json"));
            }
        }
        let generated_at = Utc::now();
        let tables = self.export_tables(user_id).await?;
        let document = Self::export_document(tables, generated_at);
        let bytes = serde_json::to_vec(&document)
            .map_err(|_| AccountError::Store("export encode failure".to_owned()))?;
        let size_bytes = i64::try_from(bytes.len())
            .map_err(|_| AccountError::Store("export size overflow".to_owned()))?;
        self.store
            .insert_export_job(
                user_id,
                EXPORT_FORMAT,
                EXPORT_SCHEMA_VERSION,
                &document,
                size_bytes,
                generated_at,
            )
            .await
    }

    /// Loads one export job owned by the account.
    pub async fn export_job(&self, user_id: Uuid, job_id: Uuid) -> Result<ExportJob, AccountError> {
        self.store
            .find_export_job(user_id, job_id)
            .await?
            .ok_or(AccountError::NotFound)
    }

    /// Loads synced account preferences.
    pub async fn preferences(&self, user_id: Uuid) -> Result<Preferences, AccountError> {
        self.store.preferences(user_id).await
    }

    /// Replaces synced account preferences after validation.
    pub async fn put_preferences(
        &self,
        user_id: Uuid,
        preferences: Preferences,
    ) -> Result<Preferences, AccountError> {
        let theme_mode = validate_theme_mode(&preferences.theme_mode)?;
        let locale = match preferences.locale.as_deref() {
            Some(raw) => Some(validate_locale(raw)?),
            None => None,
        };
        if !preferences.notifications.is_object() {
            return Err(AccountError::field(
                "notifications",
                "notifications must be a JSON object",
            ));
        }
        let validated = Preferences {
            theme_mode,
            locale,
            notifications: preferences.notifications,
            grace_mode: preferences.grace_mode,
        };
        self.store.save_preferences(user_id, &validated).await
    }

    /// Reads Grace/focus settings.
    pub async fn focus_settings(&self, user_id: Uuid) -> Result<FocusSettings, AccountError> {
        let (grace_mode, until) = self.store.focus_settings(user_id).await?;
        Ok(focus_view(grace_mode, until, Utc::now()))
    }

    /// Enables/disables Grace mode with an inclusive `until` date.
    pub async fn set_focus(
        &self,
        user_id: Uuid,
        grace_mode: bool,
        until: Option<NaiveDate>,
    ) -> Result<FocusSettings, AccountError> {
        let now = Utc::now();
        let today = today_utc(now);
        let effective_until = if grace_mode {
            if let Some(date) = until {
                if date < today {
                    return Err(AccountError::field("until", "until must be today or later"));
                }
            }
            Some(until.unwrap_or_else(|| {
                today
                    .checked_add_signed(Duration::try_days(GRACE_DEFAULT_DAYS).unwrap_or_default())
                    .unwrap_or(today)
            }))
        } else {
            None
        };
        let (stored_flag, stored_until) =
            self.store.set_grace_until(user_id, effective_until).await?;
        Ok(focus_view(stored_flag, stored_until, now))
    }

    /// Reads the distraction-blocker toggle.
    pub async fn distraction_blocker(&self, user_id: Uuid) -> Result<bool, AccountError> {
        self.store.distraction_blocker(user_id).await
    }

    /// Writes the distraction-blocker toggle.
    pub async fn set_distraction_blocker(
        &self,
        user_id: Uuid,
        enabled: bool,
    ) -> Result<bool, AccountError> {
        self.store.set_distraction_blocker(user_id, enabled).await
    }

    /// Validates and stores one idempotent quick capture.
    pub async fn quick_capture(
        &self,
        user_id: Uuid,
        command: QuickCaptureCommand,
    ) -> Result<(QuickCapture, bool), AccountError> {
        let mut fields = BTreeMap::new();
        let kind = command.kind.trim().to_owned();
        if !matches!(kind.as_str(), "expense" | "task" | "idea" | "book_quote") {
            fields.insert(
                "kind".to_owned(),
                "kind must be expense, task, idea or book_quote".to_owned(),
            );
        }
        let client_event_id = command.client_event_id.trim().to_owned();
        if client_event_id.is_empty()
            || client_event_id.chars().count() > QUICK_CAPTURE_KEY_MAX_CHARS
        {
            fields.insert(
                "client_event_id".to_owned(),
                format!("client_event_id must be 1 to {QUICK_CAPTURE_KEY_MAX_CHARS} characters"),
            );
        }
        let idempotency_key = match command.idempotency_key {
            Some(raw) => {
                let trimmed = raw.trim().to_owned();
                if trimmed.is_empty() || trimmed.chars().count() > QUICK_CAPTURE_KEY_MAX_CHARS {
                    fields.insert(
                        "Idempotency-Key".to_owned(),
                        format!(
                            "Idempotency-Key must be 1 to {QUICK_CAPTURE_KEY_MAX_CHARS} characters"
                        ),
                    );
                }
                if trimmed.is_empty() {
                    client_event_id.clone()
                } else {
                    trimmed
                }
            }
            None => client_event_id.clone(),
        };
        let captured_at = DateTime::parse_from_rfc3339(command.captured_at.trim())
            .map(|parsed| parsed.with_timezone(&Utc))
            .map_err(|_| {
                fields.insert(
                    "captured_at".to_owned(),
                    "captured_at must be an RFC 3339 timestamp".to_owned(),
                );
            })
            .ok();
        let source = match command.source {
            Some(raw) => {
                let trimmed = raw.trim().to_owned();
                if trimmed.is_empty() {
                    None
                } else if trimmed.chars().count() > 64 {
                    fields.insert(
                        "source".to_owned(),
                        "source must be at most 64 characters".to_owned(),
                    );
                    None
                } else {
                    Some(trimmed)
                }
            }
            None => None,
        };
        if matches!(kind.as_str(), "expense" | "task" | "idea" | "book_quote") {
            fields.extend(validate_payload(&kind, &command.payload));
        }
        if !fields.is_empty() {
            return Err(AccountError::fields(fields));
        }
        let Some(captured_at) = captured_at else {
            return Err(AccountError::field(
                "captured_at",
                "captured_at must be an RFC 3339 timestamp",
            ));
        };
        if let Some(device_id) = command.device_id {
            if !self.store.is_active_device(user_id, device_id).await? {
                return Err(AccountError::DeviceNotFound);
            }
        }
        let capture = NewQuickCapture {
            id: Uuid::new_v4(),
            kind,
            payload: command.payload,
            client_event_id,
            idempotency_key,
            captured_at,
            source,
        };
        self.store.create_quick_capture(user_id, &capture).await
    }

    /// Aggregates today's cockpit data.
    pub async fn today(
        &self,
        user_id: Uuid,
        date: Option<NaiveDate>,
        now: DateTime<Utc>,
    ) -> Result<TodayView, AccountError> {
        let date = match date {
            Some(date) => date,
            None => self.store.resolve_local_date(user_id, now).await?,
        };
        let snapshot = self.store.today(user_id, date, now).await?;
        Ok(TodayView { date, snapshot })
    }

    /// Aggregates per-module counters for Pulse.
    pub async fn modules_summary(
        &self,
        user_id: Uuid,
        date: Option<NaiveDate>,
        now: DateTime<Utc>,
    ) -> Result<ModulesView, AccountError> {
        let date = match date {
            Some(date) => date,
            None => self.store.resolve_local_date(user_id, now).await?,
        };
        let record = self.store.modules_summary(user_id, date, now).await?;
        Ok(ModulesView { date, record })
    }
}
