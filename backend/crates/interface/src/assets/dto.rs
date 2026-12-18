//! Wire DTOs for the tangible asset registry (TASK-503A; utoipa `ToSchema`).

use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::assets::ports::{
    AssetGoalRecord, AssetRecord, MaintenanceDue, MaintenanceSchedule,
};
use lifeos_application::assets::{
    AssetOverview, AssetView, AutoLinkResult, GuardrailResult, NetWorthAllocation, ValuationOutcome,
};
use lifeos_domain::assets::{
    money_pit_alert, AssetBehavior, AssetClass, AssetExpenseType, LiquidityTier, MarketBand,
    MarketListing, MoneyPitAlert,
};
use rust_decimal::Decimal;
use serde::{Deserialize, Deserializer, Serialize};
use serde_json::Value;
use utoipa::ToSchema;
use uuid::Uuid;

const DEFAULT_MONEY_PIT_THRESHOLD: i64 = 20;

fn decimal_from_value(value: &Value) -> Option<Decimal> {
    match value {
        Value::String(text) => text.trim().replace(',', "").parse::<Decimal>().ok(),
        Value::Number(number) => number.to_string().parse::<Decimal>().ok(),
        _ => None,
    }
}

/// Deserializes a required decimal from either a JSON string or number.
pub fn de_decimal<'de, D>(deserializer: D) -> Result<Decimal, D::Error>
where
    D: Deserializer<'de>,
{
    let value = Value::deserialize(deserializer)?;
    decimal_from_value(&value).ok_or_else(|| serde::de::Error::custom("invalid decimal value"))
}

/// Deserializes an optional decimal from either a JSON string or number.
pub fn de_opt_decimal<'de, D>(deserializer: D) -> Result<Option<Decimal>, D::Error>
where
    D: Deserializer<'de>,
{
    let value = Option::<Value>::deserialize(deserializer)?;
    match value {
        None | Some(Value::Null) => Ok(None),
        Some(value) => decimal_from_value(&value)
            .map(Some)
            .ok_or_else(|| serde::de::Error::custom("invalid decimal value")),
    }
}

/// One raw listing supplied to the sanitizer/preview endpoint.
#[derive(Debug, Clone, Deserialize, ToSchema)]
pub struct MarketListingDto {
    /// Listing title.
    pub title: String,
    /// Listing description (often carries "مقدم/قسط" junk markers).
    #[serde(default)]
    pub description: String,
    /// Raw price as string or number.
    #[serde(deserialize_with = "de_decimal")]
    #[schema(value_type = String)]
    pub raw_price: Decimal,
    /// Clickable source URL.
    #[serde(default)]
    pub url: Option<String>,
    /// Source label (dubizzle, facebook marketplace, ...).
    #[serde(default)]
    pub source: Option<String>,
}

impl MarketListingDto {
    /// Converts into the pure domain listing value.
    #[must_use]
    pub fn into_domain(self) -> MarketListing {
        MarketListing {
            title: self.title,
            description: self.description,
            raw_price: self.raw_price,
            url: self.url,
            source: self.source,
        }
    }
}

/// Market band returned by the sanitizer/provider.
#[derive(Debug, Clone, Serialize, Deserialize, ToSchema)]
pub struct ValuationBandDto {
    /// Low edge of the trimmed band.
    pub low: String,
    /// Median of the trimmed band.
    pub median: String,
    /// High edge of the trimmed band.
    pub high: String,
    /// Accepted listing count.
    pub sample_count: usize,
    /// Rejected (junk/dummy) listing count.
    pub rejected_count: usize,
    /// Clickable source URLs of accepted listings.
    pub source_urls: Vec<String>,
}

impl ValuationBandDto {
    /// Maps a domain band.
    #[must_use]
    pub fn from_band(band: &MarketBand) -> Self {
        Self {
            low: band.low.to_string(),
            median: band.median.to_string(),
            high: band.high.to_string(),
            sample_count: band.sample_count,
            rejected_count: band.rejected_count,
            source_urls: band.source_urls.clone(),
        }
    }
}

