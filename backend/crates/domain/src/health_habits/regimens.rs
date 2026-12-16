//! Medication, supplement and lab vocabulary (TASK-304A, Doc 03 §3.4,
//! Doc 07 §2): urgency tiers, timing anchors, food rules, log statuses and
//! normalized active-ingredient tags. Zero IO (Doc 06 §2.2).

use std::collections::BTreeSet;

use chrono::{DateTime, NaiveDate, NaiveTime, TimeZone, Utc};
use chrono_tz::Tz;
use rust_decimal::Decimal;
use uuid::Uuid;

/// Mandatory educational non-diagnostic disclaimer shown on every timing and
/// interaction alert (Doc 03 §3.4-8).
pub const EDUCATIONAL_DISCLAIMER: &str =
    "Educational safety check based on standard guidelines — always confirm dosing changes with your doctor or pharmacist.";

/// Refill threshold default when the regimen omits it (Doc 03 §3.4-7).
pub const DEFAULT_REFILL_THRESHOLD_DAYS: i16 = 7;

/// Normalized ingredient tag for Levothyroxine / T4.
pub const INGREDIENT_LEVOTHYROXINE: &str = "levothyroxine";
/// Normalized ingredient tag for calcium.
pub const INGREDIENT_CALCIUM: &str = "calcium";
/// Normalized ingredient tag for iron.
pub const INGREDIENT_IRON: &str = "iron";
/// Normalized ingredient tag for magnesium.
pub const INGREDIENT_MAGNESIUM: &str = "magnesium";
/// Normalized ingredient tag for zinc.
pub const INGREDIENT_ZINC: &str = "zinc";
/// Normalized ingredient tag for Omega-3.
pub const INGREDIENT_OMEGA_3: &str = "omega_3";
/// Normalized ingredient tag for vitamin D.
pub const INGREDIENT_VITAMIN_D: &str = "vitamin_d";
/// Normalized ingredient tag for caffeine.
pub const INGREDIENT_CAFFEINE: &str = "caffeine";

/// The four urgency tiers (Doc 03 §3.4-6).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum RegimenType {
    /// Prescription-critical, e.g. Levothyroxine / T4 (Tier 3 missed-dose alerts).
    PrescriptionCritical,
    /// Daily supplement, e.g. multivitamins, Omega-3, Vitamin D3, Magnesium.
    DailySupplement,
    /// Temporary course with automatic start/end dates (e.g. 7-day antibiotic).
    TemporaryCourse,
    /// As-needed PRN; logged on demand without nagging reminders.
    AsNeededPrn,
}

impl RegimenType {
    /// Every accepted tier, in documentation order.
    pub const ALL: [Self; 4] = [
        Self::PrescriptionCritical,
        Self::DailySupplement,
        Self::TemporaryCourse,
        Self::AsNeededPrn,
    ];

    /// Stable wire / database spelling (matches the SQL CHECK vocabulary).
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::PrescriptionCritical => "prescription_critical",
            Self::DailySupplement => "daily_supplement",
            Self::TemporaryCourse => "temporary_course",
            Self::AsNeededPrn => "as_needed_prn",
        }
    }

    /// Parses a wire / database spelling.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        let needle = raw.trim().to_ascii_lowercase();
        Self::ALL
            .into_iter()
            .find(|variant| variant.as_str() == needle)
    }
}

/// Timing anchors (Doc 03 §3.4-7) plus the Ramadan fasting template anchors
/// (Doc 03 §3.4-12).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum TimingAnchor {
    /// Upon waking, fasted.
    UponWakingFasted,
    /// After Fajr.
    AfterFajr,
    /// With breakfast.
    WithBreakfast,
    /// With the main meal (lunch).
    WithMainMeal,
    /// After Maghrib.
    AfterMaghrib,
    /// Before sleep.
    BeforeSleep,
    /// A fixed clock time chosen by the user.
    FixedTime,
    /// Ramadan template: fasted before Suhoor (Doc 03 §3.4-12).
    PreSuhoorFasted,
    /// Ramadan template: 3–4h after Iftar (post-Iftar / bedtime).
    PostIftarBedtime,
}

