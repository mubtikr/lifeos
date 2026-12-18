//! Tangible Asset Registry domain (TASK-503A; Doc 03 §4.5, Doc 07 §4.2).
//!
//! Pure, exact-decimal logic: multi-class asset taxonomy, the Egyptian market
//! sanitizer and trimmed band, TCO expense classification, Money-Pit alert,
//! trade-in swap gap and anti-overextension portfolio guardrails. Zero IO.

use std::collections::BTreeSet;
use std::str::FromStr;

use rust_decimal::prelude::ToPrimitive;
use rust_decimal::Decimal;
use serde::{Deserialize, Serialize};
use thiserror::Error;

/// Errors raised by pure asset rules.
#[derive(Debug, Clone, PartialEq, Eq, Error)]
pub enum AssetDomainError {
    /// Input values are malformed or impossible.
    #[error("invalid asset input: {0}")]
    InvalidInput(String),
    /// No listing survived the Egyptian market sanitizer.
    #[error("no valid market listings survived sanitization")]
    NoValidListings,
}

/// Supported asset classes (Doc 03 §4.5).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum AssetClass {
    /// Vehicles: exact make/model/year/trim/engine/gearbox/mileage/condition.
    Vehicle,
    /// Real estate: city, district, area, ownership share, yield.
    RealEstate,
    /// Hardware & productive gear.
    Hardware,
    /// Investments & stores of value (gold, equities, CDs, crypto).
    Investments,
    /// Digital IP / domains / SaaS.
    DigitalIp,
}

impl AssetClass {
    /// Parses a wire value.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        match value.trim().to_ascii_lowercase().as_str() {
            "vehicle" | "vehicles" => Some(Self::Vehicle),
            "real_estate" | "realestate" | "property" => Some(Self::RealEstate),
            "hardware" | "products" => Some(Self::Hardware),
            "investments" | "investment" => Some(Self::Investments),
            "digital_ip" | "digitalip" | "ip" => Some(Self::DigitalIp),
            _ => None,
        }
    }

    /// Canonical wire value.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Vehicle => "vehicle",
            Self::RealEstate => "real_estate",
            Self::Hardware => "hardware",
            Self::Investments => "investments",
            Self::DigitalIp => "digital_ip",
        }
    }

    /// Default liquidity tier for a new asset of this class.
    #[must_use]
    pub const fn default_liquidity_tier(self) -> LiquidityTier {
        match self {
            Self::Vehicle | Self::RealEstate | Self::Hardware => LiquidityTier::IlliquidPhysical,
            Self::Investments | Self::DigitalIp => LiquidityTier::SemiLiquid,
        }
    }

    /// Default behavior used for net-worth allocation.
    #[must_use]
    pub const fn default_behavior(self) -> AssetBehavior {
        match self {
            Self::Vehicle | Self::Hardware => AssetBehavior::Depreciating,
            Self::RealEstate => AssetBehavior::IncomeProducing,
            Self::Investments | Self::DigitalIp => AssetBehavior::Appreciating,
        }
    }
}

/// Liquidity classification (Doc 03 §4.5).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum LiquidityTier {
    /// Cash or same-day money.
    LiquidCash,
    /// Marketable but not instant.
    SemiLiquid,
    /// Physical / illiquid.
    IlliquidPhysical,
}

impl LiquidityTier {
    /// Parses a wire value.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        match value.trim().to_ascii_lowercase().as_str() {
            "liquid_cash" | "liquid" => Some(Self::LiquidCash),
            "semi_liquid" | "semiliquid" => Some(Self::SemiLiquid),
            "illiquid_physical" | "illiquid" => Some(Self::IlliquidPhysical),
            _ => None,
        }
    }

    /// Canonical wire value.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::LiquidCash => "liquid_cash",
            Self::SemiLiquid => "semi_liquid",
            Self::IlliquidPhysical => "illiquid_physical",
        }
    }
}

/// Economic behavior of the asset (Doc 03 §4.5).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum AssetBehavior {
    /// Expected to gain value over time.
    Appreciating,
    /// Produces income (rent, yield, distributions).
    IncomeProducing,
    /// Loses value over time; subject to the single-asset cap.
    Depreciating,
}

impl AssetBehavior {
    /// Parses a wire value.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        match value.trim().to_ascii_lowercase().as_str() {
            "appreciating" => Some(Self::Appreciating),
            "income_producing" | "income" => Some(Self::IncomeProducing),
            "depreciating" => Some(Self::Depreciating),
            _ => None,
        }
    }

    /// Canonical wire value.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Appreciating => "appreciating",
            Self::IncomeProducing => "income_producing",
            Self::Depreciating => "depreciating",
        }
    }

    /// Whether this asset is depreciating and capped by guardrails.
    #[must_use]
    pub const fn is_depreciating(self) -> bool {
        matches!(self, Self::Depreciating)
    }
}

