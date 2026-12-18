//! Asset registry use cases: registry, TCO auto-linkage, Money-Pit alerts,
//! valuations with caching/cooldowns, maintenance proposals, trade-in goals
//! and anti-overextension guardrails (TASK-503A; Doc 03 §4.5, Doc 07 §4.2).

use std::collections::HashMap;
use std::sync::Arc;

use chrono::{DateTime, Duration, Months, NaiveDate, Utc};
use lifeos_domain::assets::{
    classify_asset_expense, evaluate_guardrails as evaluate_domain_guardrails, money_pit_alert,
    sanitize_market_listings, AssetBehavior, AssetClass, AssetExpenseType, GuardrailInput,
    GuardrailReport, LiquidityTier, MarketBand, MarketListing, MoneyPitAlert, TradeInGap,
};
use rust_decimal::Decimal;
use serde_json::{json, Map, Value};
use uuid::Uuid;

use super::error::AssetError;
use super::ports::{
    AccountTotals, AssetGoalRecord, AssetRecord, AssetStore, ExpenseCandidate, MaintenanceDue,
    MaintenanceProposal, MaintenanceProposalSink, MaintenanceSchedule, MarketQuery,
    MarketValuationProvider, NewAsset, NewAssetGoal, NewMaintenance,
};

/// Valuation cache window (30 days default).
pub const VALUATION_CACHE_DAYS: i64 = 30;
/// Manual refresh limit (once per week per asset).
pub const MANUAL_VALUATION_COOLDOWN_DAYS: i64 = 7;
/// Default Money-Pit repair threshold (20% of live value).
pub const MONEY_PIT_THRESHOLD_PCT: i64 = 20;
/// Preventive maintenance proposal lead window (30 days ahead).
pub const MAINTENANCE_LEAD_DAYS: i64 = 30;
/// TCO auto-linkage lookback window.
pub const EXPENSE_AUTO_LINK_DAYS: i64 = 45;
/// Default vehicle annual maintenance horizon when only distance is supplied.
const DEFAULT_MAINTENANCE_DAYS: i64 = 180;

/// Command for adding a multi-class asset.
#[derive(Debug, Clone)]
pub struct CreateAssetCommand {
    /// Asset class.
    pub asset_class: AssetClass,
    /// Make / issuer / brand.
    pub make: Option<String>,
    /// Model / instrument.
    pub model: Option<String>,
    /// Model year.
    pub year: Option<i16>,
    /// Class-specific metadata map.
    pub metadata: Value,
    /// Purchase price in EGP.
    pub purchase_price: Option<Decimal>,
    /// Optional liquidity override.
    pub liquidity_tier: Option<LiquidityTier>,
    /// Optional behavior override.
    pub asset_behavior: Option<AssetBehavior>,
    /// Optional caller-supplied initial band (e.g. from a preview), otherwise
    /// the service fetches live listings when a provider is configured.
    pub initial_market_listings: Option<Vec<MarketListing>>,
}

/// Command for creating an acquisition goal and evaluating guardrails.
#[derive(Debug, Clone)]
pub struct CreateAssetGoalCommand {
    /// Goal title.
    pub target_title: String,
    /// Existing asset to trade in.
    pub trade_in_asset_id: Option<Uuid>,
    /// Target median price.
    pub target_median_price: Decimal,
    /// Monthly essential living expenses.
    pub monthly_essential_expenses: Decimal,
    /// Reliable monthly income.
    pub monthly_income: Decimal,
    /// Estimated new monthly operating cost.
    pub new_monthly_operating_cost: Decimal,
    /// Optional monthly savings for the safe-to-buy projection.
    pub monthly_savings: Option<Decimal>,
    /// Emergency cash floor months (default 6).
    pub emergency_months: Option<u32>,
    /// Max single depreciating asset share % (default 30).
    pub max_single_depreciating_share_pct: Option<Decimal>,
    /// Max TCO income burden % (default 15).
    pub max_monthly_tco_burden_pct: Option<Decimal>,
    /// Registration/transfer buffer % (default 6).
    pub transfer_buffer_pct: Option<Decimal>,
}

/// Net-worth allocation slice.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NetWorthAllocation {
    /// Cash + bank + wallet balances.
    pub liquid_cash: Decimal,
    /// Protected business runway balances.
    pub business_runway: Decimal,
    /// Appreciating + income-producing assets.
    pub appreciating_assets: Decimal,
    /// Depreciating assets.
    pub depreciating_assets: Decimal,
    /// Sum of every slice.
    pub total_net_worth: Decimal,
}

/// One asset enriched for the Assets & Net Worth UI.
#[derive(Debug, Clone, PartialEq)]
pub struct AssetView {
    /// Persisted asset.
    pub asset: AssetRecord,
    /// Money-Pit alert for this asset.
    pub money_pit: MoneyPitAlert,
    /// Latest trade-in gap against current resale, when median exists.
    pub resale_gap_floor: Option<TradeInGap>,
}

/// Overview payload for `GET /api/v1/assets/overview`.
#[derive(Debug, Clone, PartialEq)]
pub struct AssetOverview {
    /// Allocation ring slices.
    pub allocation: NetWorthAllocation,
    /// Assets with TCO and Money-Pit context.
    pub assets: Vec<AssetView>,
    /// Acquisition goals.
    pub goals: Vec<AssetGoalRecord>,
    /// Upcoming maintenance schedules.
    pub maintenance: Vec<MaintenanceDue>,
}

/// Result of auto-linking transactions to an asset.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AutoLinkResult {
    /// Transactions linked in this run.
    pub linked_transaction_ids: Vec<Uuid>,
    /// Transactions inspected but not classified.
    pub skipped_count: usize,
}

/// Result of syncing maintenance proposals.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MaintenanceSyncResult {
    /// Due schedules inspected.
    pub due_count: usize,
    /// New calendar proposals created.
    pub created_count: usize,
}

