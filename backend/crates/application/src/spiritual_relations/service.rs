//! Module 6 use cases: idempotent prayer logging with non-judgmental bedtime
//! analytics, Quran/Adhkar tiny-habit presets, Zakat Lunar Hawl, Relatives
//! Circle Cadence with encrypted care notes and the daily Floor Guard
//! (Doc 02 §6.2–6.3, TASK-401).

use std::collections::{BTreeMap, HashMap};
use std::sync::Arc;

use chrono::{DateTime, Duration, NaiveDate, NaiveTime, Utc};
use chrono_tz::Tz;
use lifeos_domain::prayer::CalculationMethod;
use lifeos_domain::spiritual_relations::{
    bedtime_night, correlate_bedtime_with_fajr, evaluate_cadence, hawl_state, pair_observations,
    zakat_due, zakat_rate, BedtimeFajrCorrelation, DayPrayerCounts, FloorStatus, PrayerLog,
    PrayerLogStatus, PrayerName, Relationship, RelationshipInteraction, Ring, TinyHabitPreset,
    ZakatableAssets, TINY_HABIT_PRESETS,
};
use rust_decimal::Decimal;
use tokio::sync::Mutex;
use uuid::Uuid;

use super::error::SpiritualError;
use super::ports::{
    InteractionInsertOutcome, NewInteraction, NewPrayerLog, NewRelationshipRecord, NoteCipher,
    PrayerLogInsertOutcome, PrayerLogRepository, PrayerSettings, PrayerSettingsRepository,
    PrayerSettingsUpdate, RelationshipInteractionRepository, RelationshipRecord,
    RelationshipRepository, SleepSamplePort, SpiritualRelationsEvent,
    SpiritualRelationsEventPublisher, UpdateRelationshipRecord, ZakatProfile,
    ZakatProfileRepository, ZakatSourcePort,
};

/// Scheduler page size for the daily Floor Guard scan.
pub const FLOOR_SCAN_PAGE_SIZE: usize = 200;
/// Maximum prayer-analytics look-back window in days.
pub const MAX_ANALYTICS_DAYS: u32 = 90;
/// Maximum relationship display-name length.
pub const MAX_NAME_CHARS: usize = 120;
/// Maximum free-text length for communication style / interaction summary.
pub const MAX_NOTE_CHARS: usize = 280;

/// Creates one relationship (care notes arrive as plaintext and are encrypted
/// before persistence).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewRelationshipInput {
    /// Display name.
    pub name: String,
    /// Concentric ring.
    pub ring: Ring,
    /// Enforced cadence in days.
    pub cadence_days: Option<i32>,
    /// Plaintext care notes (encrypted at rest).
    pub notes: Option<String>,
    /// Preferred communication style.
    pub communication_style: Option<String>,
}

/// Partial relationship update (`PATCH` semantics).
///
/// `notes`: `None` leaves untouched; `Some("")` clears the stored notes;
/// any other `Some(text)` replaces them (encrypted at rest).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct UpdateRelationshipInput {
    /// New display name.
    pub name: Option<String>,
    /// New ring.
    pub ring: Option<Ring>,
    /// New cadence (`Some(None)` clears).
    pub cadence_days: Option<Option<i32>>,
    /// Replacement / cleared plaintext care notes.
    pub notes: Option<String>,
    /// New communication style (`Some("")` clears).
    pub communication_style: Option<String>,
}

/// One cadence-board row: the relationship plus its computed status.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CadenceEntry {
    /// The relationship view (care notes decrypted).
    pub relationship: Relationship,
    /// Computed cadence / floor status.
    pub status: FloorStatus,
    /// Whole days since the last logged touch.
    pub days_since_contact: Option<i64>,
    /// Days past cadence (`0` when not overdue).
    pub days_overdue: i64,
}

/// Per-prayer aggregate inside a prayer-log range summary.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PrayerSummaryEntry {
    /// Which of the five prayers.
    pub prayer_name: PrayerName,
    /// Distinct days logged as performed (`congregation|ontime|late`).
    pub performed: usize,
    /// Distinct days logged as missed.
    pub missed: usize,
    /// The most recent state logged for this prayer, when any.
    pub latest_status: Option<PrayerLogStatus>,
    /// The most recent day with a log for this prayer, when any.
    pub last_logged_date: Option<NaiveDate>,
}

/// Non-judgmental prayer analytics payload: heat-strip counts + correlation.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PrayerAnalytics {
    /// First day of the window.
    pub from: NaiveDate,
    /// Last day of the window (inclusive).
    pub to: NaiveDate,
    /// Per-day performed/missed prayer counts for the heat-strip.
    pub heat_strip: Vec<DayPrayerCounts>,
    /// Bedtime (after 01:00) vs missed Fajr rates — observation only.
    pub correlation: BedtimeFajrCorrelation,
    /// Mornings with a Fajr log in the window.
    pub fajr_logged_days: usize,
}

