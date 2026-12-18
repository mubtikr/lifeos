//! Request/response bodies for `/api/v1/spiritual/*` (TASK-401).
//!
//! Monetary fields travel as exact decimal strings (`NUMERIC(18,4)` ↔
//! `rust_decimal::Decimal`), never JSON floats (Doc 06 §2.3-4).

// `Option<Option<T>>` distinguishes omitted (untouched) from explicit `null`
// (clear) on PATCH bodies — serde's standard Option collapses both.
#![allow(clippy::option_option)]

use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::spiritual_relations::ports::PrayerSettings;
use lifeos_application::spiritual_relations::{
    CadenceEntry, FloorBreach, FloorCheckOutcome, FloorStatusReport, PrayerAnalytics,
    PrayerDayState, PrayerSummary, ZakatHawlReport, ZakatProfile,
};
use lifeos_domain::spiritual_relations::{
    BedtimeFajrCorrelation, DayPrayerCounts, PrayerLog, Relationship, RelationshipInteraction,
    TinyHabitPreset, ZakatableAssets,
};
use rust_decimal::Decimal;
use serde::{Deserialize, Deserializer, Serialize};
use utoipa::{IntoParams, ToSchema};
use uuid::Uuid;

// ------------------------------------------------------------------- prayers

/// `POST /api/v1/spiritual/prayer-logs` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct LogPrayerRequest {
    /// Calendar day `YYYY-MM-DD`.
    pub date: String,
    /// fajr | dhuhr | asr | maghrib | isha.
    pub prayer_name: String,
    /// congregation | ontime | late | missed.
    pub status: String,
    /// Producer-generated idempotency key (unique per user).
    pub client_event_id: String,
}

/// One stored prayer log.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct PrayerLogDto {
    /// Primary key.
    pub id: Uuid,
    /// Calendar day.
    pub date: NaiveDate,
    /// fajr | dhuhr | asr | maghrib | isha.
    pub prayer_name: String,
    /// congregation | ontime | late | missed.
    pub status: String,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

impl From<&PrayerLog> for PrayerLogDto {
    fn from(log: &PrayerLog) -> Self {
        Self {
            id: log.id,
            date: log.date,
            prayer_name: log.prayer_name.as_str().to_owned(),
            status: log.status.as_str().to_owned(),
            created_at: log.created_at,
        }
    }
}

/// Idempotent log response: the stored row plus whether this call persisted.
#[derive(Debug, Serialize, ToSchema)]
pub struct LogPrayerResponse {
    /// The stored (or replayed) prayer log.
    pub log: PrayerLogDto,
    /// True only for the call that inserted the row.
    pub persisted: bool,
}

/// Query for `GET /api/v1/spiritual/prayer-logs`.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct PrayerRangeQuery {
    /// Inclusive start date `YYYY-MM-DD`; defaults to 30 days before `to`.
    pub from: Option<String>,
    /// Inclusive end date `YYYY-MM-DD`; defaults to today in the local tz.
    pub to: Option<String>,
    /// Reference instant/date for the default `to` (`YYYY-MM-DD` or RFC 3339).
    pub as_of: Option<String>,
    /// IANA timezone used to resolve local `today` (e.g. `Africa/Cairo`).
    pub tz: Option<String>,
    /// Fixed UTC offset in minutes used to resolve local `today` when `tz` is absent.
    pub tz_offset_minutes: Option<i32>,
}

/// One prayer's aggregate inside a range summary.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct PrayerSummaryEntryDto {
    /// fajr | dhuhr | asr | maghrib | isha.
    pub prayer_name: String,
    /// Distinct days logged as performed.
    pub performed: usize,
    /// Distinct days logged as missed.
    pub missed: usize,
    /// Latest state logged for this prayer, when any.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub latest_status: Option<String>,
    /// Most recent day with a log for this prayer, when any.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub last_logged_date: Option<NaiveDate>,
}

