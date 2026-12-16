//! `health_lab_results` repository for the smart medication protocol engine
//! (TASK-304A, Doc 07 §2); every statement is tenanted on `user_id`.

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::health_habits::ports::{
    LabResultRepository, NewLabResult, UpdateLabResult,
};
use lifeos_application::health_habits::HealthError;
use lifeos_domain::health_habits::LabResult;
use rust_decimal::Decimal;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed lab-result adapter, tenanted on every statement.
pub struct PgLabResultRepository {
    pool: PgPool,
}

impl PgLabResultRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct LabResultRow {
    id: Uuid,
    panel_name: Option<String>,
    biomarker_key: String,
    value: Option<Decimal>,
    unit: Option<String>,
    ref_low: Option<Decimal>,
    ref_high: Option<Decimal>,
    tested_at: Option<DateTime<Utc>>,
    next_due_date: Option<NaiveDate>,
    notes: Option<String>,
}

impl From<LabResultRow> for LabResult {
    fn from(row: LabResultRow) -> Self {
        Self {
            id: row.id,
            panel_name: row.panel_name,
            biomarker_key: row.biomarker_key,
            value: row.value,
            unit: row.unit,
            ref_low: row.ref_low,
            ref_high: row.ref_high,
            tested_at: row.tested_at,
            next_due_date: row.next_due_date,
            notes: row.notes,
        }
    }
}

#[async_trait]
impl LabResultRepository for PgLabResultRepository {
    async fn create(&self, user_id: Uuid, new: &NewLabResult) -> Result<LabResult, HealthError> {
        let row: LabResultRow = sqlx::query_as(
            "INSERT INTO health_lab_results (user_id, panel_name, biomarker_key, value, unit, ref_low, ref_high, tested_at, next_due_date, notes) VALUES ($1::uuid, $2, $3, $4, $5, $6, $7, $8, $9, $10) RETURNING id, panel_name, biomarker_key, value, unit, ref_low, ref_high, tested_at, next_due_date, notes",
        )
        .bind(user_id)
        .bind(new.panel_name.as_deref())
        .bind(&new.biomarker_key)
        .bind(new.value)
        .bind(new.unit.as_deref())
        .bind(new.ref_low)
        .bind(new.ref_high)
        .bind(new.tested_at)
        .bind(new.next_due_date)
        .bind(new.notes.as_deref())
        .fetch_one(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(LabResult::from(row))
    }

    async fn list(
        &self,
        user_id: Uuid,
        biomarker_key: Option<&str>,
        panel_name: Option<&str>,
    ) -> Result<Vec<LabResult>, HealthError> {
        let rows: Vec<LabResultRow> = sqlx::query_as(
            "SELECT id, panel_name, biomarker_key, value, unit, ref_low, ref_high, tested_at, next_due_date, notes FROM health_lab_results WHERE user_id = $1::uuid AND ($2::text IS NULL OR biomarker_key = $2) AND ($3::text IS NULL OR panel_name = $3) ORDER BY tested_at DESC NULLS LAST, created_at DESC, id DESC",
        )
        .bind(user_id)
        .bind(biomarker_key)
        .bind(panel_name)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(rows.into_iter().map(LabResult::from).collect())
    }

    async fn find(&self, user_id: Uuid, lab_id: Uuid) -> Result<Option<LabResult>, HealthError> {
        let row: Option<LabResultRow> = sqlx::query_as(
            "SELECT id, panel_name, biomarker_key, value, unit, ref_low, ref_high, tested_at, next_due_date, notes FROM health_lab_results WHERE user_id = $1::uuid AND id = $2::uuid",
        )
        .bind(user_id)
        .bind(lab_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(row.map(LabResult::from))
    }

    async fn update(
        &self,
        user_id: Uuid,
        lab_id: Uuid,
        changes: &UpdateLabResult,
    ) -> Result<LabResult, HealthError> {
        let row: Option<LabResultRow> = sqlx::query_as(
            "UPDATE health_lab_results SET panel_name = CASE WHEN $3::boolean THEN $4 ELSE panel_name END, biomarker_key = COALESCE($5, biomarker_key), value = CASE WHEN $6::boolean THEN $7 ELSE value END, unit = CASE WHEN $8::boolean THEN $9 ELSE unit END, ref_low = CASE WHEN $10::boolean THEN $11 ELSE ref_low END, ref_high = CASE WHEN $12::boolean THEN $13 ELSE ref_high END, tested_at = CASE WHEN $14::boolean THEN $15 ELSE tested_at END, next_due_date = CASE WHEN $16::boolean THEN $17 ELSE next_due_date END, notes = CASE WHEN $18::boolean THEN $19 ELSE notes END WHERE user_id = $1::uuid AND id = $2::uuid RETURNING id, panel_name, biomarker_key, value, unit, ref_low, ref_high, tested_at, next_due_date, notes",
        )
        .bind(user_id)
        .bind(lab_id)
        .bind(changes.panel_name.is_some())
        .bind(changes.panel_name.as_ref().and_then(|value| value.as_deref()))
        .bind(changes.biomarker_key.as_deref())
        .bind(changes.value.is_some())
        .bind(changes.value.flatten())
        .bind(changes.unit.is_some())
        .bind(changes.unit.as_ref().and_then(|value| value.as_deref()))
        .bind(changes.ref_low.is_some())
        .bind(changes.ref_low.flatten())
        .bind(changes.ref_high.is_some())
        .bind(changes.ref_high.flatten())
        .bind(changes.tested_at.is_some())
        .bind(changes.tested_at.flatten())
        .bind(changes.next_due_date.is_some())
        .bind(changes.next_due_date.flatten())
        .bind(changes.notes.is_some())
        .bind(changes.notes.as_ref().and_then(|value| value.as_deref()))
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        let Some(row) = row else {
            return Err(HealthError::NotFound("lab result"));
        };
        Ok(LabResult::from(row))
    }

    async fn delete(&self, user_id: Uuid, lab_id: Uuid) -> Result<bool, HealthError> {
        let deleted: Option<(Uuid,)> = sqlx::query_as(
            "DELETE FROM health_lab_results WHERE user_id = $1::uuid AND id = $2::uuid RETURNING id",
        )
        .bind(user_id)
        .bind(lab_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(deleted.is_some())
    }
}