/// Outcome of a manual or automatic valuation refresh.
#[derive(Debug, Clone, PartialEq)]
pub struct ValuationOutcome {
    /// Updated asset (None when asset not found).
    pub asset: Option<AssetRecord>,
    /// Sanitized band returned by the provider.
    pub band: MarketBand,
    /// True when served from cache without calling the provider.
    pub from_cache: bool,
}

/// Use-case service for the tangible asset registry.
pub struct AssetsService {
    store: Arc<dyn AssetStore>,
    provider: Arc<dyn MarketValuationProvider>,
    proposals: Arc<dyn MaintenanceProposalSink>,
    money_pit_threshold_pct: Decimal,
}

impl AssetsService {
    /// Builds the service from its ports.
    #[must_use]
    pub fn new(
        store: Arc<dyn AssetStore>,
        provider: Arc<dyn MarketValuationProvider>,
        proposals: Arc<dyn MaintenanceProposalSink>,
    ) -> Self {
        Self {
            store,
            provider,
            proposals,
            money_pit_threshold_pct: Decimal::from(MONEY_PIT_THRESHOLD_PCT),
        }
    }

    /// Lists assets, goals, allocation and maintenance for a tenant.
    pub async fn overview(&self, user_id: Uuid) -> Result<AssetOverview, AssetError> {
        let assets = self.store.list_assets(user_id).await?;
        let goals = self.store.list_goals(user_id).await?;
        let accounts = self.store.account_totals(user_id).await?;
        let mut maintenance = self.store.list_schedules(user_id).await?;
        maintenance.retain(|item| item.schedule.next_due_date.is_some());
        maintenance.sort_by_key(|item| item.schedule.next_due_date);
        let allocation = allocate(&assets, accounts);
        let views = assets
            .into_iter()
            .map(|asset| {
                let live = asset.current_value();
                let money_pit = money_pit_alert(
                    asset.trailing_12m_repairs,
                    live,
                    self.money_pit_threshold_pct,
                );
                let resale_gap_floor = asset.market_value_median.map(|median| {
                    lifeos_domain::assets::trade_in_swap_gap(median, median, Decimal::from(6))
                });
                AssetView {
                    asset,
                    money_pit,
                    resale_gap_floor,
                }
            })
            .collect();
        Ok(AssetOverview {
            allocation,
            assets: views,
            goals,
            maintenance,
        })
    }

    /// Registers one asset, optionally fetching a live valuation.
    pub async fn create_asset(
        &self,
        user_id: Uuid,
        command: CreateAssetCommand,
        now: DateTime<Utc>,
    ) -> Result<AssetRecord, AssetError> {
        let metadata = normalize_metadata(
            command.asset_class,
            command.make.as_deref(),
            command.model.as_deref(),
            command.year,
            command.metadata,
        )?;
        if let Some(price) = command.purchase_price {
            if price < Decimal::ZERO {
                return Err(AssetError::Validation(
                    "purchase_price cannot be negative".to_owned(),
                ));
            }
        }
        let asset = self
            .store
            .insert_asset(
                user_id,
                NewAsset {
                    asset_class: command.asset_class,
                    make: command.make.clone(),
                    model: command.model.clone(),
                    year: command.year,
                    metadata,
                    purchase_price: command.purchase_price,
                    liquidity_tier: command.liquidity_tier,
                    asset_behavior: command.asset_behavior,
                },
                now,
            )
            .await?;

        if let Some(listings) = command.initial_market_listings {
            let band = sanitize_market_listings(&listings).map_err(AssetError::from)?;
            if let Some(updated) = self
                .store
                .record_valuation(user_id, asset.id, &band, now)
                .await?
            {
                return Ok(updated);
            }
        }
        Ok(asset)
    }

    /// Deletes one asset for a tenant.
    pub async fn delete_asset(&self, user_id: Uuid, asset_id: Uuid) -> Result<bool, AssetError> {
        self.store.delete_asset(user_id, asset_id).await
    }

    /// Sanitizes raw listings using the Egyptian Market Sanitizer.
    pub fn preview_valuation(listings: &[MarketListing]) -> Result<MarketBand, AssetError> {
        sanitize_market_listings(listings).map_err(AssetError::from)
    }

    /// Refreshes an asset's live market valuation.
    ///
    /// Manual refreshes are rate-limited to once every 7 days per asset and
    /// live valuations are cached for 30 days. `manual == false` returns the
    /// cached band when fresh.
    pub async fn refresh_valuation(
        &self,
        user_id: Uuid,
        asset_id: Uuid,
        now: DateTime<Utc>,
        manual: bool,
    ) -> Result<ValuationOutcome, AssetError> {
        let asset = self
            .store
            .find_asset(user_id, asset_id)
            .await?
            .ok_or(AssetError::NotFound("asset"))?;
        if manual {
            if let Some(last) = asset.last_valued_at {
                let next_allowed = last + Duration::days(MANUAL_VALUATION_COOLDOWN_DAYS);
                if now < next_allowed {
                    return Err(AssetError::ValuationCooldown {
                        retry_after_secs: (next_allowed - now).num_seconds().max(1),
                    });
                }
            }
        } else if let Some(last) = asset.last_valued_at {
            if now - last < Duration::days(VALUATION_CACHE_DAYS) {
                if let (Some(low), Some(median), Some(high)) = (
                    asset.market_value_low,
                    asset.market_value_median,
                    asset.market_value_high,
                ) {
                    let source_urls = asset.source_urls.clone();
                    return Ok(ValuationOutcome {
                        asset: Some(asset),
                        band: MarketBand {
                            low,
                            median,
                            high,
                            sample_count: 0,
                            rejected_count: 0,
                            source_urls,
                        },
                        from_cache: true,
                    });
                }
            }
        }
        let query = MarketQuery {
            asset_class: asset.asset_class,
            make: asset.make.clone(),
            model: asset.model.clone(),
            year: asset.year,
            metadata: asset.metadata.clone(),
        };
        let listings = self.provider.fetch_listings(&query).await?;
        let band = sanitize_market_listings(&listings).map_err(AssetError::from)?;
        let updated = self
            .store
            .record_valuation(user_id, asset_id, &band, now)
            .await?;
        Ok(ValuationOutcome {
            asset: updated,
            band,
            from_cache: false,
        })
    }