/// `GET /api/v1/spiritual/prayer-logs/summary` response.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct PrayerSummaryResponse {
    /// First day of the window.
    pub from: NaiveDate,
    /// Last day of the window (inclusive).
    pub to: NaiveDate,
    /// Raw prayer log rows in the window.
    pub total_logs: usize,
    /// Per-day prayer states logged as performed (latest log per day wins).
    pub performed: usize,
    /// Per-day prayer states logged as missed (latest log per day wins).
    pub missed: usize,
    /// Canonical-order per-prayer breakdown (all five prayers).
    pub prayers: Vec<PrayerSummaryEntryDto>,
    /// Per-day states, oldest first.
    pub days: Vec<PrayerDayResponse>,
    /// Total performed logs in the range.
    pub performed_total: u32,
    /// Total missed logs in the range.
    pub missed_total: u32,
    /// Total unlogged slots in the range.
    pub pending_total: u32,
}

impl From<&PrayerSummary> for PrayerSummaryResponse {
    fn from(summary: &PrayerSummary) -> Self {
        Self {
            from: summary.from,
            to: summary.to,
            total_logs: summary.total_logs,
            performed: summary.performed,
            missed: summary.missed,
            prayers: summary
                .prayers
                .iter()
                .map(|entry| PrayerSummaryEntryDto {
                    prayer_name: entry.prayer_name.as_str().to_owned(),
                    performed: entry.performed,
                    missed: entry.missed,
                    latest_status: entry.latest_status.map(|status| status.as_str().to_owned()),
                    last_logged_date: entry.last_logged_date,
                })
                .collect(),
            days: summary.days.iter().map(PrayerDayResponse::from).collect(),
            performed_total: summary.performed_total,
            missed_total: summary.missed_total,
            pending_total: summary.pending_total,
        }
    }
}

/// Query for `GET /api/v1/spiritual/prayer-analytics`.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct PrayerAnalyticsQuery {
    /// Look-back window in days (1–90); defaults to 7.
    pub days: Option<u32>,
    /// IANA timezone used to resolve the local end day.
    pub tz: Option<String>,
    /// Fixed UTC offset in minutes used when `tz` is absent.
    pub tz_offset_minutes: Option<i32>,
}

/// One heat-strip day.
#[derive(Debug, Serialize, ToSchema)]
pub struct HeatDayDto {
    /// Calendar date.
    pub date: NaiveDate,
    /// Logged prayers that were performed.
    pub performed: u8,
    /// Logged prayers that were missed.
    pub missed: u8,
}

impl From<&DayPrayerCounts> for HeatDayDto {
    fn from(counts: &DayPrayerCounts) -> Self {
        Self {
            date: counts.date,
            performed: u8::try_from(counts.performed).unwrap_or(u8::MAX),
            missed: u8::try_from(counts.missed).unwrap_or(u8::MAX),
        }
    }
}

/// Bedtime after 01:00 vs missed Fajr rates (observation only).
#[derive(Debug, Serialize, ToSchema)]
pub struct BedtimeFajrCorrelationDto {
    /// Mornings with both bedtime and Fajr data.
    pub paired_days: usize,
    /// Paired mornings with a bedtime after 01:00.
    pub late_bedtime_days: usize,
    /// Fajr misses on those late-bedtime mornings.
    pub fajr_missed_on_late_days: usize,
    /// Miss rate (%) on late-bedtime mornings, exact decimal string.
    pub fajr_missed_rate_on_late_days: Option<String>,
    /// Fajr misses on other mornings.
    pub fajr_missed_other_days: usize,
    /// Miss rate (%) on other mornings, exact decimal string.
    pub fajr_missed_rate_other_days: Option<String>,
}

impl From<&BedtimeFajrCorrelation> for BedtimeFajrCorrelationDto {
    fn from(correlation: &BedtimeFajrCorrelation) -> Self {
        Self {
            paired_days: correlation.paired_days,
            late_bedtime_days: correlation.late_bedtime_days,
            fajr_missed_on_late_days: correlation.fajr_missed_on_late_days,
            fajr_missed_rate_on_late_days: correlation
                .fajr_missed_rate_on_late_days
                .map(|rate| rate.to_string()),
            fajr_missed_other_days: correlation.fajr_missed_other_days,
            fajr_missed_rate_other_days: correlation
                .fajr_missed_rate_other_days
                .map(|rate| rate.to_string()),
        }
    }
}

/// `GET /api/v1/spiritual/prayer-analytics` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct PrayerAnalyticsResponse {
    /// First day of the window.
    pub from: NaiveDate,
    /// Last day of the window.
    pub to: NaiveDate,
    /// Per-day performed/missed counts.
    pub heat_strip: Vec<HeatDayDto>,
    /// Bedtime vs Fajr rates (observation only — no judgment labels).
    pub correlation: BedtimeFajrCorrelationDto,
    /// Mornings with a Fajr log in the window.
    pub fajr_logged_days: usize,
}