/// Exact Zakat Lunar Hawl report (Doc 03 §4.3-10).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ZakatHawlReport {
    /// User-supplied Hawl anchor date.
    pub anchor_date: NaiveDate,
    /// Evaluation date.
    pub as_of: NaiveDate,
    /// `anchor_date + 354 days`.
    pub completion_date: NaiveDate,
    /// True when the lunar year has completed.
    pub hawl_complete: bool,
    /// Days remaining until completion (`0` once complete).
    pub days_remaining: i64,
    /// Exact asset breakdown read from Module 4 Finance.
    pub zakatable: ZakatableAssets,
    /// Exact zakatable net total.
    pub net_zakatable: Decimal,
    /// User-supplied nisab threshold.
    pub nisab_egp: Decimal,
    /// Exact 2.5% due when complete and above nisab.
    pub zakat_due: Option<Decimal>,
    /// The applied rate (0.025).
    pub zakat_rate: Decimal,
}

/// One prayer slot in a day state: the stored log when present.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PrayerDayEntry {
    /// Which of the five prayers.
    pub prayer_name: PrayerName,
    /// The stored row for `(user, date, prayer_name)`, when logged.
    pub log: Option<PrayerLog>,
}

/// Full day state of the five daily prayers for one local date.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PrayerDayState {
    /// The local calendar day.
    pub date: NaiveDate,
    /// All five prayers in canonical order.
    pub prayers: Vec<PrayerDayEntry>,
    /// Logged prayers that were performed (non-missed).
    pub performed: u8,
    /// Logged prayers that were missed.
    pub missed: u8,
    /// Prayers not logged yet today.
    pub pending: u8,
}

/// Prayer summary over a bounded local date range.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PrayerSummary {
    /// First day of the window.
    pub from: NaiveDate,
    /// Last day of the window (inclusive).
    pub to: NaiveDate,
    /// Raw log rows returned in the range.
    pub total_logs: usize,
    /// Distinct performed `(day, prayer)` states (latest log per day wins).
    pub performed: usize,
    /// Distinct missed `(day, prayer)` states (latest log per day wins).
    pub missed: usize,
    /// Canonical-order per-prayer breakdown (all five prayers always present).
    pub prayers: Vec<PrayerSummaryEntry>,
    /// Per-day states, oldest first.
    pub days: Vec<PrayerDayState>,
    /// Total performed logs in the range.
    pub performed_total: u32,
    /// Total missed logs in the range.
    pub missed_total: u32,
    /// Total unlogged slots in the range.
    pub pending_total: u32,
}

/// Floor Guard status snapshot for one user (no events published).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FloorStatusReport {
    /// Evaluation instant.
    pub generated_at: DateTime<Utc>,
    /// Floor-guarded ties evaluated.
    pub guarded_count: usize,
    /// Guarded ties currently breached.
    pub breached_count: usize,
    /// Guarded ties due soon.
    pub due_soon_count: usize,
    /// Guarded ties on ok cadence.
    pub ok_count: usize,
    /// Breached ties, most overdue first.
    pub breached: Vec<FloorBreach>,
    /// Ties approaching their cadence.
    pub due_soon: Vec<FloorBreach>,
}

/// One breached tie included in a Floor Guard check outcome.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FloorBreach {
    /// Relationship primary key.
    pub relationship_id: Uuid,
    /// Display name.
    pub name: String,
    /// Contact ring (always a floor-guarded ring).
    pub ring: Ring,
    /// Enforced cadence in days.
    pub cadence_days: Option<i32>,
    /// Days past cadence.
    pub days_overdue: i64,
    /// Last logged touch, when any.
    pub last_contact_at: Option<DateTime<Utc>>,
}

/// Outcome of one Floor Guard scan.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct FloorCheckOutcome {
    /// Guarded relationships evaluated.
    pub guarded_checked: usize,
    /// Ties currently breached.
    pub breached: Vec<FloorBreach>,
    /// Ties that newly crossed into breached during this check.
    pub dipped: Vec<FloorBreach>,
}

/// Shared Module 6 use-case service.
pub struct SpiritualRelationsService {
    prayer_logs: Arc<dyn PrayerLogRepository>,
    relationships: Arc<dyn RelationshipRepository>,
    interactions: Arc<dyn RelationshipInteractionRepository>,
    cipher: Arc<dyn NoteCipher>,
    zakat_source: Arc<dyn ZakatSourcePort>,
    sleep_samples: Arc<dyn SleepSamplePort>,
    events: Arc<dyn SpiritualRelationsEventPublisher>,
    prayer_settings: Option<Arc<dyn PrayerSettingsRepository>>,
    zakat_profile: Option<Arc<dyn ZakatProfileRepository>>,
    floor_state: Mutex<HashMap<Uuid, FloorStatus>>,
}

