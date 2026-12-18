//! Ports and records for the tangible asset registry (TASK-503A; Doc 06 §2.2).

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::assets::{AssetBehavior, AssetClass, LiquidityTier, MarketBand, MarketListing};
use rust_decimal::Decimal;
use serde_json::Value;
use uuid::Uuid;

use super::error::AssetError;

/// One persisted asset plus aggregated TCO and valuation context.
#[derive(Debug, Clone, PartialEq)]
pub struct AssetRecord {
    /// Asset id.
    pub id: Uuid,
    /// Owner account id.
    pub user_id: Uuid,
    /// Asset class.
    pub asset_class: AssetClass,
    /// Make / issuer / brand when applicable.
    pub make: Option<String>,
    /// Model / instrument / title when applicable.
    pub model: Option<String>,
    /// Model year when applicable.
    pub year: Option<i16>,
    /// Class-specific metadata JSON.
    pub metadata: Value,
    /// Purchase price in EGP.
    pub purchase_price: Option<Decimal>,
    /// Liquidity tier.
    pub liquidity_tier: LiquidityTier,
    /// Economic behavior.
    pub asset_behavior: AssetBehavior,
    /// Live fair-market band low.
    pub market_value_low: Option<Decimal>,
    /// Live fair-market band median.
    pub market_value_median: Option<Decimal>,
    /// Live fair-market band high.
    pub market_value_high: Option<Decimal>,
    /// Last valuation instant.
    pub last_valued_at: Option<DateTime<Utc>>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
    /// Current monthly TCO from linked transactions.
    pub monthly_tco: Decimal,
    /// Trailing 12-month repair total from linked transactions.
    pub trailing_12m_repairs: Decimal,
    /// Clickable source URLs of the latest valuation.
    pub source_urls: Vec<String>,
    /// Next preventive maintenance schedule, when present.
    pub next_maintenance: Option<MaintenanceSchedule>,
}

impl AssetRecord {
    /// Best current value for allocation/net-worth math.
    #[must_use]
    pub fn current_value(&self) -> Decimal {
        self.market_value_median
            .or(self.purchase_price)
            .unwrap_or(Decimal::ZERO)
    }

    /// Human-readable asset label.
    #[must_use]
    pub fn label(&self) -> String {
        match (&self.make, &self.model, self.year) {
            (Some(make), Some(model), Some(year)) => format!("{year} {make} {model}"),
            (Some(make), Some(model), None) => format!("{make} {model}"),
            _ => self
                .metadata
                .get("name")
                .and_then(Value::as_str)
                .unwrap_or(self.asset_class.as_str())
                .to_owned(),
        }
    }
}

/// Input for creating a new asset.
#[derive(Debug, Clone, PartialEq)]
pub struct NewAsset {
    /// Asset class.
    pub asset_class: AssetClass,
    /// Make / issuer / brand.
    pub make: Option<String>,
    /// Model / instrument.
    pub model: Option<String>,
    /// Model year.
    pub year: Option<i16>,
    /// Class-specific metadata.
    pub metadata: Value,
    /// Purchase price in EGP.
    pub purchase_price: Option<Decimal>,
    /// Optional liquidity override.
    pub liquidity_tier: Option<LiquidityTier>,
    /// Optional behavior override.
    pub asset_behavior: Option<AssetBehavior>,
}

/// One preventive maintenance schedule row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MaintenanceSchedule {
    /// Schedule id.
    pub id: Uuid,
    /// Owning asset id.
    pub asset_id: Uuid,
    /// Task name (oil change, license renewal, ...).
    pub task_name: String,
    /// Distance interval in km, when applicable.
    pub interval_km: Option<i32>,
    /// Time interval in days, when applicable.
    pub interval_days: Option<i32>,
    /// Next due date.
    pub next_due_date: Option<NaiveDate>,
}

/// Input for adding a maintenance schedule.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewMaintenance {
    /// Task name.
    pub task_name: String,
    /// Distance interval in km.
    pub interval_km: Option<i32>,
    /// Time interval in days.
    pub interval_days: Option<i32>,
    /// Explicit next due date.
    pub next_due_date: Option<NaiveDate>,
}

/// A maintenance schedule joined with its asset label.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MaintenanceDue {
    /// Schedule row.
    pub schedule: MaintenanceSchedule,
    /// Asset display label.
    pub asset_label: String,
    /// Due date when present.
    pub due_date: Option<NaiveDate>,
}

/// One persisted acquisition goal row.
#[derive(Debug, Clone, PartialEq)]
pub struct AssetGoalRecord {
    /// Goal id.
    pub id: Uuid,
    /// Owner account id.
    pub user_id: Uuid,
    /// Target title.
    pub target_title: String,
    /// Current asset to trade in, when applicable.
    pub trade_in_asset_id: Option<Uuid>,
    /// Target median price.
    pub target_median_price: Option<Decimal>,
    /// `READY` or `BLOCKED_OVEREXTENDED`.
    pub safe_to_buy_verdict: Option<String>,
    /// Persisted guardrail report JSON.
    pub guardrail_report: Option<Value>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
}