impl From<&PrayerAnalytics> for PrayerAnalyticsResponse {
    fn from(analytics: &PrayerAnalytics) -> Self {
        Self {
            from: analytics.from,
            to: analytics.to,
            heat_strip: analytics.heat_strip.iter().map(HeatDayDto::from).collect(),
            correlation: BedtimeFajrCorrelationDto::from(&analytics.correlation),
            fajr_logged_days: analytics.fajr_logged_days,
        }
    }
}

/// One Quran/Adhkar tiny-habit preset.
#[derive(Debug, Serialize, ToSchema)]
pub struct TinyHabitPresetDto {
    /// Stable preset key.
    pub key: String,
    /// English title.
    pub title_en: String,
    /// Arabic title.
    pub title_ar: String,
    /// Anchor event key.
    pub anchor_event: String,
    /// Tiny seed action.
    pub seed_action: String,
}

impl From<&TinyHabitPreset> for TinyHabitPresetDto {
    fn from(preset: &TinyHabitPreset) -> Self {
        Self {
            key: preset.key.to_owned(),
            title_en: preset.title_en.to_owned(),
            title_ar: preset.title_ar.to_owned(),
            anchor_event: preset.anchor_event.to_owned(),
            seed_action: preset.seed_action.to_owned(),
        }
    }
}

// -------------------------------------------------------------- relationships

/// `POST /api/v1/spiritual/relationships` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct CreateRelationshipRequest {
    /// Display name.
    pub name: String,
    /// household | close_kin | extended_kin | mentors | professional_network.
    pub ring: String,
    /// Enforced cadence in days (1–3650).
    pub cadence_days: Option<i32>,
    /// Plaintext care notes (encrypted at rest with AES-256-GCM).
    pub notes: Option<String>,
    /// Preferred communication style.
    pub communication_style: Option<String>,
}

fn deserialize_double_option<'de, D, T>(deserializer: D) -> Result<Option<Option<T>>, D::Error>
where
    D: Deserializer<'de>,
    T: Deserialize<'de>,
{
    Option::<T>::deserialize(deserializer).map(Some)
}

/// `PATCH /api/v1/spiritual/relationships/{id}` body; omitted fields are
/// unchanged. `notes: ""` clears stored notes; `cadence_days: null` clears the
/// cadence.
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpdateRelationshipRequest {
    /// New display name.
    pub name: Option<String>,
    /// New ring.
    pub ring: Option<String>,
    /// New cadence (`null` clears it; omitted leaves it untouched).
    #[serde(default, deserialize_with = "deserialize_double_option")]
    #[schema(value_type = Option<i32>)]
    pub cadence_days: Option<Option<i32>>,
    /// Replacement plaintext notes; empty string clears.
    pub notes: Option<String>,
    /// New communication style; empty string clears.
    pub communication_style: Option<String>,
}

/// Stored relationship with decrypted care notes (ciphertext never leaves
/// the server).
#[derive(Debug, Serialize, ToSchema)]
pub struct RelationshipDto {
    /// Primary key.
    pub id: Uuid,
    /// Display name.
    pub name: String,
    /// household | close_kin | extended_kin | mentors | professional_network.
    pub ring: String,
    /// Enforced cadence in days.
    pub cadence_days: Option<i32>,
    /// Most recent logged touch instant.
    pub last_contact_at: Option<DateTime<Utc>>,
    /// Decrypted care notes.
    pub notes: Option<String>,
    /// Preferred communication style.
    pub communication_style: Option<String>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
}

impl From<&Relationship> for RelationshipDto {
    fn from(relationship: &Relationship) -> Self {
        Self {
            id: relationship.id,
            name: relationship.name.clone(),
            ring: relationship.ring.as_str().to_owned(),
            cadence_days: relationship.cadence_days,
            last_contact_at: relationship.last_contact_at,
            notes: relationship.notes.clone(),
            communication_style: relationship.communication_style.clone(),
            created_at: relationship.created_at,
            updated_at: relationship.updated_at,
        }
    }
}