impl TimingAnchor {
    /// Every accepted anchor.
    pub const ALL: [Self; 9] = [
        Self::UponWakingFasted,
        Self::AfterFajr,
        Self::WithBreakfast,
        Self::WithMainMeal,
        Self::AfterMaghrib,
        Self::BeforeSleep,
        Self::FixedTime,
        Self::PreSuhoorFasted,
        Self::PostIftarBedtime,
    ];

    /// Stable wire / database spelling.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::UponWakingFasted => "upon_waking_fasted",
            Self::AfterFajr => "after_fajr",
            Self::WithBreakfast => "with_breakfast",
            Self::WithMainMeal => "with_main_meal",
            Self::AfterMaghrib => "after_maghrib",
            Self::BeforeSleep => "before_sleep",
            Self::FixedTime => "fixed_time",
            Self::PreSuhoorFasted => "pre_suhoor_fasted",
            Self::PostIftarBedtime => "post_iftar_bedtime",
        }
    }

    /// Parses a wire / database spelling.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        let needle = raw.trim().to_ascii_lowercase();
        Self::ALL
            .into_iter()
            .find(|variant| variant.as_str() == needle)
    }

    /// True for anchors that assume daytime eating and therefore cannot fire
    /// during a Ramadan fast (Doc 03 §3.4-12).
    #[must_use]
    pub const fn is_daytime(self) -> bool {
        matches!(
            self,
            Self::UponWakingFasted
                | Self::AfterFajr
                | Self::WithBreakfast
                | Self::WithMainMeal
                | Self::AfterMaghrib
        )
    }

    /// Nominal minute-of-day (UTC) used for deterministic conflict math when
    /// no explicit scheduled instant is supplied. `fixed_time` has none.
    #[must_use]
    pub const fn nominal_minute_of_day(self) -> Option<u32> {
        match self {
            Self::PreSuhoorFasted => Some(4 * 60),
            Self::UponWakingFasted | Self::AfterFajr => Some(7 * 60),
            Self::WithBreakfast => Some(8 * 60),
            Self::WithMainMeal => Some(13 * 60),
            Self::AfterMaghrib => Some(19 * 60),
            Self::BeforeSleep | Self::PostIftarBedtime => Some(22 * 60),
            Self::FixedTime => None,
        }
    }

    /// Resolves the nominal scheduled instant for `date` (UTC) when the anchor
    /// carries one.
    #[must_use]
    pub fn nominal_instant(self, date: NaiveDate) -> Option<DateTime<Utc>> {
        let minute = self.nominal_minute_of_day()?;
        let naive = date.and_hms_opt(minute / 60, minute % 60, 0)?;
        Some(naive.and_utc())
    }

    /// Resolves the nominal instant for `date` interpreted in the user's IANA
    /// timezone (falls back to UTC for unknown zones).
    #[must_use]
    pub fn nominal_instant_in_timezone(
        self,
        date: NaiveDate,
        timezone: &str,
    ) -> Option<DateTime<Utc>> {
        let minute = self.nominal_minute_of_day()?;
        zoned_instant(date, minute, timezone)
    }
}

/// Food rules (Doc 03 §3.4-7; matches the SQL CHECK vocabulary).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum FoodRule {
    /// Empty stomach.
    EmptyStomach,
    /// With a meal.
    WithMeal,
    /// With a fatty meal (fat-soluble vitamins, Omega-3).
    WithFattyMeal,
    /// Any food timing.
    Any,
}

impl FoodRule {
    /// Every accepted food rule.
    pub const ALL: [Self; 4] = [
        Self::EmptyStomach,
        Self::WithMeal,
        Self::WithFattyMeal,
        Self::Any,
    ];

