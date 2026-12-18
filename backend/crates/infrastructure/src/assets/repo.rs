//! SQLx adapter for the tangible asset registry (TASK-503A; Doc 03 §4.5).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::assets::ports::{
    AccountTotals, AssetGoalRecord, AssetRecord, AssetStore, ExpenseCandidate, MaintenanceDue,
    MaintenanceSchedule, NewAsset, NewAssetGoal, NewMaintenance,
};
use lifeos_application::assets::AssetError;
use lifeos_domain::assets::{AssetBehavior, AssetClass, LiquidityTier, MarketBand};
use rust_decimal::Decimal;
use serde_json::Value;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed asset store. Every statement is filtered by `user_id`.
pub struct PgAssetRepository {
    pool: PgPool,
}

impl PgAssetRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

const ASSET_SELECT: &str = "SELECT a.id, a.user_id, a.asset_class, a.make, a.model, a.year, \
     a.metadata, a.purchase_price, a.liquidity_tier, a.asset_behavior, \
     a.market_value_low, a.market_value_median, a.market_value_high, a.last_valued_at, \
     a.created_at, a.updated_at, \
     COALESCE((SELECT SUM(COALESCE(t.egp_equivalent, t.amount)) FROM transactions t \
        WHERE t.user_id = a.user_id AND t.asset_id = a.id AND t.direction = 'debit' \
          AND t.created_at >= NOW() - INTERVAL '30 days'), 0)::numeric AS monthly_tco, \
     COALESCE((SELECT SUM(COALESCE(t.egp_equivalent, t.amount)) FROM transactions t \
        WHERE t.user_id = a.user_id AND t.asset_id = a.id AND t.direction = 'debit' \
          AND t.asset_expense_type IN ('mechanic_repair', 'spare_parts', 'tires') \
          AND t.created_at >= NOW() - INTERVAL '365 days'), 0)::numeric AS trailing_12m_repairs, \
     COALESCE((SELECT v.source_urls FROM asset_valuations v \
        WHERE v.user_id = a.user_id AND v.asset_id = a.id \
        ORDER BY v.valued_at DESC, v.created_at DESC LIMIT 1), '[]'::jsonb) AS source_urls \
     FROM assets a";

#[derive(sqlx::FromRow)]
struct AssetRow {
    id: Uuid,
    user_id: Uuid,
    asset_class: String,
    make: Option<String>,
    model: Option<String>,
    year: Option<i16>,
    metadata: Value,
    purchase_price: Option<Decimal>,
    liquidity_tier: Option<String>,
    asset_behavior: Option<String>,
    market_value_low: Option<Decimal>,
    market_value_median: Option<Decimal>,
    market_value_high: Option<Decimal>,
    last_valued_at: Option<DateTime<Utc>>,
    created_at: DateTime<Utc>,
    updated_at: DateTime<Utc>,
    monthly_tco: Decimal,
    trailing_12m_repairs: Decimal,
    source_urls: Value,
}

impl TryFrom<AssetRow> for AssetRecord {
    type Error = AssetError;

    fn try_from(row: AssetRow) -> Result<Self, Self::Error> {
        let asset_class = AssetClass::parse(&row.asset_class).ok_or_else(|| {
            AssetError::store(format!("unknown asset_class: {}", row.asset_class))
        })?;
        let liquidity_tier = match row.liquidity_tier.as_deref() {
            Some(value) => LiquidityTier::parse(value)
                .ok_or_else(|| AssetError::store(format!("unknown liquidity_tier: {value}")))?,
            None => asset_class.default_liquidity_tier(),
        };
        let asset_behavior = match row.asset_behavior.as_deref() {
            Some(value) => AssetBehavior::parse(value)
                .ok_or_else(|| AssetError::store(format!("unknown asset_behavior: {value}")))?,
            None => asset_class.default_behavior(),
        };
        let source_urls =
            serde_json::from_value::<Vec<String>>(row.source_urls).map_err(AssetError::store)?;
        Ok(Self {
            id: row.id,
            user_id: row.user_id,
            asset_class,
            make: row.make,
            model: row.model,
            year: row.year,
            metadata: row.metadata,
            purchase_price: row.purchase_price,
            liquidity_tier,
            asset_behavior,
            market_value_low: row.market_value_low,
            market_value_median: row.market_value_median,
            market_value_high: row.market_value_high,
            last_valued_at: row.last_valued_at,
            created_at: row.created_at,
            updated_at: row.updated_at,
            monthly_tco: row.monthly_tco,
            trailing_12m_repairs: row.trailing_12m_repairs,
            source_urls,
            next_maintenance: None,
        })
    }
}