/// One cadence-board row: relationship + computed status.
#[derive(Debug, Serialize, ToSchema)]
pub struct CadenceEntryDto {
    /// The relationship view.
    pub relationship: RelationshipDto,
    /// ok | due_soon | breached.
    pub status: String,
    /// Whole days since the last logged touch.
    pub days_since_contact: Option<i64>,
    /// Days past cadence (`0` when not overdue).
    pub days_overdue: i64,
}

impl From<&CadenceEntry> for CadenceEntryDto {
    fn from(entry: &CadenceEntry) -> Self {
        Self {
            relationship: RelationshipDto::from(&entry.relationship),
            status: entry.status.as_str().to_owned(),
            days_since_contact: entry.days_since_contact,
            days_overdue: entry.days_overdue,
        }
    }
}

/// `POST /api/v1/spiritual/relationships/{id}/interactions` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct LogInteractionRequest {
    /// visit | call | message | gift.
    pub interaction_type: String,
    /// ISO-8601 instant of the interaction.
    pub occurred_at: String,
    /// Optional one-line context.
    pub summary: Option<String>,
    /// Optional producer-generated dedup key for offline replay.
    pub client_event_id: Option<String>,
}

/// One logged interaction.
#[derive(Debug, Serialize, ToSchema)]
pub struct InteractionDto {
    /// Primary key.
    pub id: Uuid,
    /// Owning relationship.
    pub relationship_id: Uuid,
    /// visit | call | message | gift.
    pub interaction_type: String,
    /// When it happened.
    pub occurred_at: DateTime<Utc>,
    /// Optional one-line context.
    pub summary: Option<String>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

impl From<&RelationshipInteraction> for InteractionDto {
    fn from(interaction: &RelationshipInteraction) -> Self {
        Self {
            id: interaction.id,
            relationship_id: interaction.relationship_id,
            interaction_type: interaction.interaction_type.as_str().to_owned(),
            occurred_at: interaction.occurred_at,
            summary: interaction.summary.clone(),
            created_at: interaction.created_at,
        }
    }
}

/// One breached tie in a Floor Guard check outcome.
#[derive(Debug, Serialize, ToSchema)]
pub struct FloorBreachDto {
    /// Relationship primary key.
    pub relationship_id: Uuid,
    /// Display name.
    pub name: String,
    /// household | close_kin (floor-guarded rings only).
    pub ring: String,
    /// Enforced cadence in days.
    pub cadence_days: Option<i32>,
    /// Days past cadence.
    pub days_overdue: i64,
    /// Last logged touch, when any.
    pub last_contact_at: Option<DateTime<Utc>>,
}

impl From<&FloorBreach> for FloorBreachDto {
    fn from(breach: &FloorBreach) -> Self {
        Self {
            relationship_id: breach.relationship_id,
            name: breach.name.clone(),
            ring: breach.ring.as_str().to_owned(),
            cadence_days: breach.cadence_days,
            days_overdue: breach.days_overdue,
            last_contact_at: breach.last_contact_at,
        }
    }
}

/// `POST /api/v1/spiritual/relationships/floor-check` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct FloorCheckResponse {
    /// Guarded relationships evaluated.
    pub guarded_checked: usize,
    /// Ties currently breached.
    pub breached: Vec<FloorBreachDto>,
    /// Ties that newly crossed into breached (each emitted
    /// `relationship.floor_dipped`).
    pub dipped: Vec<FloorBreachDto>,
}

impl From<&FloorCheckOutcome> for FloorCheckResponse {
    fn from(outcome: &FloorCheckOutcome) -> Self {
        Self {
            guarded_checked: outcome.guarded_checked,
            breached: outcome.breached.iter().map(FloorBreachDto::from).collect(),
            dipped: outcome.dipped.iter().map(FloorBreachDto::from).collect(),
        }
    }
}

// -------------------------------------------------------------------- zakat

/// Query for `GET /api/v1/spiritual/zakat/hawl`.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct ZakatHawlQuery {
    /// Hawl anchor date `YYYY-MM-DD`; falls back to the saved profile.
    pub anchor_date: Option<String>,
    /// Nisab threshold in EGP, exact decimal string; falls back to the profile.
    pub nisab_egp: Option<String>,
    /// Evaluation day `YYYY-MM-DD`; defaults to local today.
    pub as_of: Option<String>,
    /// IANA timezone used to resolve local today.
    pub tz: Option<String>,
    /// Fixed UTC offset in minutes used when `tz` is absent.
    pub tz_offset_minutes: Option<i32>,
}

