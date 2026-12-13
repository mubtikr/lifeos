//! Typed request states for the five Doc 04 §2.2 schemas (money as Decimal).

use rust_decimal::Decimal;
use serde::Serialize;

/// Schema #1 — finance triage + asset linkage.
#[derive(Debug, Clone, Serialize)]
pub struct FinanceTriageState {
    /// Raw bank SMS / wallet event.
    pub raw_sms_or_wallet_event: String,
    /// Normalized merchant.
    pub merchant: Option<String>,
    /// Amount in EGP.
    #[serde(with = "rust_decimal::serde::str")]
    pub amount_egp: Decimal,
    /// Local hour 0–23.
    pub hour_of_day: u8,
    /// Readiness 0–100.
    pub energy_readiness: u8,
    /// Drift minutes today.
    pub daily_drift_minutes: u32,
    /// Active season label.
    pub active_season: Option<String>,
    /// Life-category labels for the category head.
    #[serde(default)]
    pub category_candidates: Vec<String>,
    /// Owned-asset labels for the `asset_id_match` head.
    #[serde(default)]
    pub asset_candidates: Vec<String>,
}

/// Schema #2 — macOS screen telemetry.
#[derive(Debug, Clone, Serialize)]
pub struct ScreenTelemetryState {
    /// App name.
    pub app_name: String,
    /// Window title.
    pub window_title: String,
    /// Sanitized browser domain.
    pub browser_domain: Option<String>,
    /// Highlight title.
    pub active_highlight_title: Option<String>,
    /// Laser Mode active.
    pub laser_mode_active: bool,
    /// Minutes in app.
    pub minutes_in_app: u32,
}

/// Schema #3 — notification / health urgency.
#[derive(Debug, Clone, Serialize)]
pub struct NotificationUrgencyState {
    /// Domain event name.
    pub event_type: String,
    /// Metric delta.
    pub metric_delta: f64,
    /// Baseline value.
    pub baseline: f64,
    /// Active user mode.
    pub active_mode: String,
    /// Minutes to next prayer.
    pub prayer_proximity_min: Option<u32>,
    /// Alerts in the last 2h.
    pub recent_alerts_count_2h: u32,
}

/// Schema #4 — Egyptian market listing sanitizer.
#[derive(Debug, Clone, Serialize)]
pub struct ListingSanitizerState {
    /// Listing title.
    pub listing_title: String,
    /// Listing description.
    pub listing_description: String,
    /// Raw advertised EGP price.
    #[serde(with = "rust_decimal::serde::str")]
    pub raw_price_egp: Decimal,
    /// Source platform.
    pub platform: String,
    /// Asset category.
    pub asset_category: String,
}

/// Schema #5 — ambient utterance gatekeeper.
#[derive(Debug, Clone, Serialize)]
pub struct UtteranceGatekeeperState {
    /// Arabic/English transcript.
    pub transcript_utterance_ar_en: String,
    /// Speaker role / profile id.
    pub speaker_role_or_id: Option<String>,
    /// Capture modality.
    pub source_modality: String,
    /// Active meeting title.
    pub active_meeting_title: Option<String>,
    /// Prayer/private zone.
    pub prayer_or_private_zone: bool,
    /// On-device scene tags.
    #[serde(default)]
    pub visual_scene_tags: Vec<String>,
}

/// Wire envelope for `POST /v1/classify`.
#[derive(Debug, Serialize)]
pub struct ClassifyPayload<'a> {
    /// Schema name.
    pub schema_name: &'a str,
    /// Typed state as JSON.
    pub state: serde_json::Value,
    /// Category candidates (schema #1).
    pub category_candidates: &'a [String],
    /// Owned-asset candidates (schema #1 `asset_id_match`).
    pub asset_candidates: &'a [String],
}
