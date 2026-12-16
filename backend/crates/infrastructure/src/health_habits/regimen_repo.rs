//! `health_regimens` repository for the smart medication protocol engine
//! (TASK-304A, Doc 07 §2); every statement is tenanted on `user_id`.

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::health_habits::ports::{
    NewRegimen, RegimenRepository, StockDecrement, UpdateRegimen,
};
use lifeos_application::health_habits::HealthError;
use lifeos_domain::health_habits::{
    FoodRule, Regimen, RegimenType, TimingAnchor, DEFAULT_REFILL_THRESHOLD_DAYS,
};
use rust_decimal::Decimal;
use sqlx::{PgConnection, PgPool};
use uuid::Uuid;

/// SQLx-backed regimen adapter, tenanted on every statement.
pub struct PgRegimenRepository {
    pool: PgPool,
}

impl PgRegimenRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct RegimenRow {
    id: Uuid,
    name: String,
    regimen_type: String,
    active_ingredients: Vec<String>,
    dosage_amount: Option<Decimal>,
    dosage_unit: Option<String>,
    timing_anchor: Option<String>,
    food_rule: Option<String>,
    fasted_buffer_min: Option<i16>,
    brand_consistency_required: bool,
    pills_remaining: Option<i16>,
    pack_size: Option<i16>,
    refill_threshold_days: Option<i16>,
    estimated_pack_cost_egp: Option<Decimal>,
    primary_category_id: Option<Uuid>,
    active: bool,
    created_at: DateTime<Utc>,
}

#[derive(sqlx::FromRow)]
struct ScopedRegimenRow {
    user_id: Uuid,
    id: Uuid,
    name: String,
    regimen_type: String,
    active_ingredients: Vec<String>,
    dosage_amount: Option<Decimal>,
    dosage_unit: Option<String>,
    timing_anchor: Option<String>,
    food_rule: Option<String>,
    fasted_buffer_min: Option<i16>,
    brand_consistency_required: bool,
    pills_remaining: Option<i16>,
    pack_size: Option<i16>,
    refill_threshold_days: Option<i16>,
    estimated_pack_cost_egp: Option<Decimal>,
    primary_category_id: Option<Uuid>,
    active: bool,
    created_at: DateTime<Utc>,
}

impl ScopedRegimenRow {
    fn into_regimen(self) -> Result<Regimen, HealthError> {
        Regimen::try_from(RegimenRow {
            id: self.id,
            name: self.name,
            regimen_type: self.regimen_type,
            active_ingredients: self.active_ingredients,
            dosage_amount: self.dosage_amount,
            dosage_unit: self.dosage_unit,
            timing_anchor: self.timing_anchor,
            food_rule: self.food_rule,
            fasted_buffer_min: self.fasted_buffer_min,
            brand_consistency_required: self.brand_consistency_required,
            pills_remaining: self.pills_remaining,
            pack_size: self.pack_size,
            refill_threshold_days: self.refill_threshold_days,
            estimated_pack_cost_egp: self.estimated_pack_cost_egp,
            primary_category_id: self.primary_category_id,
            active: self.active,
            created_at: self.created_at,
        })
    }
}

fn parse_regimen_type(raw: &str) -> Result<RegimenType, HealthError> {
    RegimenType::parse(raw)
        .ok_or_else(|| HealthError::store(format!("unknown regimen_type in storage: {raw}")))
}

fn parse_anchor(raw: &str) -> Result<TimingAnchor, HealthError> {
    TimingAnchor::parse(raw)
        .ok_or_else(|| HealthError::store(format!("unknown timing_anchor in storage: {raw}")))
}

fn parse_food_rule(raw: &str) -> Result<FoodRule, HealthError> {
    FoodRule::parse(raw)
        .ok_or_else(|| HealthError::store(format!("unknown food_rule in storage: {raw}")))
}

impl TryFrom<RegimenRow> for Regimen {
    type Error = HealthError;

    fn try_from(row: RegimenRow) -> Result<Self, Self::Error> {
        Ok(Self {
            id: row.id,
            name: row.name,
            regimen_type: parse_regimen_type(&row.regimen_type)?,
            active_ingredients: row.active_ingredients,
            dosage_amount: row.dosage_amount,
            dosage_unit: row.dosage_unit,
            timing_anchor: row.timing_anchor.as_deref().map(parse_anchor).transpose()?,
            food_rule: row.food_rule.as_deref().map(parse_food_rule).transpose()?,
            fasted_buffer_min: row.fasted_buffer_min,
            brand_consistency_required: row.brand_consistency_required,
            pills_remaining: row.pills_remaining,
            pack_size: row.pack_size,
            refill_threshold_days: row.refill_threshold_days,
            estimated_pack_cost_egp: row.estimated_pack_cost_egp,
            primary_category_id: row.primary_category_id,
            active: row.active,
            created_at: row.created_at,
        })
    }
}