/// Exact zakatable asset breakdown.
#[derive(Debug, Serialize, ToSchema)]
pub struct ZakatableAssetsDto {
    /// Sum of EGP account balances.
    pub liquid_cash: String,
    /// Sum of liquid_cash/semi_liquid asset median values.
    pub semi_liquid: String,
}

impl From<&ZakatableAssets> for ZakatableAssetsDto {
    fn from(assets: &ZakatableAssets) -> Self {
        Self {
            liquid_cash: assets.liquid_cash.to_string(),
            semi_liquid: assets.semi_liquid.to_string(),
        }
    }
}

/// `GET /api/v1/spiritual/zakat/hawl` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct ZakatHawlResponse {
    /// User-supplied anchor date.
    pub anchor_date: NaiveDate,
    /// Evaluation date.
    pub as_of: NaiveDate,
    /// `anchor_date + 354 days`.
    pub completion_date: NaiveDate,
    /// True when the lunar year has completed.
    pub hawl_complete: bool,
    /// Days remaining until completion (`0` once complete).
    pub days_remaining: i64,
    /// Exact asset breakdown.
    pub zakatable: ZakatableAssetsDto,
    /// Exact zakatable net total (decimal string).
    pub net_zakatable: String,
    /// User-supplied nisab (decimal string).
    pub nisab_egp: String,
    /// Exact 2.5% due when complete and above nisab (decimal string).
    pub zakat_due: Option<String>,
    /// Applied rate (decimal string `0.025`).
    pub zakat_rate: String,
}

impl From<&ZakatHawlReport> for ZakatHawlResponse {
    fn from(report: &ZakatHawlReport) -> Self {
        Self {
            anchor_date: report.anchor_date,
            as_of: report.as_of,
            completion_date: report.completion_date,
            hawl_complete: report.hawl_complete,
            days_remaining: report.days_remaining,
            zakatable: ZakatableAssetsDto::from(&report.zakatable),
            net_zakatable: report.net_zakatable.to_string(),
            nisab_egp: report.nisab_egp.to_string(),
            zakat_due: report.zakat_due.map(|due| due.to_string()),
            zakat_rate: report.zakat_rate.to_string(),
        }
    }
}

/// Fixed 2.5% rate constant surfaced for OpenAPI clients (kept as Decimal in
/// the domain; referenced so `Decimal` remains part of this module's surface).
pub const ZAKAT_RATE_DOC_SAMPLE: Decimal = Decimal::from_parts(25, 0, 0, false, 3);

// -------------------------------------------------- T-API-04 prayer expansion

/// Query for `GET /api/v1/spiritual/prayer-logs/today`.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct PrayerDayQuery {
    /// Local day `YYYY-MM-DD`; defaults to today in `tz`/offset/UTC.
    pub date: Option<String>,
    /// IANA timezone (e.g. `Africa/Cairo`).
    pub tz: Option<String>,
    /// Fixed UTC offset in minutes used when `tz` is absent (-840..=840).
    pub tz_offset_minutes: Option<i32>,
}

/// Query for `GET /api/v1/spiritual/prayer-logs/summary`.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct PrayerSummaryQuery {
    /// Inclusive start day `YYYY-MM-DD`; defaults to 29 days before `to`.
    pub from: Option<String>,
    /// Inclusive end day `YYYY-MM-DD`; defaults to local today.
    pub to: Option<String>,
    /// IANA timezone used to resolve local today.
    pub tz: Option<String>,
    /// Fixed UTC offset in minutes used when `tz` is absent.
    pub tz_offset_minutes: Option<i32>,
}

/// `PUT /api/v1/spiritual/prayer-logs/{date}/{prayer_name}` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpsertPrayerRequest {
    /// congregation | ontime | late | missed.
    pub status: String,
}

/// One prayer slot in the day state.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct PrayerSlotDto {
    /// fajr | dhuhr | asr | maghrib | isha.
    pub prayer_name: String,
    /// Logged status, when logged.
    pub status: Option<String>,
    /// Log creation instant, when logged.
    pub logged_at: Option<DateTime<Utc>>,
    /// Full stored row, when logged.
    pub log: Option<PrayerLogDto>,
}