impl SpiritualRelationsService {
    /// Builds the service from its ports.
    #[must_use]
    pub fn new(
        prayer_logs: Arc<dyn PrayerLogRepository>,
        relationships: Arc<dyn RelationshipRepository>,
        interactions: Arc<dyn RelationshipInteractionRepository>,
        cipher: Arc<dyn NoteCipher>,
        zakat_source: Arc<dyn ZakatSourcePort>,
        sleep_samples: Arc<dyn SleepSamplePort>,
        events: Arc<dyn SpiritualRelationsEventPublisher>,
    ) -> Self {
        Self {
            prayer_logs,
            relationships,
            interactions,
            cipher,
            zakat_source,
            sleep_samples,
            events,
            prayer_settings: None,
            zakat_profile: None,
            floor_state: Mutex::new(HashMap::new()),
        }
    }

    /// Attaches the persisted prayer-settings repository.
    #[must_use]
    pub fn with_prayer_settings(mut self, store: Arc<dyn PrayerSettingsRepository>) -> Self {
        self.prayer_settings = Some(store);
        self
    }

    /// Attaches the persisted Zakat-profile repository.
    #[must_use]
    pub fn with_zakat_profile(mut self, store: Arc<dyn ZakatProfileRepository>) -> Self {
        self.zakat_profile = Some(store);
        self
    }

    // ------------------------------------------------------------- Prayers

    /// Logs one prayer idempotently on `client_event_id` (Doc 06 §2.3-5).
    pub async fn log_prayer(
        &self,
        user_id: Uuid,
        new: &NewPrayerLog,
    ) -> Result<PrayerLogInsertOutcome, SpiritualError> {
        let client_event_id = new.client_event_id.trim();
        if client_event_id.is_empty() {
            return Err(SpiritualError::Validation(
                "client_event_id is required".to_owned(),
            ));
        }
        if client_event_id.len() > 128 {
            return Err(SpiritualError::Validation(
                "client_event_id may be at most 128 characters".to_owned(),
            ));
        }
        let sanitized = NewPrayerLog {
            date: new.date,
            prayer_name: new.prayer_name,
            status: new.status,
            client_event_id: client_event_id.to_owned(),
        };
        self.prayer_logs.insert(user_id, &sanitized).await
    }

    /// Lists prayer logs inside `[from, to]` (inclusive), validating order and
    /// bounding the span to one year.
    pub async fn prayer_range(
        &self,
        user_id: Uuid,
        from: NaiveDate,
        to: NaiveDate,
    ) -> Result<Vec<lifeos_domain::spiritual_relations::PrayerLog>, SpiritualError> {
        if from > to {
            return Err(SpiritualError::Validation(
                "from must not be after to".to_owned(),
            ));
        }
        if (to - from).num_days() > 366 {
            return Err(SpiritualError::Validation(
                "date range may span at most 366 days".to_owned(),
            ));
        }
        self.prayer_logs.range(user_id, from, to).await
    }

    /// Deterministic per-day upsert (`PUT /spiritual/prayer-logs/{date}/{prayer}`):
    /// one row per `(user, date, prayer_name)`; a second call updates `status`
    /// in place.
    pub async fn upsert_prayer(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        prayer_name: PrayerName,
        status: PrayerLogStatus,
    ) -> Result<PrayerLog, SpiritualError> {
        self.prayer_logs
            .upsert_for_date(user_id, date, prayer_name, status)
            .await
    }