/// Money-Pit alert payload.
#[derive(Debug, Clone, Serialize, Deserialize, ToSchema)]
pub struct MoneyPitDto {
    /// True when repairs exceed the threshold.
    pub flagged: bool,
    /// Trailing 12-month repair total.
    pub trailing_12m_repairs: String,
    /// Current live market value.
    pub live_market_value: String,
    /// Repair ratio percentage of live value.
    pub repair_ratio_pct: String,
    /// Configured threshold percentage.
    pub threshold_pct: String,
}

impl MoneyPitDto {
    /// Maps a domain alert.
    #[must_use]
    pub fn from_alert(alert: &MoneyPitAlert) -> Self {
        Self {
            flagged: alert.flagged,
            trailing_12m_repairs: alert.trailing_12m_repairs.to_string(),
            live_market_value: alert.live_market_value.to_string(),
            repair_ratio_pct: alert.repair_ratio_pct.to_string(),
            threshold_pct: alert.threshold_pct.to_string(),
        }
    }
}

/// One preventive maintenance schedule.
#[derive(Debug, Clone, Serialize, Deserialize, ToSchema)]
pub struct MaintenanceDto {
    /// Schedule id.
    pub id: Uuid,
    /// Owning asset id.
    pub asset_id: Uuid,
    /// Task name.
    pub task_name: String,
    /// Distance interval in km.
    pub interval_km: Option<i32>,
    /// Time interval in days.
    pub interval_days: Option<i32>,
    /// Next due date.
    pub next_due_date: Option<NaiveDate>,
}

impl MaintenanceDto {
    /// Maps a schedule record.
    #[must_use]
    pub fn from_schedule(schedule: &MaintenanceSchedule) -> Self {
        Self {
            id: schedule.id,
            asset_id: schedule.asset_id,
            task_name: schedule.task_name.clone(),
            interval_km: schedule.interval_km,
            interval_days: schedule.interval_days,
            next_due_date: schedule.next_due_date,
        }
    }
}

/// Maintenance schedule joined with its asset label.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct MaintenanceDueDto {
    /// Schedule row.
    pub schedule: MaintenanceDto,
    /// Asset display label.
    pub asset_label: String,
    /// Due date.
    pub due_date: Option<NaiveDate>,
}

impl MaintenanceDueDto {
    /// Maps a due schedule.
    #[must_use]
    pub fn from_due(item: &MaintenanceDue) -> Self {
        Self {
            schedule: MaintenanceDto::from_schedule(&item.schedule),
            asset_label: item.asset_label.clone(),
            due_date: item.due_date,
        }
    }
}

/// One registered tangible asset.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct AssetDto {
    /// Asset id.
    pub id: Uuid,
    /// Asset class (`vehicle`, `real_estate`, `hardware`, `investments`, `digital_ip`).
    pub asset_class: String,
    /// Make / issuer / brand.
    pub make: Option<String>,
    /// Model / instrument / title.
    pub model: Option<String>,
    /// Model year.
    pub year: Option<i16>,
    /// Class-specific metadata (trim, mileage, city, area_sqm, gold grams/karat, ...).
    #[schema(value_type = Object)]
    pub metadata: Value,
    /// Purchase price in EGP.
    pub purchase_price: Option<String>,
    /// Liquidity tier.
    pub liquidity_tier: String,
    /// Economic behavior.
    pub asset_behavior: String,
    /// Live fair-market low.
    pub market_value_low: Option<String>,
    /// Live fair-market median.
    pub market_value_median: Option<String>,
    /// Live fair-market high.
    pub market_value_high: Option<String>,
    /// Last valuation instant.
    pub last_valued_at: Option<DateTime<Utc>>,
    /// Current monthly TCO.
    pub monthly_tco: String,
    /// Trailing 12-month repair total.
    pub trailing_12m_repairs: String,
    /// Clickable source URLs of the latest valuation.
    pub source_urls: Vec<String>,
    /// Next preventive maintenance schedule.
    pub next_maintenance: Option<MaintenanceDto>,
    /// Money-Pit alert.
    pub money_pit: MoneyPitDto,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
}