    /// Classifies and links recent unlinked debit transactions to an asset.
    pub async fn auto_link_expenses(
        &self,
        user_id: Uuid,
        asset_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<AutoLinkResult, AssetError> {
        let _asset = self
            .store
            .find_asset(user_id, asset_id)
            .await?
            .ok_or(AssetError::NotFound("asset"))?;
        let candidates = self
            .store
            .list_unlinked_debits(user_id, now - Duration::days(EXPENSE_AUTO_LINK_DAYS))
            .await?;
        let mut linked = Vec::new();
        let mut skipped = 0usize;
        for candidate in candidates {
            let text = expense_text(&candidate);
            let Some(expense_type) = classify_asset_expense(&text) else {
                skipped += 1;
                continue;
            };
            if self
                .store
                .link_transaction(user_id, asset_id, candidate.id, expense_type.as_str())
                .await?
            {
                linked.push(candidate.id);
            } else {
                skipped += 1;
            }
        }
        Ok(AutoLinkResult {
            linked_transaction_ids: linked,
            skipped_count: skipped,
        })
    }

    /// Links one transaction explicitly with an optional auto-classified type.
    pub async fn link_expense(
        &self,
        user_id: Uuid,
        asset_id: Uuid,
        transaction_id: Uuid,
        explicit_type: Option<AssetExpenseType>,
    ) -> Result<AssetExpenseType, AssetError> {
        let _asset = self
            .store
            .find_asset(user_id, asset_id)
            .await?
            .ok_or(AssetError::NotFound("asset"))?;
        let candidates = self
            .store
            .list_unlinked_debits(user_id, DateTime::<Utc>::MIN_UTC)
            .await?;
        let candidate = candidates
            .into_iter()
            .find(|item| item.id == transaction_id)
            .ok_or(AssetError::NotFound("transaction"))?;
        let expense_type = explicit_type
            .or_else(|| classify_asset_expense(&expense_text(&candidate)))
            .unwrap_or(AssetExpenseType::Other);
        let linked = self
            .store
            .link_transaction(user_id, asset_id, transaction_id, expense_type.as_str())
            .await?;
        if !linked {
            return Err(AssetError::NotFound("transaction"));
        }
        Ok(expense_type)
    }

    /// Adds a preventive maintenance schedule and computes the next due date.
    pub async fn add_maintenance(
        &self,
        user_id: Uuid,
        asset_id: Uuid,
        mut schedule: NewMaintenance,
        today: NaiveDate,
    ) -> Result<MaintenanceSchedule, AssetError> {
        let _asset = self
            .store
            .find_asset(user_id, asset_id)
            .await?
            .ok_or(AssetError::NotFound("asset"))?;
        let task_name = schedule.task_name.trim();
        if task_name.is_empty() {
            return Err(AssetError::Validation("task_name is required".to_owned()));
        }
        if schedule.interval_km.is_some_and(|value| value <= 0)
            || schedule.interval_days.is_some_and(|value| value <= 0)
        {
            return Err(AssetError::Validation(
                "maintenance intervals must be positive".to_owned(),
            ));
        }
        if schedule.next_due_date.is_none() {
            let days = schedule
                .interval_days
                .unwrap_or(i32::try_from(DEFAULT_MAINTENANCE_DAYS).unwrap_or(180));
            schedule.next_due_date = Some(today + Duration::days(i64::from(days)));
        }
        schedule.task_name = task_name.to_owned();
        self.store
            .insert_schedule(user_id, asset_id, schedule)
            .await
    }

    /// Feeds maintenance due within 30 days into AI Calendar supervisor
    /// proposals (idempotent per asset/task/due date).
    pub async fn sync_maintenance_proposals(
        &self,
        user_id: Uuid,
        today: NaiveDate,
    ) -> Result<MaintenanceSyncResult, AssetError> {
        let schedules = self.store.list_schedules(user_id).await?;
        let horizon = today + Duration::days(MAINTENANCE_LEAD_DAYS);
        let mut due_count = 0usize;
        let mut created_count = 0usize;
        for item in schedules {
            let Some(due_date) = item.due_date else {
                continue;
            };
            if due_date > horizon {
                continue;
            }
            due_count += 1;
            let due = if due_date < today { today } else { due_date };
            let proposal = MaintenanceProposal {
                source_module: "assets_maintenance".to_owned(),
                title: format!("{}: {}", item.asset_label, item.schedule.task_name),
                due_date: due,
                rationale: format!(
                    "Preventive maintenance for {} is due {}. LifeOS proposes a slot before the due date to protect resale value and avoid Money-Pit repairs.",
                    item.asset_label, due_date
                ),
            };
            if self.proposals.create_proposal(user_id, &proposal).await? {
                created_count += 1;
            }
        }
        Ok(MaintenanceSyncResult {
            due_count,
            created_count,
        })
    }

    /// Evaluates acquisition guardrails against explicit inputs (pure preview).
    pub fn evaluate_guardrails(
        input: &GuardrailInput,
        as_of: NaiveDate,
    ) -> Result<GuardrailResult, AssetError> {
        let report = evaluate_domain_guardrails(input).map_err(AssetError::from)?;
        Ok(GuardrailResult {
            report_json: report_to_json(&report, as_of),
            report,
        })
    }

    /// Creates an acquisition goal, evaluating guardrails against the
    /// tenant's live net worth and liquid cash.
    pub async fn create_goal(
        &self,
        user_id: Uuid,
        command: CreateAssetGoalCommand,
        now: DateTime<Utc>,
    ) -> Result<AssetGoalRecord, AssetError> {
        let title = command.target_title.trim();
        if title.is_empty() {
            return Err(AssetError::Validation(
                "target_title is required".to_owned(),
            ));
        }
        if command.target_median_price <= Decimal::ZERO {
            return Err(AssetError::Validation(
                "target_median_price must be positive".to_owned(),
            ));
        }
        let assets = self.store.list_assets(user_id).await?;
        let accounts = self.store.account_totals(user_id).await?;
        let allocation = allocate(&assets, accounts);
        let current_resale_value = match command.trade_in_asset_id {
            Some(asset_id) => assets
                .iter()
                .find(|asset| asset.id == asset_id)
                .ok_or(AssetError::NotFound("trade-in asset"))?
                .current_value(),
            None => Decimal::ZERO,
        };
        let defaults = GuardrailInput::default();
        let report = evaluate_domain_guardrails(&GuardrailInput {
            net_worth: allocation.total_net_worth,
            liquid_cash: allocation.liquid_cash,
            monthly_essential_expenses: command.monthly_essential_expenses,
            target_price: command.target_median_price,
            current_resale_value,
            monthly_income: command.monthly_income,
            new_monthly_operating_cost: command.new_monthly_operating_cost,
            emergency_months: command
                .emergency_months
                .unwrap_or(defaults.emergency_months),
            max_single_depreciating_share_pct: command
                .max_single_depreciating_share_pct
                .unwrap_or(defaults.max_single_depreciating_share_pct),
            max_monthly_tco_burden_pct: command
                .max_monthly_tco_burden_pct
                .unwrap_or(defaults.max_monthly_tco_burden_pct),
            transfer_buffer_pct: command
                .transfer_buffer_pct
                .unwrap_or(defaults.transfer_buffer_pct),
            monthly_savings: command.monthly_savings,
        })
        .map_err(AssetError::from)?;
        let report_json = report_to_json(&report, now.date_naive());
        self.store
            .insert_goal(
                user_id,
                NewAssetGoal {
                    target_title: title.to_owned(),
                    trade_in_asset_id: command.trade_in_asset_id,
                    target_median_price: command.target_median_price,
                    safe_to_buy_verdict: report.verdict.as_str().to_owned(),
                    guardrail_report: report_json,
                },
                now,
            )
            .await
    }

    /// Deletes one acquisition goal.
    pub async fn delete_goal(&self, user_id: Uuid, goal_id: Uuid) -> Result<bool, AssetError> {
        self.store.delete_goal(user_id, goal_id).await
    }
}

/// Evaluated guardrails plus their wire JSON.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct GuardrailResult {
    /// Domain report.
    pub report: GuardrailReport,
    /// Wire-ready JSON with exact decimal strings.
    pub report_json: Value,
}