/// TCO expense taxonomy (Doc 03 §4.5).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum AssetExpenseType {
    /// Fuel / petrol / EV charging.
    Fuel,
    /// Oil and filter changes.
    OilChange,
    /// Spare parts.
    SpareParts,
    /// Mechanic repairs / diagnostics / bodywork.
    MechanicRepair,
    /// Car wash / detailing.
    CarWash,
    /// Tires.
    Tires,
    /// Licensing, registration, insurance renewals.
    Licensing,
    /// Apartment HOA / maintenance / building fees.
    HoaMaintenance,
    /// Property tax.
    PropertyTax,
    /// Any other linked asset expense.
    Other,
}

impl AssetExpenseType {
    /// Parses a wire value.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        match value.trim().to_ascii_lowercase().as_str() {
            "fuel" | "petrol" => Some(Self::Fuel),
            "oil_change" => Some(Self::OilChange),
            "spare_parts" => Some(Self::SpareParts),
            "mechanic_repair" | "repair" | "repairs" => Some(Self::MechanicRepair),
            "car_wash" => Some(Self::CarWash),
            "tires" | "tyres" => Some(Self::Tires),
            "licensing" => Some(Self::Licensing),
            "hoa_maintenance" | "hoa" => Some(Self::HoaMaintenance),
            "property_tax" => Some(Self::PropertyTax),
            "other" => Some(Self::Other),
            _ => None,
        }
    }

    /// Canonical wire value.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Fuel => "fuel",
            Self::OilChange => "oil_change",
            Self::SpareParts => "spare_parts",
            Self::MechanicRepair => "mechanic_repair",
            Self::CarWash => "car_wash",
            Self::Tires => "tires",
            Self::Licensing => "licensing",
            Self::HoaMaintenance => "hoa_maintenance",
            Self::PropertyTax => "property_tax",
            Self::Other => "other",
        }
    }

    /// Whether the expense counts toward the Money-Pit trailing repair total.
    #[must_use]
    pub const fn counts_as_repair(self) -> bool {
        matches!(self, Self::MechanicRepair | Self::SpareParts | Self::Tires)
    }
}

/// One raw marketplace / classifieds listing before sanitization.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct MarketListing {
    /// Listing title / description text.
    pub title: String,
    /// Optional longer body text.
    #[serde(default)]
    pub description: String,
    /// Raw price in EGP (or asset currency).
    pub raw_price: Decimal,
    /// Clickable source listing URL.
    #[serde(default)]
    pub url: Option<String>,
    /// Marketplace name (e.g. `dubizzle`, `facebook_marketplace`).
    #[serde(default)]
    pub source: Option<String>,
}

impl MarketListing {
    /// Creates a listing with title, raw price and optional URL.
    #[must_use]
    pub fn new(title: impl Into<String>, raw_price: Decimal, url: Option<String>) -> Self {
        Self {
            title: title.into(),
            description: String::new(),
            raw_price,
            url,
            source: None,
        }
    }
}

/// Sanitized fair-market band (Doc 07 §4.2 Fixture 25).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct MarketBand {
    /// Low end of the accepted band.
    pub low: Decimal,
    /// Trimmed median of accepted listings.
    pub median: Decimal,
    /// High end of the accepted band.
    pub high: Decimal,
    /// Number of accepted listings in the band.
    pub sample_count: usize,
    /// Number of listings filtered out as junk.
    pub rejected_count: usize,
    /// Clickable URLs of accepted listings.
    pub source_urls: Vec<String>,
}

/// Egyptian Arabic normalisation for keyword matching.
fn normalize_text(input: &str) -> String {
    input
        .to_lowercase()
        .replace(['أ', 'إ', 'آ'], "ا")
        .replace('ى', "ي")
        .replace('ؤ', "و")
        .replace('ئ', "ي")
        .replace('ة', "ه")
        .chars()
        .filter(|ch| !matches!(ch, '\u{064B}'..='\u{0652}' | '\u{0640}'))
        .collect()
}

const JUNK_KEYWORDS: [&str; 16] = [
    "مقدم",
    "قسط",
    "تقسيط",
    "اقساط",
    "ايجار",
    "للايجار",
    "rent",
    "rental",
    "lease",
    "down payment",
    "downpayment",
    "installment",
    "installments",
    "for rent",
    "ايجار شهري",
    "تمويل",
];