    /// Stable wire / database spelling.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::EmptyStomach => "empty_stomach",
            Self::WithMeal => "with_meal",
            Self::WithFattyMeal => "with_fatty_meal",
            Self::Any => "any",
        }
    }

    /// Parses a wire / database spelling.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        let needle = raw.trim().to_ascii_lowercase();
        Self::ALL
            .into_iter()
            .find(|variant| variant.as_str() == needle)
    }
}

/// Regimen log outcome (Doc 07 §2 `regimen_logs.status` CHECK vocabulary).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum RegimenLogStatus {
    /// Taken on time.
    Taken,
    /// Skipped intentionally.
    Skipped,
    /// Taken late (outside the scheduled window).
    Late,
    /// Missed (no log in the window).
    Missed,
}

impl RegimenLogStatus {
    /// Every accepted log status.
    pub const ALL: [Self; 4] = [Self::Taken, Self::Skipped, Self::Late, Self::Missed];

    /// Stable wire / database spelling.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Taken => "taken",
            Self::Skipped => "skipped",
            Self::Late => "late",
            Self::Missed => "missed",
        }
    }

    /// Parses a wire / database spelling.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        let needle = raw.trim().to_ascii_lowercase();
        Self::ALL
            .into_iter()
            .find(|variant| variant.as_str() == needle)
    }
}

/// One `health_regimens` row (Doc 07 §2).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Regimen {
    /// Primary key.
    pub id: Uuid,
    /// Human label, e.g. "Levothyroxine 50mcg".
    pub name: String,
    /// Urgency tier.
    pub regimen_type: RegimenType,
    /// Normalized active-ingredient tags.
    pub active_ingredients: Vec<String>,
    /// Dose amount (`NUMERIC(10,3)`).
    pub dosage_amount: Option<Decimal>,
    /// Dose unit, e.g. "mcg".
    pub dosage_unit: Option<String>,
    /// When the dose is anchored.
    pub timing_anchor: Option<TimingAnchor>,
    /// Food rule.
    pub food_rule: Option<FoodRule>,
    /// Fasted buffer length in minutes (30–60, default 45).
    pub fasted_buffer_min: Option<i16>,
    /// Strict brand-consistency note flag.
    pub brand_consistency_required: bool,
    /// Remaining pills (`SMALLINT`).
    pub pills_remaining: Option<i16>,
    /// Pack size.
    pub pack_size: Option<i16>,
    /// Refill threshold in days (default 7).
    pub refill_threshold_days: Option<i16>,
    /// Estimated pack cost in EGP (`NUMERIC(18,4)`).
    pub estimated_pack_cost_egp: Option<Decimal>,
    /// Optional Module 1 category tag.
    pub primary_category_id: Option<Uuid>,
    /// Inactive regimens never enter the timing guard.
    pub active: bool,
    /// Creation instant (used by the missed-dose scan to avoid pre-creation days).
    pub created_at: DateTime<Utc>,
}

impl Regimen {
    /// True when the regimen carries a given normalized ingredient.
    #[must_use]
    pub fn has_ingredient(&self, ingredient: &str) -> bool {
        self.active_ingredients.iter().any(|tag| tag == ingredient)
    }
}

/// One `regimen_logs` row (Doc 07 §2).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RegimenLog {
    /// Primary key.
    pub id: Uuid,
    /// Owning regimen.
    pub regimen_id: Uuid,
    /// Scheduled dose instant.
    pub scheduled_for: DateTime<Utc>,
    /// Actual intake instant.
    pub taken_at: Option<DateTime<Utc>>,
    /// Logged outcome.
    pub status: RegimenLogStatus,
    /// True when the engine shifted this slot after a conflict.
    pub shifted_by_conflict: bool,
    /// Free-form notes.
    pub notes: Option<String>,
    /// Producer-generated idempotency key.
    pub client_event_id: String,
}