impl AssetDto {
    /// Maps an asset record, computing its Money-Pit alert with the default 20% threshold.
    #[must_use]
    pub fn from_record(record: &AssetRecord) -> Self {
        let alert = money_pit_alert(
            record.trailing_12m_repairs,
            record.current_value(),
            Decimal::from(DEFAULT_MONEY_PIT_THRESHOLD),
        );
        Self {
            id: record.id,
            asset_class: record.asset_class.as_str().to_owned(),
            make: record.make.clone(),
            model: record.model.clone(),
            year: record.year,
            metadata: record.metadata.clone(),
            purchase_price: record.purchase_price.map(|value| value.to_string()),
            liquidity_tier: record.liquidity_tier.as_str().to_owned(),
            asset_behavior: record.asset_behavior.as_str().to_owned(),
            market_value_low: record.market_value_low.map(|value| value.to_string()),
            market_value_median: record.market_value_median.map(|value| value.to_string()),
            market_value_high: record.market_value_high.map(|value| value.to_string()),
            last_valued_at: record.last_valued_at,
            monthly_tco: record.monthly_tco.to_string(),
            trailing_12m_repairs: record.trailing_12m_repairs.to_string(),
            source_urls: record.source_urls.clone(),
            next_maintenance: record
                .next_maintenance
                .as_ref()
                .map(MaintenanceDto::from_schedule),
            money_pit: MoneyPitDto::from_alert(&alert),
            created_at: record.created_at,
            updated_at: record.updated_at,
        }
    }

    /// Maps an overview view (uses the service-computed alert).
    #[must_use]
    pub fn from_view(view: &AssetView) -> Self {
        let mut dto = Self::from_record(&view.asset);
        dto.money_pit = MoneyPitDto::from_alert(&view.money_pit);
        dto
    }
}

/// Net-worth allocation ring slices.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct NetWorthAllocationDto {
    /// Cash + bank + wallet balances.
    pub liquid_cash: String,
    /// Protected business runway.
    pub business_runway: String,
    /// Appreciating + income-producing assets.
    pub appreciating_assets: String,
    /// Depreciating assets.
    pub depreciating_assets: String,
    /// Total net worth.
    pub total_net_worth: String,
}

impl NetWorthAllocationDto {
    /// Maps allocation math.
    #[must_use]
    pub fn from_allocation(allocation: &NetWorthAllocation) -> Self {
        Self {
            liquid_cash: allocation.liquid_cash.to_string(),
            business_runway: allocation.business_runway.to_string(),
            appreciating_assets: allocation.appreciating_assets.to_string(),
            depreciating_assets: allocation.depreciating_assets.to_string(),
            total_net_worth: allocation.total_net_worth.to_string(),
        }
    }
}

/// Trade-in swap gap breakdown.
#[derive(Debug, Clone, Serialize, Deserialize, ToSchema)]
pub struct TradeInGapDto {
    /// Target median price.
    pub target_median_price: String,
    /// Current asset resale value.
    pub current_resale_value: String,
    /// Raw gap before buffer.
    pub gap_before_buffer: String,
    /// 6% transfer/registration buffer.
    pub buffer_amount: String,
    /// Net cash gap including buffer.
    pub net_cash_gap: String,
    /// Buffer percentage used.
    pub buffer_pct: String,
}

/// Evaluated anti-overextension guardrail report.
#[derive(Debug, Clone, Serialize, Deserialize, ToSchema)]
pub struct GuardrailReportDto {
    /// `READY` or `BLOCKED_OVEREXTENDED`.
    pub verdict: String,
    /// 6-month emergency cash floor.
    pub emergency_cash_floor: String,
    /// Max single depreciating asset value allowed.
    pub max_single_asset_value: String,
    /// Target as a share of net worth.
    pub single_asset_share_pct: String,
    /// Net-worth cap check.
    pub asset_cap_ok: bool,
    /// Emergency cash floor check.
    pub cash_floor_ok: bool,
    /// Monthly TCO income burden check.
    pub income_burden_ok: bool,
    /// Monthly TCO as % of income.
    pub income_burden_pct: String,
    /// Liquid cash after the purchase gap.
    pub post_purchase_liquid_cash: String,
    /// Net worth required to be READY.
    pub safe_to_buy_net_worth: String,
    /// Liquid cash required to be READY.
    pub safe_to_buy_liquid_cash: String,
    /// Monthly income required to be READY.
    pub safe_to_buy_monthly_income: String,
    /// Projected months until safe-to-buy.
    pub months_to_safe_to_buy: Option<u32>,
    /// ISO date when safe-to-buy is reached.
    pub safe_to_buy_date: Option<String>,
    /// Machine-readable breach reason codes.
    pub reasons: Vec<String>,
    /// Trade-in swap gap breakdown.
    pub trade_in_gap: TradeInGapDto,
}