#[derive(sqlx::FromRow)]
struct ScheduleRow {
    id: Uuid,
    asset_id: Uuid,
    task_name: String,
    interval_km: Option<i32>,
    interval_days: Option<i32>,
    next_due_date: Option<chrono::NaiveDate>,
    make: Option<String>,
    model: Option<String>,
    year: Option<i16>,
    asset_class: String,
    metadata: Value,
}

impl ScheduleRow {
    fn asset_label(&self) -> String {
        match (&self.make, &self.model, self.year) {
            (Some(make), Some(model), Some(year)) => format!("{year} {make} {model}"),
            (Some(make), Some(model), None) => format!("{make} {model}"),
            _ => self
                .metadata
                .get("name")
                .and_then(Value::as_str)
                .unwrap_or(&self.asset_class)
                .to_owned(),
        }
    }
}

impl From<&ScheduleRow> for MaintenanceSchedule {
    fn from(row: &ScheduleRow) -> Self {
        Self {
            id: row.id,
            asset_id: row.asset_id,
            task_name: row.task_name.clone(),
            interval_km: row.interval_km,
            interval_days: row.interval_days,
            next_due_date: row.next_due_date,
        }
    }
}

#[derive(sqlx::FromRow)]
struct GoalRow {
    id: Uuid,
    user_id: Uuid,
    target_title: String,
    trade_in_asset_id: Option<Uuid>,
    target_median_price: Option<Decimal>,
    safe_to_buy_verdict: Option<String>,
    guardrail_report: Option<Value>,
    created_at: DateTime<Utc>,
    updated_at: DateTime<Utc>,
}

impl From<GoalRow> for AssetGoalRecord {
    fn from(row: GoalRow) -> Self {
        Self {
            id: row.id,
            user_id: row.user_id,
            target_title: row.target_title,
            trade_in_asset_id: row.trade_in_asset_id,
            target_median_price: row.target_median_price,
            safe_to_buy_verdict: row.safe_to_buy_verdict,
            guardrail_report: row.guardrail_report,
            created_at: row.created_at,
            updated_at: row.updated_at,
        }
    }
}

async fn fetch_schedules(
    pool: &PgPool,
    user_id: Uuid,
    asset_id: Option<Uuid>,
) -> Result<Vec<MaintenanceDue>, AssetError> {
    let rows: Vec<ScheduleRow> = if let Some(asset_id) = asset_id {
        sqlx::query_as::<_, ScheduleRow>(
            "SELECT s.id, s.asset_id, s.task_name, s.interval_km, s.interval_days, \
             s.next_due_date, a.make, a.model, a.year, a.asset_class, a.metadata \
             FROM asset_maintenance_schedules s \
             JOIN assets a ON a.id = s.asset_id AND a.user_id = s.user_id \
             WHERE s.user_id = $1::uuid AND s.asset_id = $2 \
             ORDER BY s.next_due_date NULLS LAST, s.created_at",
        )
        .bind(user_id)
        .bind(asset_id)
        .fetch_all(pool)
        .await
        .map_err(AssetError::store)?
    } else {
        sqlx::query_as::<_, ScheduleRow>(
            "SELECT s.id, s.asset_id, s.task_name, s.interval_km, s.interval_days, \
             s.next_due_date, a.make, a.model, a.year, a.asset_class, a.metadata \
             FROM asset_maintenance_schedules s \
             JOIN assets a ON a.id = s.asset_id AND a.user_id = s.user_id \
             WHERE s.user_id = $1::uuid \
             ORDER BY s.next_due_date NULLS LAST, s.created_at",
        )
        .bind(user_id)
        .fetch_all(pool)
        .await
        .map_err(AssetError::store)?
    };
    Ok(rows
        .iter()
        .map(|row| MaintenanceDue {
            schedule: MaintenanceSchedule::from(row),
            asset_label: row.asset_label(),
            due_date: row.next_due_date,
        })
        .collect())
}