/// True when a listing is an installment, down-payment or rental ad.
#[must_use]
pub fn is_installment_or_junk(listing: &MarketListing) -> bool {
    let text = normalize_text(&format!("{} {}", listing.title, listing.description));
    JUNK_KEYWORDS.iter().any(|keyword| text.contains(keyword))
}

/// True when the raw price is a known dummy/placeholder number.
#[must_use]
pub fn is_dummy_price(price: Decimal) -> bool {
    price <= Decimal::ONE || price == Decimal::from(123_456) || price == Decimal::from(1_234_567)
}

/// Filters junk listings and computes a 10% trimmed Low/Median/High band.
///
/// # Errors
///
/// [`AssetDomainError::NoValidListings`] when every listing is filtered out.
pub fn sanitize_market_listings(
    listings: &[MarketListing],
) -> Result<MarketBand, AssetDomainError> {
    let total = listings.len();
    let mut accepted: Vec<&MarketListing> = listings
        .iter()
        .filter(|listing| !is_installment_or_junk(listing) && !is_dummy_price(listing.raw_price))
        .collect();
    if accepted.is_empty() {
        return Err(AssetDomainError::NoValidListings);
    }
    accepted.sort_by_key(|listing| listing.raw_price);
    let accepted_count = accepted.len();
    let trim = (accepted_count * 10) / 100;
    let trimmed: &[&MarketListing] = if accepted_count > trim * 2 {
        &accepted[trim..accepted_count - trim]
    } else {
        &accepted[..]
    };
    let count = trimmed.len();
    let low = trimmed[0].raw_price;
    let high = trimmed[count - 1].raw_price;
    let median = if count % 2 == 1 {
        trimmed[count / 2].raw_price
    } else {
        (trimmed[count / 2 - 1].raw_price + trimmed[count / 2].raw_price) / Decimal::from(2)
    };
    let mut sources = BTreeSet::new();
    for listing in trimmed {
        if let Some(url) = listing.url.as_deref().map(str::trim) {
            if !url.is_empty() {
                sources.insert(url.to_owned());
            }
        }
    }
    Ok(MarketBand {
        low,
        median,
        high,
        sample_count: accepted_count,
        rejected_count: total - accepted_count,
        source_urls: sources.into_iter().collect(),
    })
}

/// Classifies a transaction merchant/note into an asset TCO expense type.
///
/// Recognises Egyptian fuel stations (Wataniya, ChillOut, Mobil, Total,
/// Emarat Misr), mechanics, spare parts, licensing, HOA fees and property tax.
#[must_use]
#[allow(clippy::too_many_lines)]
pub fn classify_asset_expense(merchant_or_note: &str) -> Option<AssetExpenseType> {
    let text = normalize_text(merchant_or_note);
    if text.trim().is_empty() {
        return None;
    }
    let matches_any = |keywords: &[&str]| keywords.iter().any(|keyword| text.contains(keyword));
    if matches_any(&[
        "wataniya",
        "الوطنيه",
        "chillout",
        "chill out",
        "تشيل اوت",
        "تشيل أوت",
        "mobil",
        "موبيل",
        "total",
        "توتال",
        "emarat misr",
        "امارات مصر",
        "بنزين",
        "وقود",
        "fuel",
        "petrol",
        "charging",
    ]) {
        return Some(AssetExpenseType::Fuel);
    }
    if matches_any(&[
        "oil change",
        "تغيير زيت",
        "زيت محرك",
        "motor oil",
        "engine oil",
        "فلتر زيت",
        "oil",
    ]) {
        return Some(AssetExpenseType::OilChange);
    }
    if matches_any(&["tires", "tyres", "كاوتش", "اطارات", "إطارات"]) {
        return Some(AssetExpenseType::Tires);
    }
    if matches_any(&["car wash", "carwash", "غسيل", "مغسله", "detailing", "تلميع"]) {
        return Some(AssetExpenseType::CarWash);
    }
    if matches_any(&["spare parts", "قطع غيار", "spare parts store"]) {
        return Some(AssetExpenseType::SpareParts);
    }
    if matches_any(&[
        "mechanic",
        "ميكانيكي",
        "ورشه",
        "صيانه سياره",
        "صيانة سيارة",
        "سمكري",
        "عفشه",
        "عفشة",
        "كهربائي سيارات",
        "repair",
        "diagnostic",
    ]) {
        return Some(AssetExpenseType::MechanicRepair);
    }
    if matches_any(&[
        "license",
        "licensing",
        "رخصه",
        "رخصة",
        "ترخيص",
        "تجديد رخصة",
        "insur",
        "تامين",
        "تأمين",
    ]) {
        return Some(AssetExpenseType::Licensing);
    }
    if matches_any(&[
        "property tax",
        "ضريبه عقاريه",
        "ضريبة عقارية",
        "عقاريه",
        "عقارية",
    ]) {
        return Some(AssetExpenseType::PropertyTax);
    }
    if matches_any(&[
        "hoa",
        "اتحاد شاغلين",
        "جمعيه",
        "جمعية",
        "صيانه عقار",
        "صيانة عقار",
        "maintenance fee",
        "building fee",
        "هاوس",
    ]) {
        return Some(AssetExpenseType::HoaMaintenance);
    }
    None
}