async fn acquire_stock_lock(conn: &mut PgConnection, user_id: Uuid) -> Result<(), HealthError> {
    let key = format!("regimen_stock:{user_id}");
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(key)
        .execute(&mut *conn)
        .await
        .map_err(HealthError::store)?;
    Ok(())
}

fn clean_value(raw: Option<&str>) -> Option<String> {
    raw.map(str::trim)
        .filter(|value| !value.is_empty())
        .map(str::to_owned)
}

#[async_trait]
impl RegimenRepository for PgRegimenRepository {
    async fn category_owned(&self, user_id: Uuid, category_id: Uuid) -> Result<bool, HealthError> {
        let owned: Option<(bool,)> = sqlx::query_as(
            "SELECT EXISTS(SELECT 1 FROM life_categories \
             WHERE user_id = $1::uuid AND id = $2::uuid)",
        )
        .bind(user_id)
        .bind(category_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(owned.is_some_and(|(exists,)| exists))
    }

    async fn user_timezone(&self, user_id: Uuid) -> Result<String, HealthError> {
        let timezone: Option<(String,)> =
            sqlx::query_as("SELECT timezone FROM users WHERE id = $1::uuid")
                .bind(user_id)
                .fetch_optional(&self.pool)
                .await
                .map_err(HealthError::store)?;
        Ok(timezone
            .map(|(value,)| value)
            .filter(|value| !value.trim().is_empty())
            .unwrap_or_else(|| "UTC".to_owned()))
    }

    async fn create(&self, user_id: Uuid, new: &NewRegimen) -> Result<Regimen, HealthError> {
        let row: RegimenRow = sqlx::query_as(
            "INSERT INTO health_regimens (user_id, name, regimen_type, active_ingredients, dosage_amount, dosage_unit, timing_anchor, food_rule, fasted_buffer_min, brand_consistency_required, pills_remaining, pack_size, refill_threshold_days, estimated_pack_cost_egp, primary_category_id, active) VALUES ($1::uuid, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16) RETURNING id, name, regimen_type, active_ingredients, dosage_amount, dosage_unit, timing_anchor, food_rule, fasted_buffer_min, brand_consistency_required, pills_remaining, pack_size, refill_threshold_days, estimated_pack_cost_egp, primary_category_id, active, created_at",
        )
        .bind(user_id)
        .bind(new.name.trim())
        .bind(new.regimen_type.as_str())
        .bind(&new.active_ingredients)
        .bind(new.dosage_amount)
        .bind(clean_value(new.dosage_unit.as_deref()))
        .bind(new.timing_anchor.map(TimingAnchor::as_str))
        .bind(new.food_rule.map(FoodRule::as_str))
        .bind(new.fasted_buffer_min)
        .bind(new.brand_consistency_required)
        .bind(new.pills_remaining)
        .bind(new.pack_size)
        .bind(new.refill_threshold_days)
        .bind(new.estimated_pack_cost_egp)
        .bind(new.primary_category_id)
        .bind(new.active)
        .fetch_one(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Regimen::try_from(row)
    }

    async fn list(&self, user_id: Uuid, active_only: bool) -> Result<Vec<Regimen>, HealthError> {
        let rows: Vec<RegimenRow> = sqlx::query_as(
            "SELECT id, name, regimen_type, active_ingredients, dosage_amount, dosage_unit, timing_anchor, food_rule, fasted_buffer_min, brand_consistency_required, pills_remaining, pack_size, refill_threshold_days, estimated_pack_cost_egp, primary_category_id, active, created_at FROM health_regimens WHERE user_id = $1::uuid AND ($2::boolean = FALSE OR active = TRUE) ORDER BY created_at DESC, id DESC",
        )
        .bind(user_id)
        .bind(active_only)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;
        rows.into_iter().map(Regimen::try_from).collect()
    }

    async fn find(&self, user_id: Uuid, regimen_id: Uuid) -> Result<Option<Regimen>, HealthError> {
        let row: Option<RegimenRow> = sqlx::query_as(
            "SELECT id, name, regimen_type, active_ingredients, dosage_amount, dosage_unit, timing_anchor, food_rule, fasted_buffer_min, brand_consistency_required, pills_remaining, pack_size, refill_threshold_days, estimated_pack_cost_egp, primary_category_id, active, created_at FROM health_regimens WHERE user_id = $1::uuid AND id = $2::uuid",
        )
        .bind(user_id)
        .bind(regimen_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        row.map(Regimen::try_from).transpose()
    }

    async fn update(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        changes: &UpdateRegimen,
    ) -> Result<Regimen, HealthError> {
        // Serialize with stock decrements/restocks under the per-user stock
        // advisory lock and merge inside one transaction so a concurrent
        // Taken log can never be overwritten by a stale full-row write.
        let mut tx = self.pool.begin().await.map_err(HealthError::store)?;
        acquire_stock_lock(&mut tx, user_id).await?;
        let current_row: Option<RegimenRow> = sqlx::query_as(
            "SELECT id, name, regimen_type, active_ingredients, dosage_amount, dosage_unit, timing_anchor, food_rule, fasted_buffer_min, brand_consistency_required, pills_remaining, pack_size, refill_threshold_days, estimated_pack_cost_egp, primary_category_id, active, created_at FROM health_regimens WHERE user_id = $1::uuid AND id = $2::uuid FOR UPDATE",
        )
        .bind(user_id)
        .bind(regimen_id)
        .fetch_optional(&mut *tx)
        .await
        .map_err(HealthError::store)?;
        let Some(current_row) = current_row else {
            let _ = tx.rollback().await;
            return Err(HealthError::NotFound("regimen"));
        };
        let current = Regimen::try_from(current_row)?;
        let name = changes
            .name
            .as_deref()
            .map(str::trim)
            .filter(|value| !value.is_empty())
            .map_or_else(|| current.name.clone(), str::to_owned);
        let regimen_type = changes.regimen_type.unwrap_or(current.regimen_type);
        let active_ingredients = changes
            .active_ingredients
            .clone()
            .unwrap_or_else(|| current.active_ingredients.clone());
        let dosage_amount = changes.dosage_amount.unwrap_or(current.dosage_amount);
        let dosage_unit = match &changes.dosage_unit {
            Some(value) => clean_value(value.as_deref()),
            None => current.dosage_unit.clone(),
        };
        let timing_anchor = changes.timing_anchor.unwrap_or(current.timing_anchor);
        let food_rule = changes.food_rule.unwrap_or(current.food_rule);
        let fasted_buffer_min = changes
            .fasted_buffer_min
            .unwrap_or(current.fasted_buffer_min);
        let brand_consistency_required = changes
            .brand_consistency_required
            .unwrap_or(current.brand_consistency_required);
        let pills_remaining = changes.pills_remaining.unwrap_or(current.pills_remaining);
        let pack_size = changes.pack_size.unwrap_or(current.pack_size);
        let refill_threshold_days = changes
            .refill_threshold_days
            .unwrap_or(current.refill_threshold_days);
        let estimated_pack_cost_egp = changes
            .estimated_pack_cost_egp
            .unwrap_or(current.estimated_pack_cost_egp);
        let primary_category_id = changes
            .primary_category_id
            .unwrap_or(current.primary_category_id);
        let active = changes.active.unwrap_or(current.active);

        let row: RegimenRow = sqlx::query_as(
            "UPDATE health_regimens SET name = $3, regimen_type = $4, active_ingredients = $5, dosage_amount = $6, dosage_unit = $7, timing_anchor = $8, food_rule = $9, fasted_buffer_min = $10, brand_consistency_required = $11, pills_remaining = $12, pack_size = $13, refill_threshold_days = $14, estimated_pack_cost_egp = $15, primary_category_id = $16, active = $17, updated_at = NOW() WHERE user_id = $1::uuid AND id = $2::uuid RETURNING id, name, regimen_type, active_ingredients, dosage_amount, dosage_unit, timing_anchor, food_rule, fasted_buffer_min, brand_consistency_required, pills_remaining, pack_size, refill_threshold_days, estimated_pack_cost_egp, primary_category_id, active, created_at",
        )
        .bind(user_id)
        .bind(regimen_id)
        .bind(name)
        .bind(regimen_type.as_str())
        .bind(&active_ingredients)
        .bind(dosage_amount)
        .bind(dosage_unit)
        .bind(timing_anchor.map(TimingAnchor::as_str))
        .bind(food_rule.map(FoodRule::as_str))
        .bind(fasted_buffer_min)
        .bind(brand_consistency_required)
        .bind(pills_remaining)
        .bind(pack_size)
        .bind(refill_threshold_days)
        .bind(estimated_pack_cost_egp)
        .bind(primary_category_id)
        .bind(active)
        .fetch_one(&mut *tx)
        .await
        .map_err(HealthError::store)?;
        tx.commit().await.map_err(HealthError::store)?;
        Regimen::try_from(row)
    }

    async fn deactivate(&self, user_id: Uuid, regimen_id: Uuid) -> Result<bool, HealthError> {
        let mut tx = self.pool.begin().await.map_err(HealthError::store)?;
        acquire_stock_lock(&mut tx, user_id).await?;
        let updated: Option<(Uuid,)> = sqlx::query_as(
            "UPDATE health_regimens SET active = FALSE, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2::uuid RETURNING id",
        )
        .bind(user_id)
        .bind(regimen_id)
        .fetch_optional(&mut *tx)
        .await
        .map_err(HealthError::store)?;
        tx.commit().await.map_err(HealthError::store)?;
        Ok(updated.is_some())
    }

    async fn decrement_stock(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
    ) -> Result<Option<StockDecrement>, HealthError> {
        let mut tx = self.pool.begin().await.map_err(HealthError::store)?;
        acquire_stock_lock(&mut tx, user_id).await?;
        let row: Option<(Option<i16>, Option<i16>)> = sqlx::query_as(
            "SELECT pills_remaining, refill_threshold_days FROM health_regimens \
             WHERE user_id = $1::uuid AND id = $2::uuid FOR UPDATE",
        )
        .bind(user_id)
        .bind(regimen_id)
        .fetch_optional(&mut *tx)
        .await
        .map_err(HealthError::store)?;
        let Some((pills_remaining, refill_threshold_days)) = row else {
            let _ = tx.rollback().await;
            return Ok(None);
        };
        let threshold = refill_threshold_days
            .unwrap_or(DEFAULT_REFILL_THRESHOLD_DAYS)
            .max(0);
        let remaining = pills_remaining.map(|current| if current > 0 { current - 1 } else { 0 });
        if let Some(next) = remaining {
            sqlx::query(
                "UPDATE health_regimens SET pills_remaining = $3, updated_at = NOW() \
                 WHERE user_id = $1::uuid AND id = $2::uuid",
            )
            .bind(user_id)
            .bind(regimen_id)
            .bind(next)
            .execute(&mut *tx)
            .await
            .map_err(HealthError::store)?;
        }
        tx.commit().await.map_err(HealthError::store)?;
        Ok(Some(StockDecrement {
            pills_remaining: remaining,
            refill_threshold_days: threshold,
            refill_due: remaining.is_some_and(|value| value <= threshold),
        }))
    }

    async fn restock(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        pills_added: i16,
    ) -> Result<Option<Regimen>, HealthError> {
        let row: Option<RegimenRow> = sqlx::query_as(
            "UPDATE health_regimens SET pills_remaining = LEAST(COALESCE(pills_remaining, 0) + $3, 32767), updated_at = NOW() WHERE user_id = $1::uuid AND id = $2::uuid RETURNING id, name, regimen_type, active_ingredients, dosage_amount, dosage_unit, timing_anchor, food_rule, fasted_buffer_min, brand_consistency_required, pills_remaining, pack_size, refill_threshold_days, estimated_pack_cost_egp, primary_category_id, active, created_at",
        )
        .bind(user_id)
        .bind(regimen_id)
        .bind(pills_added.max(0))
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        row.map(Regimen::try_from).transpose()
    }

    async fn list_active_critical_page(
        &self,
        after: Option<Uuid>,
        limit: i64,
    ) -> Result<Vec<(Uuid, Regimen)>, HealthError> {
        let rows: Vec<ScopedRegimenRow> = sqlx::query_as(
            "SELECT user_id, id, name, regimen_type, active_ingredients, dosage_amount, dosage_unit, timing_anchor, food_rule, fasted_buffer_min, brand_consistency_required, pills_remaining, pack_size, refill_threshold_days, estimated_pack_cost_egp, primary_category_id, active, created_at FROM health_regimens WHERE active = TRUE AND regimen_type = 'prescription_critical' AND ($1::uuid IS NULL OR id > $1::uuid) ORDER BY id ASC LIMIT $2",
        )
        .bind(after)
        .bind(limit)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;
        rows.into_iter()
            .map(|row| {
                let user_id = row.user_id;
                Ok((user_id, row.into_regimen()?))
            })
            .collect()
    }
}