    /// Builds the five-prayer day state for `date` (latest log per prayer wins).
    pub async fn prayer_day(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<PrayerDayState, SpiritualError> {
        let logs = self.prayer_logs.range(user_id, date, date).await?;
        let mut latest: BTreeMap<PrayerName, PrayerLog> = BTreeMap::new();
        for log in logs {
            latest.insert(log.prayer_name, log);
        }
        Ok(build_prayer_day(date, &latest))
    }

    /// Per-day and total prayer summary over `[from, to]`.
    pub async fn prayer_summary(
        &self,
        user_id: Uuid,
        from: NaiveDate,
        to: NaiveDate,
    ) -> Result<PrayerSummary, SpiritualError> {
        if from > to {
            return Err(SpiritualError::Validation(
                "from must not be after to".to_owned(),
            ));
        }
        if (to - from).num_days() > 366 {
            return Err(SpiritualError::Validation(
                "date range may span at most 366 days".to_owned(),
            ));
        }
        let logs = self.prayer_logs.range(user_id, from, to).await?;
        let total_logs = logs.len();
        // Latest log per (date, prayer) wins; the repository orders by
        // created_at so later inserts overwrite earlier corrections.
        let mut latest_by_day: BTreeMap<(NaiveDate, PrayerName), PrayerLog> = BTreeMap::new();
        for log in logs {
            latest_by_day.insert((log.date, log.prayer_name), log);
        }
        let mut performed_by_prayer: BTreeMap<PrayerName, usize> = BTreeMap::new();
        let mut missed_by_prayer: BTreeMap<PrayerName, usize> = BTreeMap::new();
        let mut latest_status: BTreeMap<PrayerName, (NaiveDate, PrayerLogStatus)> = BTreeMap::new();
        for ((date, prayer_name), log) in &latest_by_day {
            let status = log.status;
            if status.is_performed() {
                *performed_by_prayer.entry(*prayer_name).or_insert(0) += 1;
            } else {
                *missed_by_prayer.entry(*prayer_name).or_insert(0) += 1;
            }
            latest_status
                .entry(*prayer_name)
                .and_modify(|(latest_date, latest)| {
                    if *date >= *latest_date {
                        *latest_date = *date;
                        *latest = status;
                    }
                })
                .or_insert((*date, status));
        }
        let prayers: Vec<PrayerSummaryEntry> = PrayerName::ALL
            .into_iter()
            .map(|prayer_name| {
                let performed = performed_by_prayer.get(&prayer_name).copied().unwrap_or(0);
                let missed = missed_by_prayer.get(&prayer_name).copied().unwrap_or(0);
                let latest = latest_status.get(&prayer_name);
                PrayerSummaryEntry {
                    prayer_name,
                    performed,
                    missed,
                    latest_status: latest.map(|(_, status)| *status),
                    last_logged_date: latest.map(|(date, _)| *date),
                }
            })
            .collect();
        let performed = prayers.iter().map(|entry| entry.performed).sum();
        let missed = prayers.iter().map(|entry| entry.missed).sum();

        let mut days = Vec::new();
        let mut performed_total = 0_u32;
        let mut missed_total = 0_u32;
        let mut pending_total = 0_u32;
        let mut cursor = from;
        while cursor <= to {
            let day_logs: BTreeMap<PrayerName, PrayerLog> = latest_by_day
                .iter()
                .filter(|((date, _), _)| *date == cursor)
                .map(|((_, name), log)| (*name, log.clone()))
                .collect();
            let day = build_prayer_day(cursor, &day_logs);
            performed_total += u32::from(day.performed);
            missed_total += u32::from(day.missed);
            pending_total += u32::from(day.pending);
            days.push(day);
            let Some(next) = cursor.succ_opt() else {
                break;
            };
            cursor = next;
        }
        Ok(PrayerSummary {
            from,
            to,
            total_logs,
            performed,
            missed,
            prayers,
            days,
            performed_total,
            missed_total,
            pending_total,
        })
    }

    /// Reads the persisted prayer settings (`None` when never saved).
    pub async fn prayer_settings(
        &self,
        user_id: Uuid,
    ) -> Result<Option<PrayerSettings>, SpiritualError> {
        let store = self
            .prayer_settings
            .as_ref()
            .ok_or(SpiritualError::Unavailable("prayer settings"))?;
        store.get(user_id).await
    }

    /// Validates and persists the prayer settings; `location_consent` is
    /// stored verbatim and gates location-based auto-pause updates.
    pub async fn set_prayer_settings(
        &self,
        user_id: Uuid,
        input: &PrayerSettingsUpdate,
    ) -> Result<PrayerSettings, SpiritualError> {
        let store = self
            .prayer_settings
            .as_ref()
            .ok_or(SpiritualError::Unavailable("prayer settings"))?;
        let timezone = input.timezone.trim();
        if timezone.parse::<Tz>().is_err() {
            return Err(SpiritualError::Validation(format!(
                "timezone must be a valid IANA name, got: {timezone}"
            )));
        }
        let method = input.method.trim();
        if method.parse::<CalculationMethod>().is_err() {
            return Err(SpiritualError::Validation(format!(
                "unknown method: {method} (accepted: egyptian, isna, mwl, umm_al_qura)"
            )));
        }
        if let Some(latitude) = input.latitude {
            if !latitude.is_finite() || !(-90.0..=90.0).contains(&latitude) {
                return Err(SpiritualError::Validation(
                    "latitude must be in [-90, 90]".to_owned(),
                ));
            }
        }
        if let Some(longitude) = input.longitude {
            if !longitude.is_finite() || !(-180.0..=180.0).contains(&longitude) {
                return Err(SpiritualError::Validation(
                    "longitude must be in [-180, 180]".to_owned(),
                ));
            }
        }
        let city = clean_label(input.city.as_deref(), "city", MAX_NAME_CHARS)?;
        let country = clean_label(input.country.as_deref(), "country", MAX_NAME_CHARS)?;
        store
            .upsert(
                user_id,
                &PrayerSettingsUpdate {
                    city,
                    country,
                    latitude: input.latitude,
                    longitude: input.longitude,
                    timezone: timezone.to_owned(),
                    method: method.to_owned(),
                    location_consent: input.location_consent,
                },
            )
            .await
    }

    /// Reads the persisted Zakat profile (`None` when never saved).
    pub async fn zakat_profile(
        &self,
        user_id: Uuid,
    ) -> Result<Option<ZakatProfile>, SpiritualError> {
        let store = self
            .zakat_profile
            .as_ref()
            .ok_or(SpiritualError::Unavailable("zakat profile"))?;
        store.get(user_id).await
    }

    /// Validates and persists the Zakat profile (positive nisab enforced).
    pub async fn set_zakat_profile(
        &self,
        user_id: Uuid,
        anchor_date: NaiveDate,
        nisab_egp: Decimal,
    ) -> Result<ZakatProfile, SpiritualError> {
        let store = self
            .zakat_profile
            .as_ref()
            .ok_or(SpiritualError::Unavailable("zakat profile"))?;
        if nisab_egp <= Decimal::ZERO {
            return Err(SpiritualError::Validation(
                "nisab_egp must be a positive decimal amount".to_owned(),
            ));
        }
        store.upsert(user_id, anchor_date, nisab_egp).await
    }
    /// Non-judgmental prayer analytics (Doc 02 §6.2-4): weekly consistency
    /// counts plus bedtime (> 01:00) vs missed Fajr rates over `days` ending at
    /// `today`.
    pub async fn prayer_analytics(
        &self,
        user_id: Uuid,
        days: u32,
        today: NaiveDate,
    ) -> Result<PrayerAnalytics, SpiritualError> {
        if days == 0 || days > MAX_ANALYTICS_DAYS {
            return Err(SpiritualError::Validation(format!(
                "days must be between 1 and {MAX_ANALYTICS_DAYS}"
            )));
        }
        let span = i64::from(days - 1);
        let from = today - Duration::days(span);
        let logs = self.prayer_logs.range(user_id, from, today).await?;

        // One state per (date, prayer): the latest log wins so a replayed or
        // corrected entry never inflates the daily heat-strip above five.
        let mut latest_by_prayer: BTreeMap<
            (NaiveDate, lifeos_domain::spiritual_relations::PrayerName),
            lifeos_domain::spiritual_relations::PrayerLogStatus,
        > = BTreeMap::new();
        for log in &logs {
            latest_by_prayer.insert((log.date, log.prayer_name), log.status);
        }
        let mut fajr_by_date: BTreeMap<
            NaiveDate,
            lifeos_domain::spiritual_relations::PrayerLogStatus,
        > = BTreeMap::new();
        let mut performed_by_date: BTreeMap<NaiveDate, usize> = BTreeMap::new();
        let mut missed_by_date: BTreeMap<NaiveDate, usize> = BTreeMap::new();
        for ((date, prayer_name), status) in latest_by_prayer {
            if prayer_name == lifeos_domain::spiritual_relations::PrayerName::Fajr {
                fajr_by_date.insert(date, status);
            }
            if status.is_performed() {
                *performed_by_date.entry(date).or_insert(0) += 1;
            } else {
                *missed_by_date.entry(date).or_insert(0) += 1;
            }
        }

        let mut dates = Vec::with_capacity(days as usize);
        let mut heat_strip = Vec::with_capacity(days as usize);
        for offset in 0..=span {
            let date = from + Duration::days(offset);
            dates.push(date);
            heat_strip.push(DayPrayerCounts {
                date,
                performed: performed_by_date.get(&date).copied().unwrap_or(0),
                missed: missed_by_date.get(&date).copied().unwrap_or(0),
            });
        }

        let window_start = (from - Duration::days(1))
            .and_hms_opt(12, 0, 0)
            .unwrap_or_default()
            .and_utc();
        let window_end = today.and_hms_opt(12, 0, 0).unwrap_or_default().and_utc();
        let samples = self
            .sleep_samples
            .sleep_stage_instants(user_id, window_start, window_end)
            .await?;
        let mut bedtime_by_night: BTreeMap<NaiveDate, (DateTime<Utc>, NaiveTime)> = BTreeMap::new();
        for instant in samples {
            let (night, clock) = bedtime_night(instant);
            bedtime_by_night
                .entry(night)
                .and_modify(|(earliest, _)| {
                    if instant < *earliest {
                        *earliest = instant;
                    }
                })
                .or_insert((instant, clock));
        }
        let bedtimes: BTreeMap<NaiveDate, NaiveTime> = bedtime_by_night
            .into_iter()
            .map(|(night, (_, clock))| (night, clock))
            .collect();
        let observations = pair_observations(&fajr_by_date, &bedtimes, &dates);
        let correlation = correlate_bedtime_with_fajr(&observations);
        Ok(PrayerAnalytics {
            from,
            to: today,
            heat_strip,
            correlation,
            fajr_logged_days: fajr_by_date.len(),
        })
    }

    /// The Doc 02 §6.2-5 Quran/Adhkar micro-habit presets.
    #[must_use]
    pub fn tiny_habits(&self) -> &'static [TinyHabitPreset] {
        &TINY_HABIT_PRESETS
    }