/// Money-Pit alert result.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct MoneyPitAlert {
    /// True when trailing 12-month repairs exceed the configured threshold.
    pub flagged: bool,
    /// Trailing 12-month repair total.
    pub trailing_12m_repairs: Decimal,
    /// Current live market value (median).
    pub live_market_value: Decimal,
    /// Repair total as a percentage of live value (0 when value is zero).
    pub repair_ratio_pct: Decimal,
    /// Configured threshold percentage (default 20%).
    pub threshold_pct: Decimal,
}

/// Evaluates the Money-Pit alert: trailing 12-month repairs exceeding 20% of
/// current live value.
#[must_use]
pub fn money_pit_alert(
    trailing_12m_repairs: Decimal,
    live_market_value: Decimal,
    threshold_pct: Decimal,
) -> MoneyPitAlert {
    let ratio = if live_market_value > Decimal::ZERO {
        (trailing_12m_repairs / live_market_value) * Decimal::from(100)
    } else {
        Decimal::ZERO
    };
    let flagged = live_market_value > Decimal::ZERO
        && trailing_12m_repairs > live_market_value * threshold_pct / Decimal::from(100);
    MoneyPitAlert {
        flagged,
        trailing_12m_repairs,
        live_market_value,
        repair_ratio_pct: ratio.round_dp(2),
        threshold_pct,
    }
}

/// Trade-in / swap cash gap (Doc 03 §4.5).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct TradeInGap {
    /// Target asset live median price.
    pub target_median_price: Decimal,
    /// Current owned asset live median resale value.
    pub current_resale_value: Decimal,
    /// Price difference before the registration/transfer buffer.
    pub gap_before_buffer: Decimal,
    /// Registration/inspection/transfer buffer amount.
    pub buffer_amount: Decimal,
    /// Net cash gap the user must bridge.
    pub net_cash_gap: Decimal,
    /// Buffer percentage applied (default 6%).
    pub buffer_pct: Decimal,
}

/// Computes the net cash gap for an upgrade/trade-in.
///
/// `Net Cash Gap = max(Target - Current, 0) * (1 + buffer_pct / 100)`.
#[must_use]
pub fn trade_in_swap_gap(
    target_median_price: Decimal,
    current_resale_value: Decimal,
    buffer_pct: Decimal,
) -> TradeInGap {
    let gap_before_buffer = (target_median_price - current_resale_value).max(Decimal::ZERO);
    let buffer_amount = (gap_before_buffer * buffer_pct / Decimal::from(100)).round_dp(2);
    let net_cash_gap = (gap_before_buffer + buffer_amount).round_dp(2);
    TradeInGap {
        target_median_price,
        current_resale_value,
        gap_before_buffer,
        buffer_amount,
        net_cash_gap,
        buffer_pct,
    }
}

/// Inputs for the pure anti-overextension guardrail engine.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct GuardrailInput {
    /// Total net worth across cash, accounts and assets.
    pub net_worth: Decimal,
    /// Liquid cash available after the purchase.
    pub liquid_cash: Decimal,
    /// Monthly essential living expenses.
    pub monthly_essential_expenses: Decimal,
    /// Target asset live median price.
    pub target_price: Decimal,
    /// Current owned asset live resale value (zero when not trading in).
    pub current_resale_value: Decimal,
    /// Reliable monthly income.
    pub monthly_income: Decimal,
    /// Estimated new monthly operating cost (fuel+insurance+maintenance+installment).
    pub new_monthly_operating_cost: Decimal,
    /// Emergency cash floor in months (default 6).
    pub emergency_months: u32,
    /// Max share of net worth in one depreciating asset (25–30%, default 30).
    pub max_single_depreciating_share_pct: Decimal,
    /// Max monthly TCO burden as % of income (default 15).
    pub max_monthly_tco_burden_pct: Decimal,
    /// Registration/inspection/transfer buffer (default 6).
    pub transfer_buffer_pct: Decimal,
    /// Optional monthly savings used to project the safe-to-buy date.
    pub monthly_savings: Option<Decimal>,
}

