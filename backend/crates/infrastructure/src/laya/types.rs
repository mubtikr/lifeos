//! Typed request states for the five Doc 04 §2.2 schemas (money as Decimal).

use rust_decimal::Decimal;
use serde::Serialize;

/// Schema #1 — finance triage + asset linkage.
#[derive(Debug, Clone, Serialize)]
pub struct FinanceTriageState {
    pub raw_sms_or_wallet_event: String,
    pub merchant: Option<String>,
    #[serde(with = "rust_decimal::serde::str")]
    pub amount_egp: Decimal,
    pub hour_of_day: u8,
    pub energy_readiness: u8,
    pub daily_drift_minutes: u32,
    pub active_season: Option<String>,
    #[serde(default, skip_serializing)]
    pub category_candidates: Vec<String>,
    #[serde(default, skip_serializing)]
    pub asset_candidates: Vec<String>,
}

/// Schema #2 — macOS screen telemetry.
#[derive(Debug, Clone, Serialize)]
pub struct ScreenTelemetryState {
    pub app_name: String,
    pub window_title: String,
    pub browser_domain: Option<String>,
    pub active_highlight_title: Option<String>,
    pub laser_mode_active: bool,
    pub minutes_in_app: u32,
}

/// Schema #3 — notification / health urgency.
#[derive(Debug, Clone, Serialize)]
pub struct NotificationUrgencyState {
    pub event_type: String,
    pub metric_delta: f64,
    pub baseline: f64,
    pub active_mode: String,
    pub prayer_proximity_min: Option<u32>,
    pub recent_alerts_count_2h: u32,
}

/// Schema #4 — Egyptian market listing sanitizer.
#[derive(Debug, Clone, Serialize)]
pub struct ListingSanitizerState {
    pub listing_title: String,
    pub listing_description: String,
    #[serde(with = "rust_decimal::serde::str")]
    pub raw_price_egp: Decimal,
    pub platform: String,
    pub asset_category: String,
}

/// Schema #5 — ambient utterance gatekeeper.
#[derive(Debug, Clone, Serialize)]
pub struct UtteranceGatekeeperState {
    pub transcript_utterance_ar_en: String,
    pub speaker_role_or_id: Option<String>,
    pub source_modality: String,
    pub active_meeting_title: Option<String>,
    pub prayer_or_private_zone: bool,
    #[serde(default)]
    pub visual_scene_tags: Vec<String>,
}

/// Wire envelope for `POST /v1/classify`.
#[derive(Debug, Serialize)]
pub struct ClassifyPayload<'a> {
    pub schema_name: &'a str,
    pub state: serde_json::Value,
    pub category_candidates: &'a [String],
    pub asset_candidates: &'a [String],
}

/// One confirmed training row sent to `POST /v1/train` (TASK-405).
#[derive(Debug, Serialize)]
pub struct TrainRow<'a> {
    pub schema_name: &'a str,
    pub state_json: &'a serde_json::Value,
    pub predicted_label: Option<&'a str>,
    pub confirmed_label: Option<&'a str>,
}

/// Wire envelope for `POST /v1/train`.
#[derive(Debug, Serialize)]
pub struct TrainPayload<'a> {
    pub rows: Vec<TrainRow<'a>>,
}