/// One acquisition goal with persisted guardrail report.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct AssetGoalDto {
    /// Goal id.
    pub id: Uuid,
    /// Target title.
    pub target_title: String,
    /// Trade-in asset id.
    pub trade_in_asset_id: Option<Uuid>,
    /// Target median price.
    pub target_median_price: Option<String>,
    /// `READY` or `BLOCKED_OVEREXTENDED`.
    pub safe_to_buy_verdict: Option<String>,
    /// Structured guardrail report.
    pub guardrail_report: Option<GuardrailReportDto>,
    /// ISO safe-to-buy date when projected.
    pub safe_to_buy_date: Option<String>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
}

impl AssetGoalDto {
    /// Maps a persisted acquisition goal.
    #[must_use]
    pub fn from_record(record: &AssetGoalRecord) -> Self {
        let report = record
            .guardrail_report
            .as_ref()
            .and_then(|value| serde_json::from_value::<GuardrailReportDto>(value.clone()).ok());
        let safe_to_buy_date = report
            .as_ref()
            .and_then(|report| report.safe_to_buy_date.clone());
        Self {
            id: record.id,
            target_title: record.target_title.clone(),
            trade_in_asset_id: record.trade_in_asset_id,
            target_median_price: record.target_median_price.map(|value| value.to_string()),
            safe_to_buy_verdict: record.safe_to_buy_verdict.clone(),
            guardrail_report: report,
            safe_to_buy_date,
            created_at: record.created_at,
            updated_at: record.updated_at,
        }
    }
}

/// Overview payload for the Assets & Net Worth UI.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct AssetOverviewDto {
    /// Allocation ring slices.
    pub allocation: NetWorthAllocationDto,
    /// Registered assets.
    pub assets: Vec<AssetDto>,
    /// Acquisition goals.
    pub goals: Vec<AssetGoalDto>,
    /// Upcoming maintenance schedules.
    pub maintenance: Vec<MaintenanceDueDto>,
}

impl AssetOverviewDto {
    /// Maps the service overview.
    #[must_use]
    pub fn from_overview(overview: &AssetOverview) -> Self {
        Self {
            allocation: NetWorthAllocationDto::from_allocation(&overview.allocation),
            assets: overview.assets.iter().map(AssetDto::from_view).collect(),
            goals: overview
                .goals
                .iter()
                .map(AssetGoalDto::from_record)
                .collect(),
            maintenance: overview
                .maintenance
                .iter()
                .map(MaintenanceDueDto::from_due)
                .collect(),
        }
    }
}

/// `POST /api/v1/assets` body.
#[derive(Debug, Clone, Deserialize, ToSchema)]
pub struct CreateAssetRequest {
    /// Asset class (`vehicle`, `real_estate`, `hardware`, `investments`, `digital_ip`).
    pub asset_class: String,
    /// Make / issuer / brand.
    #[serde(default)]
    pub make: Option<String>,
    /// Model / instrument / title.
    #[serde(default)]
    pub model: Option<String>,
    /// Model year.
    #[serde(default)]
    pub year: Option<i16>,
    /// Class-specific metadata.
    #[serde(default)]
    #[schema(value_type = Object)]
    pub metadata: Value,
    /// Purchase price in EGP.
    #[serde(default, deserialize_with = "de_opt_decimal")]
    #[schema(value_type = Option<String>)]
    pub purchase_price: Option<Decimal>,
    /// Optional liquidity override.
    #[serde(default)]
    pub liquidity_tier: Option<String>,
    /// Optional behavior override.
    #[serde(default)]
    pub asset_behavior: Option<String>,
    /// Optional caller-supplied raw listings for immediate valuation.
    #[serde(default)]
    pub initial_market_listings: Option<Vec<MarketListingDto>>,
}

/// `POST /api/v1/assets/{id}/revalue` response.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct RevalueResponseDto {
    /// Updated asset.
    pub asset: AssetDto,
    /// Sanitized market band.
    pub band: ValuationBandDto,
    /// True when served from the 30-day cache.
    pub from_cache: bool,
}

