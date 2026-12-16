//! `health_lab_results` repository for the smart medication protocol engine
//! (TASK-304A, Doc 07 §2); every statement is tenanted on `user_id`.

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::health_habits::ports::{LabResultRepository, NewLabResult};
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
        let row: LabResultRow = sqlx::query_as("INSERT INTO health_lab_results (user_id, panel_name, biomarker_key, value, unit, ref_low, ref_high, tested_at, next_due_date, notes) VALUES ($1::uuid, $2, $3, $4, $5, $6, $7, $8, $9, $10) RETURNING id, panel_name, biomarker_key, value, unit, ref_low, ref_high, tested_at, next_due_date, notes")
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
        let rows: Vec<LabResultRow> = sqlx::query_as("SELECT id, panel_name, biomarker_key, value, unit, ref_low, ref_high, tested_at, next_due_date, notes FROM health_lab_results WHERE user_id = $1::uuid AND ($2::text IS NULL OR biomarker_key = $2) AND ($3::text IS NULL OR panel_name = $3) ORDER BY tested_at DESC NULLS LAST, created_at DESC, id DESC")
        .bind(user_id)
        .bind(biomarker_key)
        .bind(panel_name)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(rows.into_iter().map(LabResult::from).collect())
    }
}