impl From<&lifeos_application::spiritual_relations::PrayerDayEntry> for PrayerSlotDto {
    fn from(entry: &lifeos_application::spiritual_relations::PrayerDayEntry) -> Self {
        Self {
            prayer_name: entry.prayer_name.as_str().to_owned(),
            status: entry.log.as_ref().map(|log| log.status.as_str().to_owned()),
            logged_at: entry.log.as_ref().map(|log| log.created_at),
            log: entry.log.as_ref().map(PrayerLogDto::from),
        }
    }
}

/// `GET /api/v1/spiritual/prayer-logs/today` response.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct PrayerDayResponse {
    /// The local calendar day.
    pub date: NaiveDate,
    /// All five prayers in canonical order.
    pub prayers: Vec<PrayerSlotDto>,
    /// Logged prayers that were performed.
    pub performed: u8,
    /// Logged prayers that were missed.
    pub missed: u8,
    /// Prayers not logged yet.
    pub pending: u8,
}

impl From<&PrayerDayState> for PrayerDayResponse {
    fn from(state: &PrayerDayState) -> Self {
        Self {
            date: state.date,
            prayers: state.prayers.iter().map(PrayerSlotDto::from).collect(),
            performed: state.performed,
            missed: state.missed,
            pending: state.pending,
        }
    }
}

/// One entry of a prayer batch outbox request.
#[derive(Debug, Deserialize, ToSchema)]
pub struct PrayerBatchEntryRequest {
    /// Calendar day `YYYY-MM-DD`.
    pub date: String,
    /// fajr | dhuhr | asr | maghrib | isha.
    pub prayer_name: String,
    /// congregation | ontime | late | missed.
    pub status: String,
    /// Optional producer-generated dedup key; when omitted the entry is a
    /// deterministic per-day upsert.
    pub client_event_id: Option<String>,
}

/// `POST /api/v1/spiritual/prayer-logs/batch` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct PrayerBatchRequest {
    /// Outbox entries applied in order.
    pub entries: Vec<PrayerBatchEntryRequest>,
}

/// Per-entry batch result.
#[derive(Debug, Serialize, ToSchema)]
pub struct PrayerBatchItemDto {
    /// Index into the request `entries`.
    pub index: usize,
    /// True when the entry was applied (new or updated).
    pub persisted: bool,
    /// The stored row, when the entry succeeded.
    pub log: Option<PrayerLogDto>,
    /// Validation error message, when the entry failed.
    pub error: Option<String>,
}

/// `POST /api/v1/spiritual/prayer-logs/batch` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct PrayerBatchResponse {
    /// Per-entry results in request order.
    pub results: Vec<PrayerBatchItemDto>,
    /// Entries that inserted a new row or updated one.
    pub persisted_count: u32,
    /// Entries that replayed an existing `client_event_id`.
    pub duplicate_count: u32,
    /// Entries rejected by validation.
    pub failed_count: u32,
}

/// One curated city in `GET /api/v1/spiritual/cities`.
#[derive(Debug, Serialize, ToSchema)]
pub struct CityDto {
    /// English display name.
    pub name: String,
    /// Arabic display name.
    pub name_ar: String,
    /// Country name.
    pub country: String,
    /// ISO 3166-1 alpha-2 country code.
    pub country_code: String,
    /// Latitude in decimal degrees.
    pub latitude: f64,
    /// Longitude in decimal degrees.
    pub longitude: f64,
    /// IANA timezone name.
    pub timezone: String,
    /// Default calculation method key.
    pub method: String,
}

impl From<&crate::spiritual_relations::cities::CitySeed> for CityDto {
    fn from(seed: &crate::spiritual_relations::cities::CitySeed) -> Self {
        Self {
            name: seed.name.to_owned(),
            name_ar: seed.name_ar.to_owned(),
            country: seed.country.to_owned(),
            country_code: seed.country_code.to_owned(),
            latitude: seed.latitude,
            longitude: seed.longitude,
            timezone: seed.timezone.to_owned(),
            method: seed.method.to_owned(),
        }
    }
}

/// Query for `GET /api/v1/spiritual/cities`.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct CitiesQuery {
    /// Case-insensitive search over English/Arabic name, country, or code.
    pub q: Option<String>,
}