impl RevalueResponseDto {
    /// Maps a valuation outcome; caller guarantees the asset exists.
    #[must_use]
    pub fn from_outcome(outcome: &ValuationOutcome) -> Option<Self> {
        outcome.asset.as_ref().map(|asset| Self {
            asset: AssetDto::from_record(asset),
            band: ValuationBandDto::from_band(&outcome.band),
            from_cache: outcome.from_cache,
        })
    }
}

/// `POST /api/v1/assets/{id}/auto-link` response.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct AutoLinkResponseDto {
    /// Linked transaction ids.
    pub linked_transaction_ids: Vec<Uuid>,
    /// Skipped candidates.
    pub skipped_count: usize,
}

impl AutoLinkResponseDto {
    /// Maps an auto-link result.
    #[must_use]
    pub fn from_result(result: &AutoLinkResult) -> Self {
        Self {
            linked_transaction_ids: result.linked_transaction_ids.clone(),
            skipped_count: result.skipped_count,
        }
    }
}

/// `POST /api/v1/assets/{id}/expenses/link` body.
#[derive(Debug, Clone, Deserialize, ToSchema)]
pub struct LinkExpenseRequest {
    /// Transaction to link.
    pub transaction_id: Uuid,
    /// Optional explicit expense type; auto-classified when omitted.
    #[serde(default)]
    pub expense_type: Option<String>,
}

/// Response after explicitly linking a transaction.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct LinkExpenseResponseDto {
    /// Linked transaction id.
    pub transaction_id: Uuid,
    /// Persisted expense type.
    pub expense_type: String,
}

impl LinkExpenseResponseDto {
    /// Maps the classified type.
    #[must_use]
    pub fn new(transaction_id: Uuid, expense_type: AssetExpenseType) -> Self {
        Self {
            transaction_id,
            expense_type: expense_type.as_str().to_owned(),
        }
    }
}

/// `POST /api/v1/assets/{id}/maintenance` body.
#[derive(Debug, Clone, Deserialize, ToSchema)]
pub struct CreateMaintenanceRequest {
    /// Task name (oil change, license renewal, ...).
    pub task_name: String,
    /// Distance interval in km.
    #[serde(default)]
    pub interval_km: Option<i32>,
    /// Time interval in days.
    #[serde(default)]
    pub interval_days: Option<i32>,
    /// Explicit next due date.
    #[serde(default)]
    pub next_due_date: Option<NaiveDate>,
}

/// `POST /api/v1/assets/maintenance/sync` response.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct MaintenanceSyncResponseDto {
    /// Due schedules inspected.
    pub due_count: usize,
    /// New calendar proposals created.
    pub created_count: usize,
}

/// `POST /api/v1/assets/valuation/preview` body.
#[derive(Debug, Clone, Deserialize, ToSchema)]
pub struct PreviewValuationRequest {
    /// Raw listings to sanitize.
    pub listings: Vec<MarketListingDto>,
}

/// `POST /api/v1/assets/guardrails/evaluate` body.
#[derive(Debug, Clone, Deserialize, ToSchema)]
pub struct GuardrailEvaluateRequest {
    /// Total net worth in EGP.
    #[serde(deserialize_with = "de_decimal")]
    #[schema(value_type = String)]
    pub net_worth: Decimal,
    /// Liquid cash in EGP.
    #[serde(deserialize_with = "de_decimal")]
    #[schema(value_type = String)]
    pub liquid_cash: Decimal,
    /// Monthly essential living expenses.
    #[serde(deserialize_with = "de_decimal")]
    #[schema(value_type = String)]
    pub monthly_essential_expenses: Decimal,
    /// Target median price.
    #[serde(deserialize_with = "de_decimal")]
    #[schema(value_type = String)]
    pub target_price: Decimal,
    /// Current asset resale value.
    #[serde(default, deserialize_with = "de_opt_decimal")]
    #[schema(value_type = Option<String>)]
    pub current_resale_value: Option<Decimal>,
    /// Reliable monthly income.
    #[serde(deserialize_with = "de_decimal")]
    #[schema(value_type = String)]
    pub monthly_income: Decimal,
    /// Estimated new monthly operating cost.
    #[serde(deserialize_with = "de_decimal")]
    #[schema(value_type = String)]
    pub new_monthly_operating_cost: Decimal,
    /// Emergency cash floor months (default 6).
    #[serde(default)]
    pub emergency_months: Option<u32>,
    /// Max single depreciating asset share % (default 30).
    #[serde(default, deserialize_with = "de_opt_decimal")]
    #[schema(value_type = Option<String>)]
    pub max_single_depreciating_share_pct: Option<Decimal>,
    /// Max monthly TCO burden % (default 15).
    #[serde(default, deserialize_with = "de_opt_decimal")]
    #[schema(value_type = Option<String>)]
    pub max_monthly_tco_burden_pct: Option<Decimal>,
    /// Registration/transfer buffer % (default 6).
    #[serde(default, deserialize_with = "de_opt_decimal")]
    #[schema(value_type = Option<String>)]
    pub transfer_buffer_pct: Option<Decimal>,
    /// Optional monthly savings for safe-to-buy projection.
    #[serde(default, deserialize_with = "de_opt_decimal")]
    #[schema(value_type = Option<String>)]
    pub monthly_savings: Option<Decimal>,
}