fn allocate(assets: &[AssetRecord], accounts: AccountTotals) -> NetWorthAllocation {
    let mut appreciating = Decimal::ZERO;
    let mut depreciating = Decimal::ZERO;
    for asset in assets {
        let value = asset.current_value();
        if asset.asset_behavior == AssetBehavior::Depreciating {
            depreciating += value;
        } else {
            appreciating += value;
        }
    }
    let total = accounts.liquid_cash + accounts.business_runway + appreciating + depreciating;
    NetWorthAllocation {
        liquid_cash: accounts.liquid_cash,
        business_runway: accounts.business_runway,
        appreciating_assets: appreciating,
        depreciating_assets: depreciating,
        total_net_worth: total,
    }
}

fn expense_text(candidate: &ExpenseCandidate) -> String {
    let mut parts = Vec::new();
    if let Some(merchant) = candidate.merchant.as_deref() {
        parts.push(merchant);
    }
    if let Some(counterparty) = candidate.counterparty.as_deref() {
        parts.push(counterparty);
    }
    if let Some(note) = candidate.note.as_deref() {
        parts.push(note);
    }
    parts.join(" ")
}

fn normalize_metadata(
    asset_class: AssetClass,
    make: Option<&str>,
    model: Option<&str>,
    year: Option<i16>,
    metadata: Value,
) -> Result<Value, AssetError> {
    let mut map: Map<String, Value> = match metadata {
        Value::Object(map) => map,
        Value::Null => Map::new(),
        _ => {
            return Err(AssetError::Validation(
                "metadata must be a JSON object".to_owned(),
            ))
        }
    };
    if let Some(make) = make.filter(|value| !value.trim().is_empty()) {
        map.entry("make".to_owned())
            .or_insert_with(|| Value::String(make.trim().to_owned()));
    }
    if let Some(model) = model.filter(|value| !value.trim().is_empty()) {
        map.entry("model".to_owned())
            .or_insert_with(|| Value::String(model.trim().to_owned()));
    }
    if let Some(year) = year {
        map.entry("year".to_owned()).or_insert_with(|| json!(year));
    }
    let meta_str = |key: &str| {
        map.get(key)
            .and_then(Value::as_str)
            .map(str::trim)
            .filter(|value| !value.is_empty())
            .map(ToOwned::to_owned)
    };
    if asset_class == AssetClass::Vehicle {
        let has_make = make.is_some_and(|v| !v.trim().is_empty()) || meta_str("make").is_some();
        let has_model = model.is_some_and(|v| !v.trim().is_empty()) || meta_str("model").is_some();
        let year_value = year.or_else(|| {
            map.get("year").and_then(|value| {
                value
                    .as_i64()
                    .and_then(|n| i16::try_from(n).ok())
                    .or_else(|| value.as_str().and_then(|s| s.parse::<i16>().ok()))
            })
        });
        if !has_make || !has_model || year_value.is_none() {
            return Err(AssetError::Validation(
                "vehicles require make, model and year".to_owned(),
            ));
        }
        for field in [
            "trim",
            "engine_gearbox",
            "current_mileage_km",
            "condition_grade",
            "license_renewal_date",
            "insurance_renewal_date",
        ] {
            map.entry(field.to_owned()).or_insert(Value::Null);
        }
    } else if map.is_empty() && make.is_none() && model.is_none() {
        return Err(AssetError::Validation(format!(
            "{} assets require class-specific metadata",
            asset_class.as_str()
        )));
    }
    Ok(Value::Object(map))
}