/// Query for `GET /api/v1/prayer/times`.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct PrayerTimesQuery {
    /// Day `YYYY-MM-DD`; defaults to today in the resolved timezone.
    pub date: Option<String>,
    /// Latitude in decimal degrees (`lat` alias accepted).
    #[serde(alias = "lat")]
    pub latitude: Option<f64>,
    /// Longitude in decimal degrees (`lng` alias accepted).
    #[serde(alias = "lng")]
    pub longitude: Option<f64>,
    /// egyptian | isna | mwl | umm_al_qura (aliases accepted); defaults egyptian.
    pub method: Option<String>,
    /// IANA timezone used for the DST-correct civil offset at `date`.
    pub tz: Option<String>,
    /// Fixed UTC offset in minutes when `tz` is absent.
    pub tz_offset_minutes: Option<i32>,
    /// Direct UTC offset in seconds when neither `tz` nor minutes is given.
    pub utc_offset_seconds: Option<i64>,
}

/// `GET /api/v1/prayer/times` response (minutes from local midnight plus
/// RFC 3339 instants).
#[derive(Debug, Serialize, ToSchema)]
pub struct PrayerTimesResponse {
    /// Requested local day.
    pub date: NaiveDate,
    /// Applied calculation method slug.
    pub method: String,
    /// IANA timezone, when supplied.
    pub timezone: Option<String>,
    /// Applied UTC offset in seconds for that local day.
    pub utc_offset_seconds: i32,
    /// Fajr minutes from local midnight.
    pub fajr: u16,
    /// Sunrise minutes from local midnight.
    pub sunrise: u16,
    /// Dhuhr minutes from local midnight.
    pub dhuhr: u16,
    /// Asr minutes from local midnight.
    pub asr: u16,
    /// Maghrib minutes from local midnight.
    pub maghrib: u16,
    /// Isha minutes from local midnight.
    pub isha: u16,
    /// Fajr instant (RFC 3339 UTC).
    pub fajr_at: String,
    /// Sunrise instant (RFC 3339 UTC).
    pub sunrise_at: String,
    /// Dhuhr instant (RFC 3339 UTC).
    pub dhuhr_at: String,
    /// Asr instant (RFC 3339 UTC).
    pub asr_at: String,
    /// Maghrib instant (RFC 3339 UTC).
    pub maghrib_at: String,
    /// Isha instant (RFC 3339 UTC).
    pub isha_at: String,
    /// True when the day is a Friday (Jumu'ah).
    pub is_jumuah: bool,
    /// True when the tabular Hijri month is Ramadan.
    pub is_ramadan: bool,
}

/// `GET /api/v1/spiritual/prayer-settings` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct PrayerSettingsDto {
    /// City display name.
    pub city: Option<String>,
    /// Country display name.
    pub country: Option<String>,
    /// Prayer latitude in decimal degrees.
    pub latitude: Option<f64>,
    /// Prayer longitude in decimal degrees.
    pub longitude: Option<f64>,
    /// IANA timezone.
    pub timezone: String,
    /// Calculation method key.
    pub method: String,
    /// Whether the user consented to storing location.
    pub location_consent: bool,
    /// Last write instant (RFC 3339), when saved.
    pub updated_at: Option<String>,
    /// False when the defaults are returned because nothing is saved yet.
    pub saved: bool,
}

impl PrayerSettingsDto {
    /// Defaults returned when no row is stored.
    #[must_use]
    pub fn defaults() -> Self {
        Self {
            city: None,
            country: None,
            latitude: None,
            longitude: None,
            timezone: "Africa/Cairo".to_owned(),
            method: "egyptian".to_owned(),
            location_consent: false,
            updated_at: None,
            saved: false,
        }
    }
}

impl From<&PrayerSettings> for PrayerSettingsDto {
    fn from(settings: &PrayerSettings) -> Self {
        Self {
            city: settings.city.clone(),
            country: settings.country.clone(),
            latitude: settings.latitude,
            longitude: settings.longitude,
            timezone: settings.timezone.clone(),
            method: settings.method.clone(),
            location_consent: settings.location_consent,
            updated_at: Some(settings.updated_at.to_rfc3339()),
            saved: true,
        }
    }
}

