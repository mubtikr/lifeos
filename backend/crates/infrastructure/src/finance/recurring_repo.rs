//! `finance_recurring_schedules` repository (72h pre-charge alerts).

use async_trait::async_trait;
use chrono::NaiveDate;
use lifeos_application::finance::ports::{
    NewRecurringSchedule, RecurringSchedule, RecurringScheduleRepository,
};
use lifeos_application::finance::FinanceError;
use lifeos_domain::finance::money::Currency;
use lifeos_domain::finance::recurring::Cadence;
use rust_decimal::Decimal;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed recurring scheduler adapter.
pub struct PgRecurringScheduleRepository {
    pool: PgPool,
}

impl PgRecurringScheduleRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct ScheduleRow {
    id: Uuid,
    direction: String,
    title: String,
    amount: Decimal,
    currency: String,
    account_id: Option<Uuid>,
    cadence: String,
    anchor_date: NaiveDate,
    next_due_date: NaiveDate,
    alert_lead_hours: i16,
    active: bool,
}

impl TryFrom<ScheduleRow> for RecurringSchedule {
    type Error = FinanceError;

    fn try_from(row: ScheduleRow) -> Result<Self, Self::Error> {
        Ok(Self {
            id: row.id,
            direction: row.direction,
            title: row.title,
            amount: row.amount,
            currency: Currency::parse_char3(&row.currency).map_err(FinanceError::store)?,
            account_id: row.account_id,
            cadence: Cadence::parse(&row.cadence)
                .ok_or_else(|| FinanceError::store(format!("unknown cadence: {}", row.cadence)))?,
            anchor_date: row.anchor_date,
            next_due_date: row.next_due_date,
            alert_lead_hours: row.alert_lead_hours,
            active: row.active,
        })
    }
}

#[async_trait]
impl RecurringScheduleRepository for PgRecurringScheduleRepository {
    async fn create(
        &self,
        user_id: Uuid,
        new: &NewRecurringSchedule,
    ) -> Result<RecurringSchedule, FinanceError> {
        let row: ScheduleRow = sqlx::query_as(
            "INSERT INTO finance_recurring_schedules \
             (user_id, direction, title, amount, currency, account_id, cadence, anchor_date, \
              next_due_date, alert_lead_hours) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6, $7, $8, $9, $10) \
             RETURNING id, direction, title, amount, currency, account_id, cadence, anchor_date, \
                       next_due_date, alert_lead_hours, active",
        )
        .bind(user_id)
        .bind(&new.direction)
        .bind(&new.title)
        .bind(new.amount)
        .bind(new.currency.as_char3())
        .bind(new.account_id)
        .bind(new.cadence.as_str())
        .bind(new.anchor_date)
        .bind(new.next_due_date)
        .bind(new.alert_lead_hours)
        .fetch_one(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        RecurringSchedule::try_from(row)
    }

    async fn list(&self, user_id: Uuid) -> Result<Vec<RecurringSchedule>, FinanceError> {
        let rows: Vec<ScheduleRow> = sqlx::query_as(
            "SELECT id, direction, title, amount, currency, account_id, cadence, anchor_date, \
                    next_due_date, alert_lead_hours, active \
             FROM finance_recurring_schedules \
             WHERE user_id = $1::uuid ORDER BY next_due_date, id",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        rows.into_iter().map(RecurringSchedule::try_from).collect()
    }
}