/// Serializes a guardrail report with exact decimal strings.
#[must_use]
pub fn report_to_json(report: &GuardrailReport, as_of: NaiveDate) -> Value {
    let safe_to_buy_date = report.months_to_safe_to_buy.and_then(|months| {
        let count = i32::try_from(months).ok()?;
        if count > 1200 {
            return None;
        }
        as_of.checked_add_months(Months::new(u32::try_from(count).ok()?))
    });
    json!({
        "verdict": report.verdict.as_str(),
        "emergency_cash_floor": report.emergency_cash_floor.to_string(),
        "max_single_asset_value": report.max_single_asset_value.to_string(),
        "single_asset_share_pct": report.single_asset_share_pct.to_string(),
        "asset_cap_ok": report.asset_cap_ok,
        "cash_floor_ok": report.cash_floor_ok,
        "income_burden_ok": report.income_burden_ok,
        "income_burden_pct": report.income_burden_pct.to_string(),
        "post_purchase_liquid_cash": report.post_purchase_liquid_cash.to_string(),
        "safe_to_buy_net_worth": report.safe_to_buy_net_worth.to_string(),
        "safe_to_buy_liquid_cash": report.safe_to_buy_liquid_cash.to_string(),
        "safe_to_buy_monthly_income": report.safe_to_buy_monthly_income.to_string(),
        "months_to_safe_to_buy": report.months_to_safe_to_buy,
        "safe_to_buy_date": safe_to_buy_date.map(|date| date.format("%Y-%m-%d").to_string()),
        "reasons": report.reasons,
        "trade_in_gap": {
            "target_median_price": report.trade_in_gap.target_median_price.to_string(),
            "current_resale_value": report.trade_in_gap.current_resale_value.to_string(),
            "gap_before_buffer": report.trade_in_gap.gap_before_buffer.to_string(),
            "buffer_amount": report.trade_in_gap.buffer_amount.to_string(),
            "net_cash_gap": report.trade_in_gap.net_cash_gap.to_string(),
            "buffer_pct": report.trade_in_gap.buffer_pct.to_string(),
        },
    })
}

/// Parses a stored guardrail report JSON into a map for lookup.
#[must_use]
pub fn report_field<'a>(report: &'a Value, field: &str) -> Option<&'a Value> {
    report.get(field)
}