/// `PUT /api/v1/spiritual/prayer-settings` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct PrayerSettingsUpdateRequest {
    /// City display name.
    pub city: Option<String>,
    /// Country display name.
    pub country: Option<String>,
    /// Prayer latitude in decimal degrees.
    pub latitude: Option<f64>,
    /// Prayer longitude in decimal degrees.
    pub longitude: Option<f64>,
    /// IANA timezone; defaults to `Africa/Cairo`.
    pub timezone: Option<String>,
    /// Calculation method; defaults to `egyptian`.
    pub method: Option<String>,
    /// Location consent; defaults to false.
    pub location_consent: Option<bool>,
}

/// `PUT /api/v1/spiritual/zakat/profile` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct ZakatProfileRequest {
    /// Hawl anchor day `YYYY-MM-DD`.
    pub anchor_date: String,
    /// Positive nisab threshold in EGP, exact decimal string.
    pub nisab_egp: String,
}

/// `GET/PUT /api/v1/spiritual/zakat/profile` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct ZakatProfileResponse {
    /// True when a profile is saved.
    pub saved: bool,
    /// Saved anchor day.
    pub anchor_date: Option<NaiveDate>,
    /// Saved nisab threshold (decimal string).
    pub nisab_egp: Option<String>,
    /// Last write instant (RFC 3339).
    pub updated_at: Option<String>,
    /// Evaluation day used for the derived Hawl fields.
    pub as_of: NaiveDate,
    /// `anchor_date + 354 days`.
    pub completion_date: Option<NaiveDate>,
    /// True when the Hawl has completed as of `as_of`.
    pub hawl_complete: Option<bool>,
    /// Days remaining until completion (`0` once complete).
    pub days_remaining: Option<i64>,
}

impl ZakatProfileResponse {
    /// Builds the response (with derived Hawl fields) from a stored profile.
    #[must_use]
    pub fn from_profile(profile: &ZakatProfile, as_of: NaiveDate) -> Self {
        let state = lifeos_domain::spiritual_relations::hawl_state(profile.anchor_date, as_of);
        Self {
            saved: true,
            anchor_date: Some(profile.anchor_date),
            nisab_egp: Some(profile.nisab_egp.to_string()),
            updated_at: Some(profile.updated_at.to_rfc3339()),
            as_of,
            completion_date: Some(state.completion_date),
            hawl_complete: Some(state.complete),
            days_remaining: Some(state.days_remaining),
        }
    }

    /// Empty response when no profile is saved.
    #[must_use]
    pub fn empty(as_of: NaiveDate) -> Self {
        Self {
            saved: false,
            anchor_date: None,
            nisab_egp: None,
            updated_at: None,
            as_of,
            completion_date: None,
            hawl_complete: None,
            days_remaining: None,
        }
    }
}

/// `GET /api/v1/spiritual/floor-status` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct FloorStatusResponse {
    /// Evaluation instant (RFC 3339).
    pub generated_at: String,
    /// Floor-guarded ties evaluated.
    pub guarded_count: usize,
    /// Guarded ties currently breached.
    pub breached_count: usize,
    /// Guarded ties approaching cadence.
    pub due_soon_count: usize,
    /// Guarded ties on ok cadence.
    pub ok_count: usize,
    /// Breached ties, most overdue first.
    pub breached: Vec<FloorBreachDto>,
    /// Ties due soon.
    pub due_soon: Vec<FloorBreachDto>,
}

impl From<&FloorStatusReport> for FloorStatusResponse {
    fn from(report: &FloorStatusReport) -> Self {
        Self {
            generated_at: report.generated_at.to_rfc3339(),
            guarded_count: report.guarded_count,
            breached_count: report.breached_count,
            due_soon_count: report.due_soon_count,
            ok_count: report.ok_count,
            breached: report.breached.iter().map(FloorBreachDto::from).collect(),
            due_soon: report.due_soon.iter().map(FloorBreachDto::from).collect(),
        }
    }
}

// --------------------------------------------------- T-API-04 zakat profile

/// Query for `GET /api/v1/spiritual/zakat/profile`.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct ZakatProfileQuery {
    /// Evaluation day `YYYY-MM-DD`; defaults to local today.
    pub as_of: Option<String>,
    /// IANA timezone used to resolve local today.
    pub tz: Option<String>,
    /// Fixed UTC offset in minutes used when `tz` is absent.
    pub tz_offset_minutes: Option<i32>,
}