impl Default for GuardrailInput {
    fn default() -> Self {
        Self {
            net_worth: Decimal::ZERO,
            liquid_cash: Decimal::ZERO,
            monthly_essential_expenses: Decimal::ZERO,
            target_price: Decimal::ZERO,
            current_resale_value: Decimal::ZERO,
            monthly_income: Decimal::ZERO,
            new_monthly_operating_cost: Decimal::ZERO,
            emergency_months: 6,
            max_single_depreciating_share_pct: Decimal::from(30),
            max_monthly_tco_burden_pct: Decimal::from(15),
            transfer_buffer_pct: Decimal::from(6),
            monthly_savings: None,
        }
    }
}

/// Chief-of-Staff guardrail verdict.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "SCREAMING_SNAKE_CASE")]
pub enum GuardrailVerdict {
    /// All guardrails pass; the purchase is safe.
    Ready,
    /// At least one guardrail is breached; purchase is blocked.
    BlockedOverextended,
}

impl GuardrailVerdict {
    /// Wire string used by `asset_goals.safe_to_buy_verdict`.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Ready => "READY",
            Self::BlockedOverextended => "BLOCKED_OVEREXTENDED",
        }
    }

    /// Parses a stored verdict.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        match value.trim().to_ascii_uppercase().as_str() {
            "READY" => Some(Self::Ready),
            "BLOCKED_OVEREXTENDED" => Some(Self::BlockedOverextended),
            _ => None,
        }
    }
}

/// Full guardrail report persisted in `asset_goals.guardrail_report`.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct GuardrailReport {
    /// Final verdict.
    pub verdict: GuardrailVerdict,
    /// Emergency cash floor (`monthly essentials * emergency months`).
    pub emergency_cash_floor: Decimal,
    /// Net cash gap after trade-in plus buffer.
    pub trade_in_gap: TradeInGap,
    /// Liquid cash remaining after the purchase.
    pub post_purchase_liquid_cash: Decimal,
    /// Whether post-purchase liquid cash meets the emergency floor.
    pub cash_floor_ok: bool,
    /// Maximum allowed value for one depreciating asset.
    pub max_single_asset_value: Decimal,
    /// Target price as a percentage of net worth.
    pub single_asset_share_pct: Decimal,
    /// Whether the target stays within the max single-asset cap.
    pub asset_cap_ok: bool,
    /// Monthly operating cost as a percentage of income.
    pub income_burden_pct: Decimal,
    /// Whether the new monthly TCO stays within the income cap.
    pub income_burden_ok: bool,
    /// Exact net worth needed for the target to fit the cap.
    pub safe_to_buy_net_worth: Decimal,
    /// Exact liquid cash needed to cover the floor and net cash gap.
    pub safe_to_buy_liquid_cash: Decimal,
    /// Exact monthly income needed for the TCO burden cap.
    pub safe_to_buy_monthly_income: Decimal,
    /// Projected months to reach all safe-to-buy targets at current savings.
    pub months_to_safe_to_buy: Option<u32>,
    /// Machine-readable breached guardrail codes.
    pub reasons: Vec<String>,
}