/// Map helper used by callers that need keyed report lookups.
#[must_use]
pub fn report_map(report: &Value) -> HashMap<String, Value> {
    report
        .as_object()
        .map(|map| {
            map.iter()
                .map(|(key, value)| (key.clone(), value.clone()))
                .collect()
        })
        .unwrap_or_default()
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
    use async_trait::async_trait;
    use chrono::TimeZone;
    use std::sync::Mutex;

    use crate::assets::ports::{
        AccountTotals, AssetGoalRecord, AssetRecord, AssetStore, ExpenseCandidate, MaintenanceDue,
        MaintenanceProposal, MaintenanceProposalSink, MaintenanceSchedule, MarketQuery,
        MarketValuationProvider, NewAsset, NewAssetGoal, NewMaintenance,
    };

    struct FakeStore {
        assets: Mutex<Vec<AssetRecord>>,
        goals: Mutex<Vec<AssetGoalRecord>>,
        schedules: Mutex<Vec<(MaintenanceSchedule, String)>>,
        transactions: Mutex<Vec<(Uuid, ExpenseCandidate, Option<String>)>>,
        accounts: Mutex<AccountTotals>,
        next_id: Mutex<u32>,
    }

    impl FakeStore {
        fn new() -> Self {
            Self {
                assets: Mutex::new(Vec::new()),
                goals: Mutex::new(Vec::new()),
                schedules: Mutex::new(Vec::new()),
                transactions: Mutex::new(Vec::new()),
                accounts: Mutex::new(AccountTotals::default()),
                next_id: Mutex::new(1),
            }
        }

        fn id(&self) -> Uuid {
            let mut next = self.next_id.lock().unwrap();
            let id = Uuid::from_u128(u128::from(*next));
            *next += 1;
            id
        }
    }

    fn asset_record(
        id: Uuid,
        user_id: Uuid,
        class: AssetClass,
        median: Option<&str>,
    ) -> AssetRecord {
        let now = Utc::now();
        AssetRecord {
            id,
            user_id,
            asset_class: class,
            make: Some("Speranza".to_owned()),
            model: Some("A113".to_owned()),
            year: Some(2012),
            metadata: json!({"purchase_date": "2024-01-01"}),
            purchase_price: Some(Decimal::from(300_000)),
            liquidity_tier: class.default_liquidity_tier(),
            asset_behavior: class.default_behavior(),
            market_value_low: median.map(|_| Decimal::from(245_000)),
            market_value_median: median.and_then(|value| value.parse().ok()),
            market_value_high: median.map(|_| Decimal::from(290_000)),
            last_valued_at: median.map(|_| now - Duration::days(40)),
            created_at: now,
            updated_at: now,
            monthly_tco: Decimal::ZERO,
            trailing_12m_repairs: Decimal::ZERO,
            source_urls: Vec::new(),
            next_maintenance: None,
        }
    }

    #[async_trait]
    impl AssetStore for FakeStore {
        async fn list_assets(&self, user_id: Uuid) -> Result<Vec<AssetRecord>, AssetError> {
            Ok(self
                .assets
                .lock()
                .unwrap()
                .iter()
                .filter(|asset| asset.user_id == user_id)
                .cloned()
                .collect())
        }

        async fn find_asset(
            &self,
            user_id: Uuid,
            asset_id: Uuid,
        ) -> Result<Option<AssetRecord>, AssetError> {
            Ok(self
                .assets
                .lock()
                .unwrap()
                .iter()
                .find(|asset| asset.user_id == user_id && asset.id == asset_id)
                .cloned())
        }

        async fn insert_asset(
            &self,
            user_id: Uuid,
            asset: NewAsset,
            now: DateTime<Utc>,
        ) -> Result<AssetRecord, AssetError> {
            let id = self.id();
            let record = AssetRecord {
                id,
                user_id,
                asset_class: asset.asset_class,
                make: asset.make,
                model: asset.model,
                year: asset.year,
                metadata: asset.metadata,
                purchase_price: asset.purchase_price,
                liquidity_tier: asset
                    .liquidity_tier
                    .unwrap_or_else(|| asset.asset_class.default_liquidity_tier()),
                asset_behavior: asset
                    .asset_behavior
                    .unwrap_or_else(|| asset.asset_class.default_behavior()),
                market_value_low: None,
                market_value_median: None,
                market_value_high: None,
                last_valued_at: None,
                created_at: now,
                updated_at: now,
                monthly_tco: Decimal::ZERO,
                trailing_12m_repairs: Decimal::ZERO,
                source_urls: Vec::new(),
                next_maintenance: None,
            };
            self.assets.lock().unwrap().push(record.clone());
            Ok(record)
        }

        async fn delete_asset(&self, user_id: Uuid, asset_id: Uuid) -> Result<bool, AssetError> {
            let mut assets = self.assets.lock().unwrap();
            let before = assets.len();
            assets.retain(|asset| !(asset.user_id == user_id && asset.id == asset_id));
            Ok(assets.len() != before)
        }

        async fn record_valuation(
            &self,
            user_id: Uuid,
            asset_id: Uuid,
            band: &MarketBand,
            valued_at: DateTime<Utc>,
        ) -> Result<Option<AssetRecord>, AssetError> {
            let mut assets = self.assets.lock().unwrap();
            let Some(asset) = assets
                .iter_mut()
                .find(|asset| asset.user_id == user_id && asset.id == asset_id)
            else {
                return Ok(None);
            };
            asset.market_value_low = Some(band.low);
            asset.market_value_median = Some(band.median);
            asset.market_value_high = Some(band.high);
            asset.last_valued_at = Some(valued_at);
            asset.source_urls = band.source_urls.clone();
            asset.updated_at = valued_at;
            Ok(Some(asset.clone()))
        }

        async fn insert_schedule(
            &self,
            _user_id: Uuid,
            asset_id: Uuid,
            schedule: NewMaintenance,
        ) -> Result<MaintenanceSchedule, AssetError> {
            let row = MaintenanceSchedule {
                id: self.id(),
                asset_id,
                task_name: schedule.task_name,
                interval_km: schedule.interval_km,
                interval_days: schedule.interval_days,
                next_due_date: schedule.next_due_date,
            };
            let label = self
                .assets
                .lock()
                .unwrap()
                .iter()
                .find(|asset| asset.id == asset_id)
                .map_or_else(|| "asset".to_owned(), AssetRecord::label);
            self.schedules.lock().unwrap().push((row.clone(), label));
            Ok(row)
        }

        async fn list_schedules(&self, _user_id: Uuid) -> Result<Vec<MaintenanceDue>, AssetError> {
            Ok(self
                .schedules
                .lock()
                .unwrap()
                .iter()
                .map(|(schedule, label)| MaintenanceDue {
                    schedule: schedule.clone(),
                    asset_label: label.clone(),
                    due_date: schedule.next_due_date,
                })
                .collect())
        }

        async fn insert_goal(
            &self,
            user_id: Uuid,
            goal: NewAssetGoal,
            now: DateTime<Utc>,
        ) -> Result<AssetGoalRecord, AssetError> {
            let record = AssetGoalRecord {
                id: self.id(),
                user_id,
                target_title: goal.target_title,
                trade_in_asset_id: goal.trade_in_asset_id,
                target_median_price: Some(goal.target_median_price),
                safe_to_buy_verdict: Some(goal.safe_to_buy_verdict),
                guardrail_report: Some(goal.guardrail_report),
                created_at: now,
                updated_at: now,
            };
            self.goals.lock().unwrap().push(record.clone());
            Ok(record)
        }

        async fn list_goals(&self, user_id: Uuid) -> Result<Vec<AssetGoalRecord>, AssetError> {
            Ok(self
                .goals
                .lock()
                .unwrap()
                .iter()
                .filter(|goal| goal.user_id == user_id)
                .cloned()
                .collect())
        }

        async fn delete_goal(&self, user_id: Uuid, goal_id: Uuid) -> Result<bool, AssetError> {
            let mut goals = self.goals.lock().unwrap();
            let before = goals.len();
            goals.retain(|goal| !(goal.user_id == user_id && goal.id == goal_id));
            Ok(goals.len() != before)
        }

        async fn link_transaction(
            &self,
            _user_id: Uuid,
            _asset_id: Uuid,
            transaction_id: Uuid,
            expense_type: &str,
        ) -> Result<bool, AssetError> {
            let mut rows = self.transactions.lock().unwrap();
            let Some(row) = rows.iter_mut().find(|(id, _, _)| *id == transaction_id) else {
                return Ok(false);
            };
            if row.2.is_some() {
                return Ok(false);
            }
            row.2 = Some(expense_type.to_owned());
            Ok(true)
        }

        async fn list_unlinked_debits(
            &self,
            _user_id: Uuid,
            since: DateTime<Utc>,
        ) -> Result<Vec<ExpenseCandidate>, AssetError> {
            Ok(self
                .transactions
                .lock()
                .unwrap()
                .iter()
                .filter(|(_, candidate, linked)| linked.is_none() && candidate.created_at >= since)
                .map(|(_, candidate, _)| candidate.clone())
                .collect())
        }

        async fn account_totals(&self, _user_id: Uuid) -> Result<AccountTotals, AssetError> {
            Ok(*self.accounts.lock().unwrap())
        }
    }

    struct FakeProvider {
        listings: Mutex<Vec<MarketListing>>,
        calls: Mutex<u32>,
    }

    #[async_trait]
    impl MarketValuationProvider for FakeProvider {
        async fn fetch_listings(
            &self,
            _query: &MarketQuery,
        ) -> Result<Vec<MarketListing>, AssetError> {
            *self.calls.lock().unwrap() += 1;
            Ok(self.listings.lock().unwrap().clone())
        }
    }

    struct FakeSink {
        created: Mutex<Vec<String>>,
    }

    #[async_trait]
    impl MaintenanceProposalSink for FakeSink {
        async fn create_proposal(
            &self,
            _user_id: Uuid,
            proposal: &MaintenanceProposal,
        ) -> Result<bool, AssetError> {
            let mut created = self.created.lock().unwrap();
            if created.contains(&proposal.title) {
                return Ok(false);
            }
            created.push(proposal.title.clone());
            Ok(true)
        }
    }

    fn band_listings() -> Vec<MarketListing> {
        [
            (
                "245000",
                "سبرانزا A113 2012 كاش",
                "https://dubizzle.com.eg/1",
            ),
            (
                "260000",
                "سبرانزا A113 2012 فابريكا",
                "https://dubizzle.com.eg/2",
            ),
            (
                "265000",
                "Speranza A113 2012",
                "https://facebook.com/marketplace/3",
            ),
            ("275000", "Speranza A113 2012", "https://dubizzle.com.eg/4"),
            (
                "290000",
                "Speranza A113 2012",
                "https://facebook.com/marketplace/5",
            ),
        ]
        .into_iter()
        .map(|(price, title, url)| {
            MarketListing::new(title, price.parse().unwrap(), Some(url.to_owned()))
        })
        .collect()
    }

    #[tokio::test]
    async fn fixture_25_valuation_and_manual_cooldown() {
        let store = Arc::new(FakeStore::new());
        let provider = Arc::new(FakeProvider {
            listings: Mutex::new(band_listings()),
            calls: Mutex::new(0),
        });
        let sink = Arc::new(FakeSink {
            created: Mutex::new(Vec::new()),
        });
        let service = AssetsService::new(store.clone(), provider.clone(), sink);
        let user = Uuid::new_v4();
        let now = Utc.with_ymd_and_hms(2026, 12, 18, 10, 0, 0).unwrap();
        let asset = service
            .create_asset(
                user,
                CreateAssetCommand {
                    asset_class: AssetClass::Vehicle,
                    make: Some("Speranza".to_owned()),
                    model: Some("A113".to_owned()),
                    year: Some(2012),
                    metadata: json!({
                        "trim": "Base",
                        "engine_gearbox": "1.3L Manual",
                        "current_mileage_km": 120_000,
                        "condition_grade": "Good",
                        "license_renewal_date": "2027-01-01",
                        "insurance_renewal_date": "2027-03-01"
                    }),
                    purchase_price: Some(Decimal::from(300_000)),
                    liquidity_tier: None,
                    asset_behavior: None,
                    initial_market_listings: None,
                },
                now,
            )
            .await
            .unwrap();
        let outcome = service
            .refresh_valuation(user, asset.id, now, true)
            .await
            .unwrap();
        assert!(!outcome.from_cache);
        assert_eq!(outcome.band.low, Decimal::from(245_000));
        assert_eq!(outcome.band.median, Decimal::from(265_000));
        assert_eq!(outcome.band.high, Decimal::from(290_000));
        assert_eq!(*provider.calls.lock().unwrap(), 1);

        let cached = service
            .refresh_valuation(user, asset.id, now + Duration::days(1), false)
            .await
            .unwrap();
        assert!(cached.from_cache);
        assert_eq!(*provider.calls.lock().unwrap(), 1);

        let cooldown = service
            .refresh_valuation(user, asset.id, now + Duration::days(2), true)
            .await
            .unwrap_err();
        assert!(matches!(cooldown, AssetError::ValuationCooldown { .. }));

        service
            .refresh_valuation(user, asset.id, now + Duration::days(8), true)
            .await
            .unwrap();
        assert_eq!(*provider.calls.lock().unwrap(), 2);
    }

    #[tokio::test]
    async fn fixture_26_guardrails_goal_and_auto_linkage() {
        let store = Arc::new(FakeStore::new());
        let provider = Arc::new(FakeProvider {
            listings: Mutex::new(Vec::new()),
            calls: Mutex::new(0),
        });
        let sink = Arc::new(FakeSink {
            created: Mutex::new(Vec::new()),
        });
        let service = AssetsService::new(store.clone(), provider, sink.clone());
        let user = Uuid::new_v4();
        let now = Utc.with_ymd_and_hms(2026, 12, 18, 10, 0, 0).unwrap();

        let evaluation = AssetsService::evaluate_guardrails(
            &GuardrailInput {
                net_worth: Decimal::from(600_000),
                liquid_cash: Decimal::from(350_000),
                monthly_essential_expenses: Decimal::from(20_000),
                target_price: Decimal::from(450_000),
                current_resale_value: Decimal::from(260_000),
                monthly_income: Decimal::from(60_000),
                new_monthly_operating_cost: Decimal::from(4_000),
                ..GuardrailInput::default()
            },
            now.date_naive(),
        )
        .unwrap();
        assert_eq!(
            evaluation.report_json["verdict"],
            Value::String("BLOCKED_OVEREXTENDED".to_owned())
        );
        assert_eq!(
            evaluation.report_json["safe_to_buy_net_worth"],
            Value::String("1500000".to_owned())
        );

        let current = asset_record(Uuid::new_v4(), user, AssetClass::Vehicle, Some("265000"));
        store.assets.lock().unwrap().push(current.clone());
        *store.accounts.lock().unwrap() = AccountTotals {
            liquid_cash: Decimal::from(350_000),
            business_runway: Decimal::from(100_000),
        };
        let goal = service
            .create_goal(
                user,
                CreateAssetGoalCommand {
                    target_title: "Upgrade to new car".to_owned(),
                    trade_in_asset_id: Some(current.id),
                    target_median_price: Decimal::from(450_000),
                    monthly_essential_expenses: Decimal::from(20_000),
                    monthly_income: Decimal::from(60_000),
                    new_monthly_operating_cost: Decimal::from(4_000),
                    monthly_savings: Some(Decimal::from(10_000)),
                    emergency_months: None,
                    max_single_depreciating_share_pct: None,
                    max_monthly_tco_burden_pct: None,
                    transfer_buffer_pct: None,
                },
                now,
            )
            .await
            .unwrap();
        assert_eq!(
            goal.safe_to_buy_verdict.as_deref(),
            Some("BLOCKED_OVEREXTENDED")
        );

        let fuel_id = Uuid::new_v4();
        let coffee_id = Uuid::new_v4();
        store.transactions.lock().unwrap().push((
            fuel_id,
            ExpenseCandidate {
                id: fuel_id,
                merchant: Some("Wataniya Petroleum".to_owned()),
                counterparty: None,
                note: Some("بنزين".to_owned()),
                amount: Decimal::from(500),
                created_at: now,
            },
            None,
        ));
        store.transactions.lock().unwrap().push((
            coffee_id,
            ExpenseCandidate {
                id: coffee_id,
                merchant: Some("Brew Lab".to_owned()),
                counterparty: None,
                note: None,
                amount: Decimal::from(120),
                created_at: now,
            },
            None,
        ));
        let linked = service
            .auto_link_expenses(user, current.id, now)
            .await
            .unwrap();
        assert_eq!(linked.linked_transaction_ids, vec![fuel_id]);
        assert_eq!(linked.skipped_count, 1);
        let rows = store.transactions.lock().unwrap();
        let fuel = rows.iter().find(|(id, _, _)| *id == fuel_id).unwrap();
        assert_eq!(fuel.2.as_deref(), Some("fuel"));
    }

    #[tokio::test]
    async fn maintenance_proposals_are_idempotent_within_30_days() {
        let store = Arc::new(FakeStore::new());
        let provider = Arc::new(FakeProvider {
            listings: Mutex::new(Vec::new()),
            calls: Mutex::new(0),
        });
        let sink = Arc::new(FakeSink {
            created: Mutex::new(Vec::new()),
        });
        let service = AssetsService::new(store.clone(), provider, sink.clone());
        let user = Uuid::new_v4();
        let now = Utc.with_ymd_and_hms(2026, 12, 18, 10, 0, 0).unwrap();
        let asset = service
            .create_asset(
                user,
                CreateAssetCommand {
                    asset_class: AssetClass::Vehicle,
                    make: Some("Speranza".to_owned()),
                    model: Some("A113".to_owned()),
                    year: Some(2012),
                    metadata: json!({}),
                    purchase_price: None,
                    liquidity_tier: None,
                    asset_behavior: None,
                    initial_market_listings: None,
                },
                now,
            )
            .await
            .unwrap();
        service
            .add_maintenance(
                user,
                asset.id,
                NewMaintenance {
                    task_name: "Oil change".to_owned(),
                    interval_km: Some(5000),
                    interval_days: Some(180),
                    next_due_date: Some(now.date_naive() + Duration::days(10)),
                },
                now.date_naive(),
            )
            .await
            .unwrap();
        let first = service
            .sync_maintenance_proposals(user, now.date_naive())
            .await
            .unwrap();
        assert_eq!(first.due_count, 1);
        assert_eq!(first.created_count, 1);
        let second = service
            .sync_maintenance_proposals(user, now.date_naive())
            .await
            .unwrap();
        assert_eq!(second.created_count, 0);
        assert_eq!(sink.created.lock().unwrap().len(), 1);
    }

    #[tokio::test]
    async fn overview_allocation_and_money_pit() {
        let store = Arc::new(FakeStore::new());
        let provider = Arc::new(FakeProvider {
            listings: Mutex::new(Vec::new()),
            calls: Mutex::new(0),
        });
        let sink = Arc::new(FakeSink {
            created: Mutex::new(Vec::new()),
        });
        let service = AssetsService::new(store.clone(), provider, sink);
        let user = Uuid::new_v4();
        let mut car = asset_record(Uuid::new_v4(), user, AssetClass::Vehicle, Some("265000"));
        car.trailing_12m_repairs = Decimal::from(60_000);
        let link = asset_record(
            Uuid::new_v4(),
            user,
            AssetClass::Investments,
            Some("100000"),
        );
        store.assets.lock().unwrap().push(car);
        store.assets.lock().unwrap().push(link);
        *store.accounts.lock().unwrap() = AccountTotals {
            liquid_cash: Decimal::from(50_000),
            business_runway: Decimal::from(20_000),
        };
        let overview = service.overview(user).await.unwrap();
        assert_eq!(overview.allocation.liquid_cash, Decimal::from(50_000));
        assert_eq!(overview.allocation.business_runway, Decimal::from(20_000));
        assert_eq!(
            overview.allocation.depreciating_assets,
            Decimal::from(265_000)
        );
        assert_eq!(
            overview.allocation.appreciating_assets,
            Decimal::from(100_000)
        );
        assert_eq!(overview.allocation.total_net_worth, Decimal::from(435_000));
        assert!(overview.assets[0].money_pit.flagged);
        assert_eq!(report_map(&json!({"a": 1})).len(), 1);
        assert_eq!(report_field(&json!({"a": 1}), "a"), Some(&json!(1)));
    }
}