async fn load_asset(
    pool: &PgPool,
    user_id: Uuid,
    asset_id: Option<Uuid>,
) -> Result<Option<AssetRecord>, AssetError> {
    let row: Option<AssetRow> = if let Some(asset_id) = asset_id {
        let sql = format!("{ASSET_SELECT} WHERE a.user_id = $1::uuid AND a.id = $2");
        sqlx::query_as::<_, AssetRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(asset_id)
            .fetch_optional(pool)
            .await
            .map_err(AssetError::store)?
    } else {
        let sql = format!("{ASSET_SELECT} WHERE a.user_id = $1::uuid ORDER BY a.created_at, a.id");
        sqlx::query_as::<_, AssetRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .fetch_optional(pool)
            .await
            .map_err(AssetError::store)?
    };
    let Some(row) = row else {
        return Ok(None);
    };
    let mut asset = AssetRecord::try_from(row)?;
    let schedules = fetch_schedules(pool, user_id, Some(asset.id)).await?;
    asset.next_maintenance = schedules
        .into_iter()
        .map(|item| item.schedule)
        .find(|schedule| schedule.next_due_date.is_some());
    Ok(Some(asset))
}

#[async_trait]
impl AssetStore for PgAssetRepository {
    async fn list_assets(&self, user_id: Uuid) -> Result<Vec<AssetRecord>, AssetError> {
        let sql = format!("{ASSET_SELECT} WHERE a.user_id = $1::uuid ORDER BY a.created_at, a.id");
        let rows: Vec<AssetRow> = sqlx::query_as::<_, AssetRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .fetch_all(&self.pool)
            .await
            .map_err(AssetError::store)?;
        let schedules = fetch_schedules(&self.pool, user_id, None).await?;
        let mut assets = rows
            .into_iter()
            .map(AssetRecord::try_from)
            .collect::<Result<Vec<_>, _>>()?;
        for asset in &mut assets {
            asset.next_maintenance = schedules
                .iter()
                .filter(|item| {
                    item.schedule.asset_id == asset.id && item.schedule.next_due_date.is_some()
                })
                .min_by_key(|item| item.schedule.next_due_date)
                .map(|item| item.schedule.clone());
        }
        Ok(assets)
    }

    async fn find_asset(
        &self,
        user_id: Uuid,
        asset_id: Uuid,
    ) -> Result<Option<AssetRecord>, AssetError> {
        load_asset(&self.pool, user_id, Some(asset_id)).await
    }

    async fn insert_asset(
        &self,
        user_id: Uuid,
        asset: NewAsset,
        now: DateTime<Utc>,
    ) -> Result<AssetRecord, AssetError> {
        let id = Uuid::new_v4();
        let liquidity_tier = asset
            .liquidity_tier
            .unwrap_or_else(|| asset.asset_class.default_liquidity_tier());
        let asset_behavior = asset
            .asset_behavior
            .unwrap_or_else(|| asset.asset_class.default_behavior());
        sqlx::query(
            "INSERT INTO assets (id, user_id, asset_class, make, model, year, metadata, \
             purchase_price, liquidity_tier, asset_behavior, created_at, updated_at) \
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $11)",
        )
        .bind(id)
        .bind(user_id)
        .bind(asset.asset_class.as_str())
        .bind(&asset.make)
        .bind(&asset.model)
        .bind(asset.year)
        .bind(&asset.metadata)
        .bind(asset.purchase_price)
        .bind(liquidity_tier.as_str())
        .bind(asset_behavior.as_str())
        .bind(now)
        .execute(&self.pool)
        .await
        .map_err(AssetError::store)?;
        load_asset(&self.pool, user_id, Some(id))
            .await?
            .ok_or(AssetError::NotFound("asset"))
    }

    async fn delete_asset(&self, user_id: Uuid, asset_id: Uuid) -> Result<bool, AssetError> {
        let result = sqlx::query("DELETE FROM assets WHERE user_id = $1::uuid AND id = $2")
            .bind(user_id)
            .bind(asset_id)
            .execute(&self.pool)
            .await
            .map_err(AssetError::store)?;
        Ok(result.rows_affected() > 0)
    }