/// Evaluates the anti-overextension guardrails using exact decimals.
///
/// # Errors
///
/// [`AssetDomainError::InvalidInput`] for invalid percentages or negative values.
#[allow(clippy::too_many_lines)]
pub fn evaluate_guardrails(input: &GuardrailInput) -> Result<GuardrailReport, AssetDomainError> {
    if input.max_single_depreciating_share_pct <= Decimal::ZERO
        || input.max_single_depreciating_share_pct > Decimal::from(100)
    {
        return Err(AssetDomainError::InvalidInput(
            "max_single_depreciating_share_pct must be in (0, 100]".to_owned(),
        ));
    }
    if input.max_monthly_tco_burden_pct <= Decimal::ZERO
        || input.max_monthly_tco_burden_pct > Decimal::from(100)
    {
        return Err(AssetDomainError::InvalidInput(
            "max_monthly_tco_burden_pct must be in (0, 100]".to_owned(),
        ));
    }
    if input.transfer_buffer_pct < Decimal::ZERO {
        return Err(AssetDomainError::InvalidInput(
            "transfer_buffer_pct cannot be negative".to_owned(),
        ));
    }
    if input.net_worth < Decimal::ZERO
        || input.liquid_cash < Decimal::ZERO
        || input.target_price < Decimal::ZERO
        || input.current_resale_value < Decimal::ZERO
        || input.monthly_essential_expenses < Decimal::ZERO
        || input.monthly_income < Decimal::ZERO
        || input.new_monthly_operating_cost < Decimal::ZERO
    {
        return Err(AssetDomainError::InvalidInput(
            "monetary guardrail inputs cannot be negative".to_owned(),
        ));
    }
    if input.emergency_months == 0 {
        return Err(AssetDomainError::InvalidInput(
            "emergency_months must be at least 1".to_owned(),
        ));
    }

    let emergency_cash_floor =
        (input.monthly_essential_expenses * Decimal::from(input.emergency_months)).round_dp(2);
    let trade_in_gap = trade_in_swap_gap(
        input.target_price,
        input.current_resale_value,
        input.transfer_buffer_pct,
    );
    let post_purchase_liquid_cash = (input.liquid_cash - trade_in_gap.net_cash_gap).round_dp(2);
    let cash_floor_ok = post_purchase_liquid_cash >= emergency_cash_floor;

    let max_single_asset_value = if input.net_worth > Decimal::ZERO {
        (input.net_worth * input.max_single_depreciating_share_pct / Decimal::from(100)).round_dp(2)
    } else {
        Decimal::ZERO
    };
    let single_asset_share_pct = if input.net_worth > Decimal::ZERO {
        (input.target_price / input.net_worth * Decimal::from(100)).round_dp(2)
    } else if input.target_price > Decimal::ZERO {
        Decimal::from(100)
    } else {
        Decimal::ZERO
    };
    let asset_cap_ok = input.target_price <= max_single_asset_value;

    let income_burden_pct = if input.monthly_income > Decimal::ZERO {
        (input.new_monthly_operating_cost / input.monthly_income * Decimal::from(100)).round_dp(2)
    } else if input.new_monthly_operating_cost > Decimal::ZERO {
        Decimal::from(100)
    } else {
        Decimal::ZERO
    };
    let income_burden_ok = if input.monthly_income > Decimal::ZERO {
        input.new_monthly_operating_cost
            <= input.monthly_income * input.max_monthly_tco_burden_pct / Decimal::from(100)
    } else {
        input.new_monthly_operating_cost == Decimal::ZERO
    };

    let safe_to_buy_net_worth = (input.target_price * Decimal::from(100)
        / input.max_single_depreciating_share_pct)
        .round_dp(2);
    let safe_to_buy_liquid_cash = (emergency_cash_floor + trade_in_gap.net_cash_gap).round_dp(2);
    let safe_to_buy_monthly_income = (input.new_monthly_operating_cost * Decimal::from(100)
        / input.max_monthly_tco_burden_pct)
        .round_dp(2);

    let mut reasons = Vec::new();
    if !cash_floor_ok {
        reasons.push("emergency_cash_floor_breached".to_owned());
    }
    if !asset_cap_ok {
        reasons.push("single_asset_cap_breached".to_owned());
    }
    if !income_burden_ok {
        reasons.push("income_tco_burden_breached".to_owned());
    }
    let verdict = if reasons.is_empty() {
        GuardrailVerdict::Ready
    } else {
        GuardrailVerdict::BlockedOverextended
    };

    let months_to_safe_to_buy = input.monthly_savings.and_then(|savings| {
        if savings <= Decimal::ZERO {
            return None;
        }
        let net_shortfall = (safe_to_buy_net_worth - input.net_worth).max(Decimal::ZERO);
        let liquid_shortfall = (safe_to_buy_liquid_cash - input.liquid_cash).max(Decimal::ZERO);
        let income_shortfall =
            (safe_to_buy_monthly_income - input.monthly_income).max(Decimal::ZERO);
        let needed = net_shortfall.max(liquid_shortfall);
        let months = if needed > Decimal::ZERO {
            (needed / savings).ceil().to_u32().unwrap_or(0)
        } else if income_shortfall > Decimal::ZERO {
            u32::MAX
        } else {
            0
        };
        Some(months)
    });

    Ok(GuardrailReport {
        verdict,
        emergency_cash_floor,
        trade_in_gap,
        post_purchase_liquid_cash,
        cash_floor_ok,
        max_single_asset_value,
        single_asset_share_pct,
        asset_cap_ok,
        income_burden_pct,
        income_burden_ok,
        safe_to_buy_net_worth,
        safe_to_buy_liquid_cash,
        safe_to_buy_monthly_income,
        months_to_safe_to_buy,
        reasons,
    })
}

/// Parses a decimal fixture string.
#[must_use]
pub fn parse_decimal(value: &str) -> Option<Decimal> {
    Decimal::from_str(value.trim().replace(',', "").as_str()).ok()
}