    // ------------------------------------------------------- Relationships

    /// Creates one relationship, encrypting care notes at rest.
    pub async fn create_relationship(
        &self,
        user_id: Uuid,
        input: &NewRelationshipInput,
    ) -> Result<Relationship, SpiritualError> {
        let name = validate_name(&input.name)?;
        let cadence_days = validate_cadence(input.cadence_days)?;
        let notes_encrypted = match input.notes.as_deref().map(str::trim) {
            Some(text) if !text.is_empty() => Some(self.cipher.encrypt(text)?),
            _ => None,
        };
        let record = self
            .relationships
            .create(
                user_id,
                &NewRelationshipRecord {
                    name,
                    ring: input.ring,
                    cadence_days,
                    notes_encrypted,
                    communication_style: normalise_optional(input.communication_style.as_deref()),
                },
            )
            .await?;
        record.into_view(self.cipher.as_ref())
    }

    /// Lists this user's relationships with decrypted care notes.
    pub async fn list_relationships(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<Relationship>, SpiritualError> {
        let records = self.relationships.list(user_id).await?;
        records
            .into_iter()
            .map(|record| record.into_view(self.cipher.as_ref()))
            .collect()
    }

    /// Reads one relationship (tenancy-safe 404).
    pub async fn get_relationship(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
    ) -> Result<Relationship, SpiritualError> {
        let record = self
            .relationships
            .find(user_id, relationship_id)
            .await?
            .ok_or(SpiritualError::NotFound("relationship"))?;
        record.into_view(self.cipher.as_ref())
    }

    /// Applies a partial update; `notes: Some("")` clears stored notes.
    pub async fn update_relationship(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
        input: &UpdateRelationshipInput,
    ) -> Result<Relationship, SpiritualError> {
        let name = match input.name.as_deref() {
            Some(raw) => Some(validate_name(raw)?),
            None => None,
        };
        let cadence_days = match input.cadence_days {
            Some(inner) => Some(validate_cadence(inner)?),
            None => None,
        };
        let notes_encrypted = match input.notes.as_deref() {
            None => None,
            Some(text) => {
                let trimmed = text.trim();
                if trimmed.is_empty() {
                    Some(None)
                } else {
                    Some(Some(self.cipher.encrypt(trimmed)?))
                }
            }
        };
        let communication_style = input
            .communication_style
            .as_deref()
            .map(|raw| normalise_optional(Some(raw)).unwrap_or_default());
        let changes = UpdateRelationshipRecord {
            name,
            ring: input.ring,
            cadence_days,
            notes_encrypted,
            communication_style,
        };
        let record = self
            .relationships
            .update(user_id, relationship_id, &changes)
            .await?
            .ok_or(SpiritualError::NotFound("relationship"))?;
        record.into_view(self.cipher.as_ref())
    }

    /// Deletes one relationship (tenancy-safe 404).
    pub async fn delete_relationship(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
    ) -> Result<(), SpiritualError> {
        let deleted = self.relationships.delete(user_id, relationship_id).await?;
        if deleted {
            Ok(())
        } else {
            Err(SpiritualError::NotFound("relationship"))
        }
    }

    /// The cadence board: every relationship with its computed status at
    /// `now`, breached first then by ring then name.
    pub async fn cadence_board(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<Vec<CadenceEntry>, SpiritualError> {
        let records = self.relationships.list(user_id).await?;
        let mut entries = Vec::with_capacity(records.len());
        for record in records {
            let evaluation = evaluate_cadence(record.cadence_days, record.last_contact_at, now);
            let relationship = record.into_view(self.cipher.as_ref())?;
            entries.push(CadenceEntry {
                relationship,
                status: evaluation.status,
                days_since_contact: evaluation.days_since_contact,
                days_overdue: evaluation.days_overdue,
            });
        }
        entries.sort_by(|left, right| {
            status_rank(left.status)
                .cmp(&status_rank(right.status))
                .then_with(|| {
                    ring_rank(left.relationship.ring).cmp(&ring_rank(right.relationship.ring))
                })
                .then_with(|| left.relationship.name.cmp(&right.relationship.name))
        });
        Ok(entries)
    }

    // -------------------------------------------------------- Interactions

    /// Logs one 1-tap interaction and advances `last_contact_at`. A replayed
    /// `client_event_id` returns the stored row with `persisted = false`.
    pub async fn log_interaction(
        &self,
        user_id: Uuid,
        new: &NewInteraction,
    ) -> Result<InteractionInsertOutcome, SpiritualError> {
        let summary = normalise_optional(new.summary.as_deref());
        if summary
            .as_ref()
            .is_some_and(|text| text.chars().count() > MAX_NOTE_CHARS)
        {
            return Err(SpiritualError::Validation(format!(
                "summary may be at most {MAX_NOTE_CHARS} characters"
            )));
        }
        let client_event_id = match new.client_event_id.as_deref().map(str::trim) {
            Some("") => None,
            Some(text) if text.len() > 128 => {
                return Err(SpiritualError::Validation(
                    "client_event_id may be at most 128 characters".to_owned(),
                ));
            }
            other => other.map(str::to_owned),
        };
        let sanitized = NewInteraction {
            relationship_id: new.relationship_id,
            interaction_type: new.interaction_type,
            occurred_at: new.occurred_at,
            summary,
            client_event_id,
        };
        self.interactions
            .insert_and_touch(user_id, &sanitized)
            .await?
            .ok_or(SpiritualError::NotFound("relationship"))
    }

    /// Lists one relationship's interaction history (tenancy-safe 404).
    pub async fn list_interactions(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
    ) -> Result<Vec<RelationshipInteraction>, SpiritualError> {
        self.relationships
            .find(user_id, relationship_id)
            .await?
            .ok_or(SpiritualError::NotFound("relationship"))?;
        self.interactions.list_for(user_id, relationship_id).await
    }

    // ---------------------------------------------------------- Floor Guard

    /// Daily Floor Guard scan across every user (AC1): pages through guarded
    /// rings, evaluates cadence at `now`, and publishes
    /// `relationship.floor_dipped` once per `ok/due_soon → breached`
    /// transition. Returns the outcome of this pass.
    pub async fn run_daily_floor_check(
        &self,
        now: DateTime<Utc>,
    ) -> Result<FloorCheckOutcome, SpiritualError> {
        let mut outcome = FloorCheckOutcome::default();
        let mut after: Option<(Uuid, Uuid)> = None;
        loop {
            let page = self
                .relationships
                .list_floor_guarded_page(after, FLOOR_SCAN_PAGE_SIZE)
                .await?;
            let Some((last_user, last_record)) =
                page.last().map(|(user_id, record)| (*user_id, record.id))
            else {
                break;
            };
            let page_len = page.len();
            for (user_id, record) in page {
                self.evaluate_guarded(user_id, record, now, &mut outcome)
                    .await;
            }
            if page_len < FLOOR_SCAN_PAGE_SIZE {
                break;
            }
            after = Some((last_user, last_record));
        }
        Ok(outcome)
    }

    /// Manual Floor Guard check for one user's guarded ties only.
    pub async fn run_floor_check_for_user(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<FloorCheckOutcome, SpiritualError> {
        let mut outcome = FloorCheckOutcome::default();
        let records = self.relationships.list(user_id).await?;
        for record in records
            .into_iter()
            .filter(|record| record.ring.is_floor_guarded())
        {
            self.evaluate_guarded(user_id, record, now, &mut outcome)
                .await;
        }
        Ok(outcome)
    }

    /// Read-only Floor Guard snapshot for one user at `now`: breached and
    /// due-soon guarded ties without publishing events or mutating state.
    pub async fn floor_status(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<FloorStatusReport, SpiritualError> {
        let records = self.relationships.list(user_id).await?;
        let mut report = FloorStatusReport {
            generated_at: now,
            guarded_count: 0,
            breached_count: 0,
            due_soon_count: 0,
            ok_count: 0,
            breached: Vec::new(),
            due_soon: Vec::new(),
        };
        for record in records
            .into_iter()
            .filter(|record| record.ring.is_floor_guarded())
        {
            let evaluation = evaluate_cadence(record.cadence_days, record.last_contact_at, now);
            report.guarded_count += 1;
            match evaluation.status {
                FloorStatus::Breached => {
                    report.breached_count += 1;
                    report.breached.push(FloorBreach {
                        relationship_id: record.id,
                        name: record.name,
                        ring: record.ring,
                        cadence_days: record.cadence_days,
                        days_overdue: evaluation.days_overdue,
                        last_contact_at: record.last_contact_at,
                    });
                }
                FloorStatus::DueSoon => {
                    report.due_soon_count += 1;
                    report.due_soon.push(FloorBreach {
                        relationship_id: record.id,
                        name: record.name,
                        ring: record.ring,
                        cadence_days: record.cadence_days,
                        days_overdue: evaluation.days_overdue,
                        last_contact_at: record.last_contact_at,
                    });
                }
                FloorStatus::Ok => report.ok_count += 1,
            }
        }
        report
            .breached
            .sort_by_key(|entry| std::cmp::Reverse(entry.days_overdue));
        report
            .due_soon
            .sort_by_key(|entry| std::cmp::Reverse(entry.days_overdue));
        Ok(report)
    }

    async fn evaluate_guarded(
        &self,
        user_id: Uuid,
        record: RelationshipRecord,
        now: DateTime<Utc>,
        outcome: &mut FloorCheckOutcome,
    ) {
        if !record.ring.is_floor_guarded() {
            return;
        }
        let evaluation = evaluate_cadence(record.cadence_days, record.last_contact_at, now);
        outcome.guarded_checked += 1;
        let newly_dipped = {
            let mut state = self.floor_state.lock().await;
            let previous = state.get(&record.id).copied();
            state.insert(record.id, evaluation.status);
            evaluation.status == FloorStatus::Breached && previous != Some(FloorStatus::Breached)
        };
        if evaluation.status != FloorStatus::Breached {
            return;
        }
        let breach = FloorBreach {
            relationship_id: record.id,
            name: record.name,
            ring: record.ring,
            cadence_days: record.cadence_days,
            days_overdue: evaluation.days_overdue,
            last_contact_at: record.last_contact_at,
        };
        if newly_dipped {
            self.events
                .publish(
                    user_id,
                    SpiritualRelationsEvent::RelationshipFloorDipped {
                        relationship_id: breach.relationship_id,
                        name: breach.name.clone(),
                        ring: breach.ring,
                        cadence_days: breach.cadence_days,
                        days_overdue: breach.days_overdue,
                        last_contact_at: breach.last_contact_at,
                        checked_at: now,
                    },
                )
                .await;
            outcome.dipped.push(breach.clone());
        }
        outcome.breached.push(breach);
    }

    // ---------------------------------------------------------------- Zakat

    /// Zakat Lunar Hawl report over exact decimal liquid assets read from
    /// Module 4 Finance (Doc 03 §4.3-10, Doc 03 line 197).
    pub async fn zakat_hawl(
        &self,
        user_id: Uuid,
        anchor_date: NaiveDate,
        nisab_egp: Decimal,
        today: NaiveDate,
    ) -> Result<ZakatHawlReport, SpiritualError> {
        if nisab_egp <= Decimal::ZERO {
            return Err(SpiritualError::Validation(
                "nisab_egp must be a positive decimal amount".to_owned(),
            ));
        }
        let zakatable = self.zakat_source.zakatable_assets(user_id).await?;
        let net_zakatable = zakatable.net_total();
        let state = hawl_state(anchor_date, today);
        let due = zakat_due(net_zakatable, nisab_egp, state.complete);
        Ok(ZakatHawlReport {
            anchor_date,
            as_of: today,
            completion_date: state.completion_date,
            hawl_complete: state.complete,
            days_remaining: state.days_remaining,
            zakatable,
            net_zakatable,
            nisab_egp,
            zakat_due: due,
            zakat_rate: zakat_rate(),
        })
    }

    /// Zakat Lunar Hawl report resolving missing inputs from the saved
    /// profile: explicit request values win, saved profile fills the rest.
    pub async fn zakat_hawl_resolved(
        &self,
        user_id: Uuid,
        anchor_date: Option<NaiveDate>,
        nisab_egp: Option<Decimal>,
        today: NaiveDate,
    ) -> Result<ZakatHawlReport, SpiritualError> {
        let (anchor_date, nisab_egp) = match (anchor_date, nisab_egp) {
            (Some(anchor), Some(nisab)) => (anchor, nisab),
            (anchor, nisab) => {
                let profile = match &self.zakat_profile {
                    Some(store) => store.get(user_id).await?,
                    None => None,
                };
                let Some(profile) = profile else {
                    return Err(SpiritualError::Validation(
                        "anchor_date and nisab_egp are required when no zakat profile is saved"
                            .to_owned(),
                    ));
                };
                (
                    anchor.unwrap_or(profile.anchor_date),
                    nisab.unwrap_or(profile.nisab_egp),
                )
            }
        };
        self.zakat_hawl(user_id, anchor_date, nisab_egp, today)
            .await
    }
}

fn build_prayer_day(date: NaiveDate, latest: &BTreeMap<PrayerName, PrayerLog>) -> PrayerDayState {
    let mut performed = 0_u8;
    let mut missed = 0_u8;
    let mut prayers = Vec::with_capacity(PrayerName::ALL.len());
    for prayer_name in PrayerName::ALL {
        let log = latest.get(&prayer_name).cloned();
        if let Some(entry) = &log {
            if entry.status.is_performed() {
                performed += 1;
            } else {
                missed += 1;
            }
        }
        prayers.push(PrayerDayEntry { prayer_name, log });
    }
    let pending = u8::try_from(PrayerName::ALL.len())
        .unwrap_or(u8::MAX)
        .saturating_sub(performed.saturating_add(missed));
    PrayerDayState {
        date,
        prayers,
        performed,
        missed,
        pending,
    }
}

fn clean_label(
    raw: Option<&str>,
    field: &str,
    max_chars: usize,
) -> Result<Option<String>, SpiritualError> {
    let Some(text) = raw.map(str::trim).filter(|text| !text.is_empty()) else {
        return Ok(None);
    };
    if text.chars().count() > max_chars {
        return Err(SpiritualError::Validation(format!(
            "{field} may be at most {max_chars} characters"
        )));
    }
    Ok(Some(text.to_owned()))
}

fn status_rank(status: FloorStatus) -> u8 {
    match status {
        FloorStatus::Breached => 0,
        FloorStatus::DueSoon => 1,
        FloorStatus::Ok => 2,
    }
}

fn ring_rank(ring: Ring) -> u8 {
    match ring {
        Ring::Household => 0,
        Ring::CloseKin => 1,
        Ring::ExtendedKin => 2,
        Ring::Mentors => 3,
        Ring::ProfessionalNetwork => 4,
    }
}

fn validate_name(raw: &str) -> Result<String, SpiritualError> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Err(SpiritualError::Validation("name is required".to_owned()));
    }
    if trimmed.chars().count() > MAX_NAME_CHARS {
        return Err(SpiritualError::Validation(format!(
            "name may be at most {MAX_NAME_CHARS} characters"
        )));
    }
    Ok(trimmed.to_owned())
}

fn validate_cadence(cadence: Option<i32>) -> Result<Option<i32>, SpiritualError> {
    match cadence {
        None => Ok(None),
        Some(days) if (1..=3650).contains(&days) => Ok(Some(days)),
        Some(_) => Err(SpiritualError::Validation(
            "cadence_days must be between 1 and 3650".to_owned(),
        )),
    }
}

fn normalise_optional(raw: Option<&str>) -> Option<String> {
    raw.map(str::trim)
        .filter(|text| !text.is_empty())
        .map(str::to_owned)
}