/// One `health_lab_results` row (Doc 07 §2).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LabResult {
    /// Primary key.
    pub id: Uuid,
    /// Panel name, e.g. "Thyroid Panel".
    pub panel_name: Option<String>,
    /// Biomarker key, e.g. `tsh`, `free_t4`, `vitamin_d`.
    pub biomarker_key: String,
    /// Measured value (`NUMERIC(12,4)`).
    pub value: Option<Decimal>,
    /// Unit label.
    pub unit: Option<String>,
    /// Lower reference bound.
    pub ref_low: Option<Decimal>,
    /// Upper reference bound.
    pub ref_high: Option<Decimal>,
    /// When the sample was tested.
    pub tested_at: Option<DateTime<Utc>>,
    /// Next test due date (feeds AI Calendar Supervisor later, Doc 03 §3.4-15).
    pub next_due_date: Option<NaiveDate>,
    /// Clinician notes.
    pub notes: Option<String>,
}

/// Normalizes one ingredient tag: lower-case, trims, collapses spaces and
/// hyphens into underscores so `"Vitamin D"`, `"vitamin-d"` and `"vitamin_d"`
/// are one tag (Doc 03 §3.4-7).
#[must_use]
pub fn normalize_ingredient(raw: &str) -> Option<String> {
    let mut out = String::new();
    let mut previous_underscore = false;
    for character in raw.trim().chars() {
        if character.is_ascii_alphanumeric() {
            out.push(character.to_ascii_lowercase());
            previous_underscore = false;
        } else if matches!(character, '-' | '_' | ' ') && !out.is_empty() && !previous_underscore {
            out.push('_');
            previous_underscore = true;
        }
    }
    while out.ends_with('_') {
        out.pop();
    }
    (!out.is_empty()).then_some(out)
}

/// Normalizes and deduplicates ingredient tags deterministically.
#[must_use]
pub fn normalize_ingredients<'a>(ingredients: impl IntoIterator<Item = &'a str>) -> Vec<String> {
    let set: BTreeSet<String> = ingredients
        .into_iter()
        .filter_map(normalize_ingredient)
        .collect();
    set.into_iter().collect()
}

/// Validates the fields the use case rejects (name, fasted buffer range).
pub fn validate_regimen(
    name: &str,
    fasted_buffer_min: Option<i16>,
    dosage_amount: Option<Decimal>,
) -> Result<String, String> {
    let trimmed = name.trim();
    if trimmed.is_empty() {
        return Err("name is required".to_owned());
    }
    if let Some(buffer) = fasted_buffer_min {
        if !(30..=60).contains(&buffer) {
            return Err("fasted_buffer_min must be between 30 and 60 minutes".to_owned());
        }
    }
    if dosage_amount.is_some_and(|amount| amount < Decimal::ZERO) {
        return Err("dosage_amount cannot be negative".to_owned());
    }
    Ok(trimmed.to_owned())
}

/// Parses an IANA timezone name, falling back to UTC when unknown.
#[must_use]
pub fn resolve_timezone(raw: &str) -> Tz {
    raw.trim().parse::<Tz>().unwrap_or(Tz::UTC)
}

/// Converts a local calendar date + minute-of-day in `timezone` to a UTC
/// instant. Ambiguous DST instants resolve to the earliest occurrence.
#[must_use]
pub fn zoned_instant(date: NaiveDate, minute_of_day: u32, timezone: &str) -> Option<DateTime<Utc>> {
    let naive = date.and_hms_opt(minute_of_day / 60, minute_of_day % 60, 0)?;
    let tz = resolve_timezone(timezone);
    Some(
        tz.from_local_datetime(&naive)
            .earliest()
            .map_or_else(|| naive.and_utc(), |local| local.with_timezone(&Utc)),
    )
}

/// UTC bounds `[start, end)` of the local calendar day `date` in `timezone`.
#[must_use]
pub fn local_day_bounds(date: NaiveDate, timezone: &str) -> (DateTime<Utc>, DateTime<Utc>) {
    let tz = resolve_timezone(timezone);
    let start_naive = date.and_time(NaiveTime::MIN);
    let end_date = date.succ_opt().unwrap_or(date);
    let end_naive = end_date.and_time(NaiveTime::MIN);
    let start = tz
        .from_local_datetime(&start_naive)
        .earliest()
        .map_or_else(|| start_naive.and_utc(), |local| local.with_timezone(&Utc));
    let end = tz
        .from_local_datetime(&end_naive)
        .earliest()
        .map_or_else(|| end_naive.and_utc(), |local| local.with_timezone(&Utc));
    (start, end)
}