#[cfg(test)]
#[allow(
    clippy::expect_used,
    clippy::unwrap_used,
    clippy::panic,
    clippy::too_many_lines
)]
mod tests {
    use super::*;

    fn decimal(value: &str) -> Decimal {
        parse_decimal(value).expect("fixture decimal")
    }

    #[test]
    fn fixture_23_rejects_down_payment_and_installment_ads() {
        let listing = MarketListing::new(
            "سبرانزا A113 موديل 2012 مقدم 65,000 وقسط شهري",
            decimal("65000"),
            Some("https://dubizzle.com.eg/listing/123".to_owned()),
        );
        assert!(is_installment_or_junk(&listing));
        assert_eq!(
            sanitize_market_listings(&[listing]),
            Err(AssetDomainError::NoValidListings)
        );
    }

    #[test]
    fn fixture_24_rejects_dummy_prices() {
        for price in ["1", "123456"] {
            let listing = MarketListing::new(
                "Speranza A113 2012 فابريكا",
                decimal(price),
                Some(format!("https://dubizzle.com.eg/listing/{price}")),
            );
            assert!(is_dummy_price(listing.raw_price));
            assert_eq!(
                sanitize_market_listings(&[listing]),
                Err(AssetDomainError::NoValidListings)
            );
        }
    }

    #[test]
    fn fixture_25_accepts_cash_band_245_265_290() {
        let listings: Vec<MarketListing> = [
            ("245000", "https://example.test/1"),
            ("260000", "https://example.test/2"),
            ("265000", "https://example.test/3"),
            ("275000", "https://example.test/4"),
            ("290000", "https://example.test/5"),
        ]
        .into_iter()
        .map(|(price, url)| {
            MarketListing::new(
                "Speranza A113 2012 فابريكا كاش",
                decimal(price),
                Some(url.to_owned()),
            )
        })
        .collect();
        let band = sanitize_market_listings(&listings).expect("band");
        assert_eq!(band.low, decimal("245000"));
        assert_eq!(band.median, decimal("265000"));
        assert_eq!(band.high, decimal("290000"));
        assert_eq!(band.sample_count, 5);
        assert_eq!(band.rejected_count, 0);
        assert_eq!(band.source_urls.len(), 5);
    }

    #[test]
    fn sanitizer_trims_outliers_and_mixed_junk() {
        let mut listings = vec![
            MarketListing::new("A113 2012", decimal("1"), None),
            MarketListing::new("A113 2012 مقدم 20,000", decimal("240000"), None),
        ];
        for price in [
            "100000", "245000", "250000", "255000", "260000", "265000", "270000", "275000",
            "280000", "900000",
        ] {
            listings.push(MarketListing::new(
                "A113 2012 cash",
                decimal(price),
                Some(format!("https://example.test/{price}")),
            ));
        }
        let band = sanitize_market_listings(&listings).expect("band");
        assert_eq!(band.rejected_count, 2);
        assert_eq!(band.sample_count, 10);
        assert_eq!(band.low, decimal("245000"));
        assert_eq!(band.high, decimal("280000"));
    }

    #[test]
    fn fixture_26_blocks_overextended_car_and_computes_safe_targets() {
        let report = evaluate_guardrails(&GuardrailInput {
            net_worth: decimal("600000"),
            liquid_cash: decimal("350000"),
            monthly_essential_expenses: decimal("20000"),
            target_price: decimal("450000"),
            current_resale_value: decimal("260000"),
            monthly_income: decimal("60000"),
            new_monthly_operating_cost: decimal("4000"),
            ..GuardrailInput::default()
        })
        .expect("report");
        assert_eq!(report.verdict, GuardrailVerdict::BlockedOverextended);
        assert_eq!(report.verdict.as_str(), "BLOCKED_OVEREXTENDED");
        assert_eq!(report.emergency_cash_floor, decimal("120000"));
        assert_eq!(report.trade_in_gap.net_cash_gap, decimal("201400"));
        assert_eq!(report.max_single_asset_value, decimal("180000"));
        assert!(!report.asset_cap_ok);
        assert!(report.cash_floor_ok);
        assert!(report.income_burden_ok);
        assert_eq!(report.safe_to_buy_net_worth, decimal("1500000"));
        assert_eq!(report.safe_to_buy_liquid_cash, decimal("321400"));
        assert_eq!(report.reasons, vec!["single_asset_cap_breached".to_owned()]);
    }