/// `POST /api/v1/assets/guardrails/evaluate` response.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct GuardrailEvaluateResponseDto {
    /// Structured guardrail report.
    pub report: GuardrailReportDto,
}

impl GuardrailEvaluateResponseDto {
    /// Builds from an evaluated result.
    #[must_use]
    pub fn from_result(result: &GuardrailResult) -> Option<Self> {
        serde_json::from_value::<GuardrailReportDto>(result.report_json.clone())
            .ok()
            .map(|report| Self { report })
    }
}

/// `POST /api/v1/assets/goals` body.
#[derive(Debug, Clone, Deserialize, ToSchema)]
pub struct CreateAssetGoalRequest {
    /// Goal title.
    pub target_title: String,
    /// Existing asset to trade in.
    #[serde(default)]
    pub trade_in_asset_id: Option<Uuid>,
    /// Target median price.
    #[serde(deserialize_with = "de_decimal")]
    #[schema(value_type = String)]
    pub target_median_price: Decimal,
    /// Monthly essential living expenses.
    #[serde(deserialize_with = "de_decimal")]
    #[schema(value_type = String)]
    pub monthly_essential_expenses: Decimal,
    /// Reliable monthly income.
    #[serde(deserialize_with = "de_decimal")]
    #[schema(value_type = String)]
    pub monthly_income: Decimal,
    /// Estimated new monthly operating cost.
    #[serde(deserialize_with = "de_decimal")]
    #[schema(value_type = String)]
    pub new_monthly_operating_cost: Decimal,
    /// Optional monthly savings for safe-to-buy projection.
    #[serde(default, deserialize_with = "de_opt_decimal")]
    #[schema(value_type = Option<String>)]
    pub monthly_savings: Option<Decimal>,
    /// Emergency cash floor months (default 6).
    #[serde(default)]
    pub emergency_months: Option<u32>,
    /// Max single depreciating asset share % (default 30).
    #[serde(default, deserialize_with = "de_opt_decimal")]
    #[schema(value_type = Option<String>)]
    pub max_single_depreciating_share_pct: Option<Decimal>,
    /// Max monthly TCO burden % (default 15).
    #[serde(default, deserialize_with = "de_opt_decimal")]
    #[schema(value_type = Option<String>)]
    pub max_monthly_tco_burden_pct: Option<Decimal>,
    /// Registration/transfer buffer % (default 6).
    #[serde(default, deserialize_with = "de_opt_decimal")]
    #[schema(value_type = Option<String>)]
    pub transfer_buffer_pct: Option<Decimal>,
}

/// `DELETE` / goal-list response.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct AssetGoalsResponseDto {
    /// Persisted acquisition goals.
    pub goals: Vec<AssetGoalDto>,
}

/// Resolves an asset class wire string.
pub fn parse_asset_class(value: &str) -> Option<AssetClass> {
    AssetClass::parse(value)
}

/// Resolves a liquidity tier wire string.
pub fn parse_liquidity_tier(value: &str) -> Option<LiquidityTier> {
    LiquidityTier::parse(value)
}

/// Resolves an asset behavior wire string.
pub fn parse_asset_behavior(value: &str) -> Option<AssetBehavior> {
    AssetBehavior::parse(value)
}

/// Resolves an asset expense type wire string.
pub fn parse_expense_type(value: &str) -> Option<AssetExpenseType> {
    AssetExpenseType::parse(value)
}