/// Input for persisting an acquisition goal with its evaluated report.
#[derive(Debug, Clone, PartialEq)]
pub struct NewAssetGoal {
    /// Target title.
    pub target_title: String,
    /// Current asset to trade in.
    pub trade_in_asset_id: Option<Uuid>,
    /// Target median price.
    pub target_median_price: Decimal,
    /// Verdict wire string.
    pub safe_to_buy_verdict: String,
    /// Guardrail report JSON.
    pub guardrail_report: Value,
}

/// One unlinked debit transaction candidate for TCO auto-linkage.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ExpenseCandidate {
    /// Transaction id.
    pub id: Uuid,
    /// Merchant display name.
    pub merchant: Option<String>,
    /// Counterparty handle/phone.
    pub counterparty: Option<String>,
    /// User note.
    pub note: Option<String>,
    /// Exact amount.
    pub amount: Decimal,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

/// Liquid/business account totals for net-worth allocation and guardrails.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct AccountTotals {
    /// Cash + bank + wallet balances.
    pub liquid_cash: Decimal,
    /// Business-account balances.
    pub business_runway: Decimal,
}

/// Query sent to a market-valuation provider.
#[derive(Debug, Clone, PartialEq)]
pub struct MarketQuery {
    /// Asset class.
    pub asset_class: AssetClass,
    /// Make / brand.
    pub make: Option<String>,
    /// Model.
    pub model: Option<String>,
    /// Year.
    pub year: Option<i16>,
    /// Class-specific metadata.
    pub metadata: Value,
}

/// Pluggable market-valuation source (Bright Data Web MCP / Apify MCP / test fake).
#[async_trait]
pub trait MarketValuationProvider: Send + Sync {
    /// Fetches raw marketplace listings for the asset query.
    async fn fetch_listings(&self, query: &MarketQuery) -> Result<Vec<MarketListing>, AssetError>;
}

/// Proposal emitted to the AI Calendar Supervisor for preventive maintenance.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MaintenanceProposal {
    /// `source_module` persisted in `calendar_proposals`.
    pub source_module: String,
    /// Proposed event title.
    pub title: String,
    /// Due date.
    pub due_date: NaiveDate,
    /// Rationale shown on the proposal card.
    pub rationale: String,
}

/// Sink that feeds upcoming maintenance into `calendar_proposals` (TASK-501).
#[async_trait]
pub trait MaintenanceProposalSink: Send + Sync {
    /// Creates a pending proposal idempotently; returns true when newly created.
    async fn create_proposal(
        &self,
        user_id: Uuid,
        proposal: &MaintenanceProposal,
    ) -> Result<bool, AssetError>;
}

/// Persistence port for the asset registry.
#[async_trait]
pub trait AssetStore: Send + Sync {
    /// Lists all assets of a tenant with TCO aggregates.
    async fn list_assets(&self, user_id: Uuid) -> Result<Vec<AssetRecord>, AssetError>;
    /// Finds one asset by id for a tenant.
    async fn find_asset(
        &self,
        user_id: Uuid,
        asset_id: Uuid,
    ) -> Result<Option<AssetRecord>, AssetError>;
    /// Inserts one asset.
    async fn insert_asset(
        &self,
        user_id: Uuid,
        asset: NewAsset,
        now: DateTime<Utc>,
    ) -> Result<AssetRecord, AssetError>;
    /// Deletes one asset.
    async fn delete_asset(&self, user_id: Uuid, asset_id: Uuid) -> Result<bool, AssetError>;
    /// Persists a sanitized valuation and updates live market columns.
    async fn record_valuation(
        &self,
        user_id: Uuid,
        asset_id: Uuid,
        band: &MarketBand,
        valued_at: DateTime<Utc>,
    ) -> Result<Option<AssetRecord>, AssetError>;
    /// Inserts a maintenance schedule for an asset.
    async fn insert_schedule(
        &self,
        user_id: Uuid,
        asset_id: Uuid,
        schedule: NewMaintenance,
    ) -> Result<MaintenanceSchedule, AssetError>;
    /// Lists maintenance schedules joined with asset labels.
    async fn list_schedules(&self, user_id: Uuid) -> Result<Vec<MaintenanceDue>, AssetError>;
    /// Inserts an evaluated acquisition goal.
    async fn insert_goal(
        &self,
        user_id: Uuid,
        goal: NewAssetGoal,
        now: DateTime<Utc>,
    ) -> Result<AssetGoalRecord, AssetError>;
    /// Lists acquisition goals for a tenant.
    async fn list_goals(&self, user_id: Uuid) -> Result<Vec<AssetGoalRecord>, AssetError>;
    /// Deletes one acquisition goal.
    async fn delete_goal(&self, user_id: Uuid, goal_id: Uuid) -> Result<bool, AssetError>;
    /// Links one transaction to an asset with an expense type.
    async fn link_transaction(
        &self,
        user_id: Uuid,
        asset_id: Uuid,
        transaction_id: Uuid,
        expense_type: &str,
    ) -> Result<bool, AssetError>;
    /// Lists unlinked debit transactions since `since`.
    async fn list_unlinked_debits(
        &self,
        user_id: Uuid,
        since: DateTime<Utc>,
    ) -> Result<Vec<ExpenseCandidate>, AssetError>;
    /// Returns liquid and business account balances.
    async fn account_totals(&self, user_id: Uuid) -> Result<AccountTotals, AssetError>;
}