    async fn record_valuation(
        &self,
        user_id: Uuid,
        asset_id: Uuid,
        band: &MarketBand,
        valued_at: DateTime<Utc>,
    ) -> Result<Option<AssetRecord>, AssetError> {
        let source_urls = serde_json::to_value(&band.source_urls).map_err(AssetError::store)?;
        let mut tx = self.pool.begin().await.map_err(AssetError::store)?;
        let exists: Option<(Uuid,)> =
            sqlx::query_as("SELECT id FROM assets WHERE user_id = $1::uuid AND id = $2 FOR UPDATE")
                .bind(user_id)
                .bind(asset_id)
                .fetch_optional(&mut *tx)
                .await
                .map_err(AssetError::store)?;
        if exists.is_none() {
            tx.rollback().await.map_err(AssetError::store)?;
            return Ok(None);
        }
        sqlx::query(
            "INSERT INTO asset_valuations \
             (user_id, asset_id, valued_at, low, median, high, sample_count, source_urls) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6, $7, $8)",
        )
        .bind(user_id)
        .bind(asset_id)
        .bind(valued_at)
        .bind(band.low)
        .bind(band.median)
        .bind(band.high)
        .bind(i32::try_from(band.sample_count).unwrap_or(i32::MAX))
        .bind(source_urls)
        .execute(&mut *tx)
        .await
        .map_err(AssetError::store)?;
        sqlx::query(
            "UPDATE assets SET market_value_low = $3, market_value_median = $4, \
             market_value_high = $5, last_valued_at = $6, updated_at = $6 \
             WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(asset_id)
        .bind(band.low)
        .bind(band.median)
        .bind(band.high)
        .bind(valued_at)
        .execute(&mut *tx)
        .await
        .map_err(AssetError::store)?;
        tx.commit().await.map_err(AssetError::store)?;
        load_asset(&self.pool, user_id, Some(asset_id)).await
    }

    async fn insert_schedule(
        &self,
        user_id: Uuid,
        asset_id: Uuid,
        schedule: NewMaintenance,
    ) -> Result<MaintenanceSchedule, AssetError> {
        let id = Uuid::new_v4();
        let row: Option<(Uuid,)> = sqlx::query_as(
            "INSERT INTO asset_maintenance_schedules \
             (id, user_id, asset_id, task_name, interval_km, interval_days, next_due_date) \
             VALUES ($1, $2, $3, $4, $5, $6, $7) \
             RETURNING id",
        )
        .bind(id)
        .bind(user_id)
        .bind(asset_id)
        .bind(&schedule.task_name)
        .bind(schedule.interval_km)
        .bind(schedule.interval_days)
        .bind(schedule.next_due_date)
        .fetch_optional(&self.pool)
        .await
        .map_err(AssetError::store)?;
        if row.is_none() {
            return Err(AssetError::NotFound("asset"));
        }
        Ok(MaintenanceSchedule {
            id,
            asset_id,
            task_name: schedule.task_name,
            interval_km: schedule.interval_km,
            interval_days: schedule.interval_days,
            next_due_date: schedule.next_due_date,
        })
    }

    async fn list_schedules(&self, user_id: Uuid) -> Result<Vec<MaintenanceDue>, AssetError> {
        fetch_schedules(&self.pool, user_id, None).await
    }

    async fn insert_goal(
        &self,
        user_id: Uuid,
        goal: NewAssetGoal,
        now: DateTime<Utc>,
    ) -> Result<AssetGoalRecord, AssetError> {
        let row: GoalRow = sqlx::query_as(
            "INSERT INTO asset_goals \
             (user_id, target_title, trade_in_asset_id, target_median_price, \
              safe_to_buy_verdict, guardrail_report, created_at, updated_at) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6, $7, $7) \
             RETURNING id, user_id, target_title, trade_in_asset_id, target_median_price, \
                       safe_to_buy_verdict, guardrail_report, created_at, updated_at",
        )
        .bind(user_id)
        .bind(&goal.target_title)
        .bind(goal.trade_in_asset_id)
        .bind(goal.target_median_price)
        .bind(&goal.safe_to_buy_verdict)
        .bind(&goal.guardrail_report)
        .bind(now)
        .fetch_one(&self.pool)
        .await
        .map_err(AssetError::store)?;
        Ok(AssetGoalRecord::from(row))
    }

    async fn list_goals(&self, user_id: Uuid) -> Result<Vec<AssetGoalRecord>, AssetError> {
        let rows: Vec<GoalRow> = sqlx::query_as(
            "SELECT id, user_id, target_title, trade_in_asset_id, target_median_price, \
             safe_to_buy_verdict, guardrail_report, created_at, updated_at \
             FROM asset_goals WHERE user_id = $1::uuid \
             ORDER BY created_at DESC, id DESC",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(AssetError::store)?;
        Ok(rows.into_iter().map(AssetGoalRecord::from).collect())
    }

    async fn delete_goal(&self, user_id: Uuid, goal_id: Uuid) -> Result<bool, AssetError> {
        let result = sqlx::query("DELETE FROM asset_goals WHERE user_id = $1::uuid AND id = $2")
            .bind(user_id)
            .bind(goal_id)
            .execute(&self.pool)
            .await
            .map_err(AssetError::store)?;
        Ok(result.rows_affected() > 0)
    }

    async fn link_transaction(
        &self,
        user_id: Uuid,
        asset_id: Uuid,
        transaction_id: Uuid,
        expense_type: &str,
    ) -> Result<bool, AssetError> {
        let row: Option<(Uuid,)> = sqlx::query_as(
            "UPDATE transactions SET asset_id = $2, asset_expense_type = $4, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $3 AND direction = 'debit' AND asset_id IS NULL \
             RETURNING id",
        )
        .bind(user_id)
        .bind(asset_id)
        .bind(transaction_id)
        .bind(expense_type)
        .fetch_optional(&self.pool)
        .await
        .map_err(AssetError::store)?;
        Ok(row.is_some())
    }

    async fn list_unlinked_debits(
        &self,
        user_id: Uuid,
        since: DateTime<Utc>,
    ) -> Result<Vec<ExpenseCandidate>, AssetError> {
        #[derive(sqlx::FromRow)]
        struct CandidateRow {
            id: Uuid,
            merchant: Option<String>,
            counterparty: Option<String>,
            note: Option<String>,
            amount: Decimal,
            created_at: DateTime<Utc>,
        }
        let rows: Vec<CandidateRow> = sqlx::query_as(
            "SELECT id, merchant, counterparty, note, \
             COALESCE(egp_equivalent, amount) AS amount, created_at \
             FROM transactions \
             WHERE user_id = $1::uuid AND direction = 'debit' AND asset_id IS NULL \
               AND created_at >= $2 \
             ORDER BY created_at DESC, id DESC",
        )
        .bind(user_id)
        .bind(since)
        .fetch_all(&self.pool)
        .await
        .map_err(AssetError::store)?;
        Ok(rows
            .into_iter()
            .map(|row| ExpenseCandidate {
                id: row.id,
                merchant: row.merchant,
                counterparty: row.counterparty,
                note: row.note,
                amount: row.amount,
                created_at: row.created_at,
            })
            .collect())
    }

    async fn account_totals(&self, user_id: Uuid) -> Result<AccountTotals, AssetError> {
        #[derive(sqlx::FromRow)]
        struct TotalsRow {
            liquid_cash: Decimal,
            business_runway: Decimal,
        }
        let row: TotalsRow = sqlx::query_as(
            "SELECT \
             COALESCE(SUM(CASE WHEN account_type IN ('cash', 'bank', 'wallet', 'investment') \
               THEN balance ELSE 0 END), 0)::numeric AS liquid_cash, \
             COALESCE(SUM(CASE WHEN account_type = 'business' THEN balance ELSE 0 END), 0)::numeric \
               AS business_runway \
             FROM accounts WHERE user_id = $1::uuid",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(AssetError::store)?;
        Ok(AccountTotals {
            liquid_cash: row.liquid_cash,
            business_runway: row.business_runway,
        })
    }
}