    #[test]
    fn ready_guardrails_pass_and_project_safe_to_buy_date() {
        let report = evaluate_guardrails(&GuardrailInput {
            net_worth: decimal("2000000"),
            liquid_cash: decimal("400000"),
            monthly_essential_expenses: decimal("20000"),
            target_price: decimal("450000"),
            current_resale_value: decimal("260000"),
            monthly_income: decimal("100000"),
            new_monthly_operating_cost: decimal("5000"),
            monthly_savings: Some(decimal("10000")),
            ..GuardrailInput::default()
        })
        .expect("report");
        assert_eq!(report.verdict, GuardrailVerdict::Ready);
        assert_eq!(report.safe_to_buy_net_worth, decimal("1500000"));
        assert_eq!(report.months_to_safe_to_buy, Some(0));
        assert_eq!(report.reasons.len(), 0);
    }

    #[test]
    fn cash_floor_and_income_caps_detect_breaches() {
        let report = evaluate_guardrails(&GuardrailInput {
            net_worth: decimal("1000000"),
            liquid_cash: decimal("100000"),
            monthly_essential_expenses: decimal("20000"),
            target_price: decimal("450000"),
            current_resale_value: Decimal::ZERO,
            monthly_income: decimal("10000"),
            new_monthly_operating_cost: decimal("3000"),
            ..GuardrailInput::default()
        })
        .expect("report");
        assert_eq!(report.verdict, GuardrailVerdict::BlockedOverextended);
        assert!(report
            .reasons
            .contains(&"emergency_cash_floor_breached".to_owned()));
        assert!(report
            .reasons
            .contains(&"income_tco_burden_breached".to_owned()));
        assert!(report
            .reasons
            .contains(&"single_asset_cap_breached".to_owned()));
    }

    #[test]
    fn trade_in_gap_applies_six_percent_buffer() {
        let gap = trade_in_swap_gap(decimal("450000"), decimal("260000"), decimal("6"));
        assert_eq!(gap.gap_before_buffer, decimal("190000"));
        assert_eq!(gap.buffer_amount, decimal("11400"));
        assert_eq!(gap.net_cash_gap, decimal("201400"));
        let no_gap = trade_in_swap_gap(decimal("200000"), decimal("260000"), decimal("6"));
        assert_eq!(no_gap.net_cash_gap, Decimal::ZERO);
    }

    #[test]
    fn money_pit_triggers_above_20_percent_of_live_value() {
        let alert = money_pit_alert(decimal("95000"), decimal("450000"), decimal("20"));
        assert!(alert.flagged);
        assert_eq!(alert.repair_ratio_pct, decimal("21.11"));
        let ok = money_pit_alert(decimal("90000"), decimal("450000"), decimal("20"));
        assert!(!ok.flagged);
    }

    #[test]
    fn classifies_egyptian_fuel_stations_mechanics_and_hoa() {
        assert_eq!(
            classify_asset_expense("Wataniya Petroleum - بنزين 92"),
            Some(AssetExpenseType::Fuel)
        );
        assert_eq!(
            classify_asset_expense("ChillOut station"),
            Some(AssetExpenseType::Fuel)
        );
        assert_eq!(
            classify_asset_expense("Mobil station"),
            Some(AssetExpenseType::Fuel)
        );
        assert_eq!(
            classify_asset_expense("Total energies"),
            Some(AssetExpenseType::Fuel)
        );
        assert_eq!(
            classify_asset_expense("Emarat Misr"),
            Some(AssetExpenseType::Fuel)
        );
        assert_eq!(
            classify_asset_expense("ميكانيكي سيارات"),
            Some(AssetExpenseType::MechanicRepair)
        );
        assert_eq!(
            classify_asset_expense("اتحاد شاغلين العمارة"),
            Some(AssetExpenseType::HoaMaintenance)
        );
        assert_eq!(
            classify_asset_expense("تغيير زيت محرك"),
            Some(AssetExpenseType::OilChange)
        );
        assert_eq!(classify_asset_expense("قهوة"), None);
        assert!(AssetExpenseType::MechanicRepair.counts_as_repair());
        assert!(!AssetExpenseType::Fuel.counts_as_repair());
    }

    #[test]
    fn asset_class_defaults_cover_all_five_classes() {
        for raw in [
            "vehicle",
            "real_estate",
            "hardware",
            "investments",
            "digital_ip",
        ] {
            let class = AssetClass::parse(raw).expect("known class");
            assert_eq!(class.as_str(), raw);
            assert!(LiquidityTier::parse(class.default_liquidity_tier().as_str()).is_some());
            assert!(AssetBehavior::parse(class.default_behavior().as_str()).is_some());
        }
        assert_eq!(
            AssetClass::Vehicle.default_behavior(),
            AssetBehavior::Depreciating
        );
        assert_eq!(
            AssetClass::Investments.default_behavior(),
            AssetBehavior::Appreciating
        );
    }
}