/// Local calendar date of `instant` in `timezone`.
#[must_use]
pub fn local_date(instant: DateTime<Utc>, timezone: &str) -> NaiveDate {
    instant
        .with_timezone(&resolve_timezone(timezone))
        .date_naive()
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::{
        normalize_ingredient, normalize_ingredients, validate_regimen, FoodRule, RegimenLogStatus,
        RegimenType, TimingAnchor, EDUCATIONAL_DISCLAIMER,
    };
    use rust_decimal::Decimal;

    #[test]
    fn regimen_type_round_trips_sql_check_vocabulary() {
        for variant in RegimenType::ALL {
            assert_eq!(RegimenType::parse(variant.as_str()), Some(variant));
        }
        assert_eq!(RegimenType::parse("nope"), None);
        assert_eq!(
            RegimenType::PrescriptionCritical.as_str(),
            "prescription_critical"
        );
    }

    #[test]
    fn food_rule_round_trips_sql_check_vocabulary() {
        for variant in FoodRule::ALL {
            assert_eq!(FoodRule::parse(variant.as_str()), Some(variant));
        }
        assert_eq!(
            FoodRule::parse("with_fatty_meal"),
            Some(FoodRule::WithFattyMeal)
        );
        assert_eq!(FoodRule::parse("nope"), None);
    }

    #[test]
    fn log_status_round_trips_sql_check_vocabulary() {
        for variant in RegimenLogStatus::ALL {
            assert_eq!(RegimenLogStatus::parse(variant.as_str()), Some(variant));
        }
        assert_eq!(
            RegimenLogStatus::parse("skipped"),
            Some(RegimenLogStatus::Skipped)
        );
    }

    #[test]
    fn timing_anchor_round_trips_and_marks_daytime_anchors() {
        for variant in TimingAnchor::ALL {
            assert_eq!(TimingAnchor::parse(variant.as_str()), Some(variant));
        }
        assert!(TimingAnchor::WithBreakfast.is_daytime());
        assert!(!TimingAnchor::PreSuhoorFasted.is_daytime());
        assert!(!TimingAnchor::PostIftarBedtime.is_daytime());
        assert_eq!(TimingAnchor::FixedTime.nominal_minute_of_day(), None);
    }

    #[test]
    fn ingredients_normalize_and_deduplicate() {
        assert_eq!(
            normalize_ingredient(" Vitamin-D "),
            Some("vitamin_d".to_owned())
        );
        assert_eq!(
            normalize_ingredient("Vitamin D"),
            Some("vitamin_d".to_owned())
        );
        assert_eq!(normalize_ingredient("   "), None);
        let tags = normalize_ingredients(["Calcium", "calcium", "OMEGA-3", "vitamin d"]);
        assert_eq!(tags, vec!["calcium", "omega_3", "vitamin_d"]);
    }

    #[test]
    fn disclaimer_constant_matches_doc_03_wording() {
        assert_eq!(
            EDUCATIONAL_DISCLAIMER,
            "Educational safety check based on standard guidelines — always confirm dosing changes with your doctor or pharmacist."
        );
    }

    #[test]
    fn regimen_validation_rejects_blank_names_and_out_of_range_buffers() {
        assert!(validate_regimen("  ", None, None).is_err());
        assert!(validate_regimen("T4", Some(29), None).is_err());
        assert!(validate_regimen("T4", Some(61), None).is_err());
        assert!(validate_regimen("T4", Some(45), Some(Decimal::new(-1, 0))).is_err());
        assert_eq!(
            validate_regimen("  T4  ", Some(45), Some(Decimal::new(50, 0))).unwrap(),
            "T4"
        );
    }
}
