//! `finance_recurring_schedules` repository (72h pre-charge alerts, T-P5-05).

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::finance::ports::{
    NewRecurringSchedule, RecurringPayOutcome, RecurringPayment, RecurringSchedule,
    RecurringScheduleRepository,
};
use lifeos_application::finance::FinanceError;
use lifeos_domain::finance::money::Currency;
use lifeos_domain::finance::recurring::Cadence;
use rust_decimal::Decimal;
use sqlx::PgPool;
use uuid::Uuid;

use super::transaction_repo::fetch_transaction;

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
#[allow(clippy::too_many_lines)]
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

    async fn find(
        &self,
        user_id: Uuid,
        schedule_id: Uuid,
    ) -> Result<Option<RecurringSchedule>, FinanceError> {
        let row: Option<ScheduleRow> = sqlx::query_as(
            "SELECT id, direction, title, amount, currency, account_id, cadence, anchor_date, \
                    next_due_date, alert_lead_hours, active \
             FROM finance_recurring_schedules WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(schedule_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        row.map(RecurringSchedule::try_from).transpose()
    }

    async fn update(
        &self,
        user_id: Uuid,
        schedule: &RecurringSchedule,
    ) -> Result<Option<RecurringSchedule>, FinanceError> {
        let row: Option<ScheduleRow> = sqlx::query_as(
            "UPDATE finance_recurring_schedules \
             SET direction = $3, title = $4, amount = $5, currency = $6, account_id = $7, \
                 cadence = $8, anchor_date = $9, next_due_date = $10, alert_lead_hours = $11, \
                 active = $12, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2 \
             RETURNING id, direction, title, amount, currency, account_id, cadence, anchor_date, \
                       next_due_date, alert_lead_hours, active",
        )
        .bind(user_id)
        .bind(schedule.id)
        .bind(&schedule.direction)
        .bind(&schedule.title)
        .bind(schedule.amount)
        .bind(schedule.currency.as_char3())
        .bind(schedule.account_id)
        .bind(schedule.cadence.as_str())
        .bind(schedule.anchor_date)
        .bind(schedule.next_due_date)
        .bind(schedule.alert_lead_hours)
        .bind(schedule.active)
        .fetch_optional(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        row.map(RecurringSchedule::try_from).transpose()
    }

    async fn delete(&self, user_id: Uuid, schedule_id: Uuid) -> Result<bool, FinanceError> {
        let result = sqlx::query(
            "DELETE FROM finance_recurring_schedules WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(schedule_id)
        .execute(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        Ok(result.rows_affected() > 0)
    }

    #[allow(clippy::too_many_lines)]
    async fn pay(
        &self,
        user_id: Uuid,
        schedule_id: Uuid,
        payment: &RecurringPayment,
        occurred_at: DateTime<Utc>,
    ) -> Result<RecurringPayOutcome, FinanceError> {
        let mut db = self.pool.begin().await.map_err(FinanceError::store)?;
        let locked: Option<ScheduleRow> = sqlx::query_as(
            "SELECT id, direction, title, amount, currency, account_id, cadence, anchor_date, \
                    next_due_date, alert_lead_hours, active \
             FROM finance_recurring_schedules \
             WHERE user_id = $1::uuid AND id = $2 FOR UPDATE",
        )
        .bind(user_id)
        .bind(schedule_id)
        .fetch_optional(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        let Some(current_row) = locked else {
            db.rollback().await.map_err(FinanceError::store)?;
            return Err(FinanceError::NotFound("recurring_schedule"));
        };
        let current_schedule = RecurringSchedule::try_from(ScheduleRow {
            id: current_row.id,
            direction: current_row.direction.clone(),
            title: current_row.title.clone(),
            amount: current_row.amount,
            currency: current_row.currency.clone(),
            account_id: current_row.account_id,
            cadence: current_row.cadence.clone(),
            anchor_date: current_row.anchor_date,
            next_due_date: current_row.next_due_date,
            alert_lead_hours: current_row.alert_lead_hours,
            active: current_row.active,
        })?;

        let existing: Option<(Uuid,)> = sqlx::query_as(
            "SELECT id FROM transactions WHERE user_id = $1::uuid AND idempotency_key = $2",
        )
        .bind(user_id)
        .bind(&payment.idempotency_key)
        .fetch_optional(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        if let Some((existing_id,)) = existing {
            db.rollback().await.map_err(FinanceError::store)?;
            let transaction = fetch_transaction(&self.pool, user_id, existing_id)
                .await?
                .ok_or_else(|| FinanceError::store("recurring pay replay lost its transaction"))?;
            return Ok(RecurringPayOutcome {
                schedule: current_schedule,
                transaction,
                replayed: true,
            });
        }

        let account_currency: Option<String> = sqlx::query_scalar(
            "SELECT currency FROM accounts WHERE user_id = $1::uuid AND id = $2 FOR UPDATE",
        )
        .bind(user_id)
        .bind(payment.account_id)
        .fetch_optional(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        let Some(account_currency) = account_currency else {
            db.rollback().await.map_err(FinanceError::store)?;
            return Err(FinanceError::NotFound("account"));
        };
        let account_currency =
            Currency::parse_char3(&account_currency).map_err(FinanceError::store)?;
        if account_currency != payment.currency {
            db.rollback().await.map_err(FinanceError::store)?;
            return Err(FinanceError::CurrencyMismatch {
                amount: payment.currency,
                account: account_currency,
            });
        }

        let transaction_id = Uuid::new_v4();
        let inserted: Option<(Uuid,)> = sqlx::query_as(
            "INSERT INTO transactions \
             (id, user_id, account_id, direction, amount, currency, balance_amount, merchant, \
              note, source, triage_status, impulse_flag, idempotency_key, created_at, updated_at) \
             VALUES ($1, $2::uuid, $3, $4, $5, $6, $5, $7, $8, 'recurring', 'confirmed', FALSE, \
                     $9, $10, $10) \
             ON CONFLICT (user_id, idempotency_key) DO NOTHING \
             RETURNING id",
        )
        .bind(transaction_id)
        .bind(user_id)
        .bind(payment.account_id)
        .bind(payment.direction.as_str())
        .bind(payment.amount)
        .bind(payment.currency.as_char3())
        .bind(&current_row.title)
        .bind(&payment.note)
        .bind(&payment.idempotency_key)
        .bind(occurred_at)
        .fetch_optional(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        let Some((transaction_id,)) = inserted else {
            db.rollback().await.map_err(FinanceError::store)?;
            let existing: Option<(Uuid,)> = sqlx::query_as(
                "SELECT id FROM transactions WHERE user_id = $1::uuid AND idempotency_key = $2",
            )
            .bind(user_id)
            .bind(&payment.idempotency_key)
            .fetch_optional(&self.pool)
            .await
            .map_err(FinanceError::store)?;
            let Some((existing_id,)) = existing else {
                return Err(FinanceError::store(
                    "recurring pay conflict lost its transaction",
                ));
            };
            let transaction = fetch_transaction(&self.pool, user_id, existing_id)
                .await?
                .ok_or_else(|| FinanceError::store("recurring pay replay lost its transaction"))?;
            return Ok(RecurringPayOutcome {
                schedule: current_schedule,
                transaction,
                replayed: true,
            });
        };

        let delta = payment.direction.signed_delta(payment.amount);
        let account_updated = sqlx::query(
            "UPDATE accounts SET balance = balance + $3, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(payment.account_id)
        .bind(delta)
        .execute(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        if account_updated.rows_affected() != 1 {
            db.rollback().await.map_err(FinanceError::store)?;
            return Err(FinanceError::NotFound("account"));
        }
        let updated_row: ScheduleRow = sqlx::query_as(
            "UPDATE finance_recurring_schedules \
             SET next_due_date = $3, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2 \
             RETURNING id, direction, title, amount, currency, account_id, cadence, anchor_date, \
                       next_due_date, alert_lead_hours, active",
        )
        .bind(user_id)
        .bind(schedule_id)
        .bind(payment.next_due_date)
        .fetch_one(&mut *db)
        .await
        .map_err(FinanceError::store)?;
        db.commit().await.map_err(FinanceError::store)?;
        let transaction = fetch_transaction(&self.pool, user_id, transaction_id)
            .await?
            .ok_or_else(|| FinanceError::store("recurring payment transaction disappeared"))?;
        Ok(RecurringPayOutcome {
            schedule: RecurringSchedule::try_from(updated_row)?,
            transaction,
            replayed: false,
        })
    }

    async fn count_due(&self, user_id: Uuid, through: NaiveDate) -> Result<i64, FinanceError> {
        sqlx::query_scalar::<_, i64>(
            "SELECT COUNT(*) FROM finance_recurring_schedules \
             WHERE user_id = $1::uuid AND active = TRUE AND next_due_date <= $2",
        )
        .bind(user_id)
        .bind(through)
        .fetch_one(&self.pool)
        .await
        .map_err(FinanceError::store)
    }
}
