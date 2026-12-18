//! PostgreSQL quota ledger + Weekly Life Review store (TASK-404).
//!
//! Every statement is tenant scoped by `user_id` (Doc 06 §2.4-10; Doc 08 §4
//! Rust laws). Rolling windows are resolved with static SQL interval literals.

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::ai_orchestrator::briefing::{BriefingRecord, WeeklyReviewRecord};
use lifeos_application::ai_orchestrator::ports::QuotaLedger;
use lifeos_domain::ai_orchestrator::cards::CoachCard;
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use lifeos_domain::ai_orchestrator::quota::{usage_pct, QuotaCaps, QuotaPurpose, QuotaWindow};
use serde::{Deserialize, Serialize};
use sqlx::PgPool;
use uuid::Uuid;

#[derive(Debug, Serialize, Deserialize)]
struct WeeklyReviewPayload {
    message: String,
    cards: Vec<CoachCard>,
}

#[derive(sqlx::FromRow)]
struct ReviewRow {
    week_start: NaiveDate,
    payload: serde_json::Value,
}

#[derive(Debug, Serialize, Deserialize)]
struct BriefingPayload {
    message: String,
    cards: Vec<CoachCard>,
}

#[derive(sqlx::FromRow)]
struct BriefingRow {
    date: NaiveDate,
    payload: serde_json::Value,
    updated_at: DateTime<Utc>,
}

/// PostgreSQL-backed quota ledger over `ai_quota_usage` / `ai_weekly_reviews`.
pub struct PgQuotaLedger {
    pool: PgPool,
    caps: QuotaCaps,
}

impl PgQuotaLedger {
    /// Wraps a connection pool and the rolling-window caps.
    #[must_use]
    pub const fn new(pool: PgPool, caps: QuotaCaps) -> Self {
        Self { pool, caps }
    }
}

fn store_error(error: impl std::fmt::Display) -> AiOrchestratorError {
    AiOrchestratorError::Store(error.to_string())
}

#[async_trait]
impl QuotaLedger for PgQuotaLedger {
    fn caps(&self) -> QuotaCaps {
        self.caps
    }

    async fn window_reset_at(
        &self,
        user_id: Uuid,
        window: QuotaWindow,
    ) -> Result<Option<DateTime<Utc>>, AiOrchestratorError> {
        let sql = match window {
            QuotaWindow::FiveHour => {
                "SELECT MIN(created_at) + INTERVAL '5 hours' FROM ai_quota_usage \
                 WHERE user_id = $1 AND created_at > now() - INTERVAL '5 hours'"
            }
            QuotaWindow::Week => {
                "SELECT MIN(created_at) + INTERVAL '7 days' FROM ai_quota_usage \
                 WHERE user_id = $1 AND created_at > now() - INTERVAL '7 days'"
            }
            QuotaWindow::Month => {
                "SELECT MIN(created_at) + INTERVAL '30 days' FROM ai_quota_usage \
                 WHERE user_id = $1 AND created_at > now() - INTERVAL '30 days'"
            }
        };
        let reset: Option<DateTime<Utc>> = sqlx::query_scalar(sql)
            .bind(user_id)
            .fetch_one(&self.pool)
            .await
            .map_err(store_error)?;
        Ok(reset)
    }

    async fn record_usage(
        &self,
        user_id: Uuid,
        purpose: QuotaPurpose,
        model: &str,
        tokens_in: u32,
        tokens_out: u32,
    ) -> Result<(), AiOrchestratorError> {
        let tokens_in = i32::try_from(tokens_in).map_err(|_| {
            AiOrchestratorError::InvalidRequest("tokens_in out of range".to_owned())
        })?;
        let tokens_out = i32::try_from(tokens_out).map_err(|_| {
            AiOrchestratorError::InvalidRequest("tokens_out out of range".to_owned())
        })?;
        sqlx::query(
            "INSERT INTO ai_quota_usage (id, user_id, purpose, model, tokens_in, tokens_out) \
             VALUES ($1, $2, $3, $4, $5, $6)",
        )
        .bind(Uuid::new_v4())
        .bind(user_id)
        .bind(purpose.wire_value())
        .bind(model)
        .bind(tokens_in)
        .bind(tokens_out)
        .execute(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(())
    }

    async fn window_pct(
        &self,
        user_id: Uuid,
        window: QuotaWindow,
    ) -> Result<f64, AiOrchestratorError> {
        let sql = match window {
            QuotaWindow::FiveHour => {
                "SELECT COALESCE(SUM(tokens_in + tokens_out), 0)::BIGINT FROM ai_quota_usage \
                 WHERE user_id = $1 AND created_at > now() - INTERVAL '5 hours'"
            }
            QuotaWindow::Week => {
                "SELECT COALESCE(SUM(tokens_in + tokens_out), 0)::BIGINT FROM ai_quota_usage \
                 WHERE user_id = $1 AND created_at > now() - INTERVAL '7 days'"
            }
            QuotaWindow::Month => {
                "SELECT COALESCE(SUM(tokens_in + tokens_out), 0)::BIGINT FROM ai_quota_usage \
                 WHERE user_id = $1 AND created_at > now() - INTERVAL '30 days'"
            }
        };
        let used: i64 = sqlx::query_scalar(sql)
            .bind(user_id)
            .fetch_one(&self.pool)
            .await
            .map_err(store_error)?;
        let used_tokens = u64::try_from(used).unwrap_or(0);
        Ok(usage_pct(used_tokens, window.cap(&self.caps)))
    }

    async fn month_purpose_pct(
        &self,
        user_id: Uuid,
        purpose: QuotaPurpose,
    ) -> Result<f64, AiOrchestratorError> {
        let used: i64 = sqlx::query_scalar(
            "SELECT COALESCE(SUM(tokens_in + tokens_out), 0)::BIGINT FROM ai_quota_usage \
             WHERE user_id = $1 AND purpose = $2 AND created_at > now() - INTERVAL '30 days'",
        )
        .bind(user_id)
        .bind(purpose.wire_value())
        .fetch_one(&self.pool)
        .await
        .map_err(store_error)?;
        let used_tokens = u64::try_from(used).unwrap_or(0);
        Ok(usage_pct(used_tokens, self.caps.month_tokens))
    }

    async fn save_weekly_review(
        &self,
        user_id: Uuid,
        review: &WeeklyReviewRecord,
    ) -> Result<(), AiOrchestratorError> {
        let payload = serde_json::to_value(WeeklyReviewPayload {
            message: review.message.clone(),
            cards: review.cards.clone(),
        })
        .map_err(store_error)?;
        sqlx::query(
            "INSERT INTO ai_weekly_reviews (id, user_id, week_start, payload) \
             VALUES ($1, $2, $3, $4) \
             ON CONFLICT (user_id, week_start) \
             DO UPDATE SET payload = EXCLUDED.payload, created_at = NOW()",
        )
        .bind(Uuid::new_v4())
        .bind(user_id)
        .bind(review.week_start)
        .bind(payload)
        .execute(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(())
    }

    async fn latest_weekly_review(
        &self,
        user_id: Uuid,
    ) -> Result<Option<WeeklyReviewRecord>, AiOrchestratorError> {
        let row = sqlx::query_as::<_, ReviewRow>(
            "SELECT week_start, payload FROM ai_weekly_reviews \
             WHERE user_id = $1 ORDER BY week_start DESC LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?;
        let Some(row) = row else {
            return Ok(None);
        };
        let payload: WeeklyReviewPayload =
            serde_json::from_value(row.payload).map_err(store_error)?;
        Ok(Some(WeeklyReviewRecord {
            week_start: row.week_start,
            message: payload.message,
            cards: payload.cards,
        }))
    }

    async fn cached_briefing(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<BriefingRecord>, AiOrchestratorError> {
        let row = sqlx::query_as::<_, BriefingRow>(
            "SELECT date, payload, updated_at FROM ai_briefings \
             WHERE user_id = $1 AND date = $2",
        )
        .bind(user_id)
        .bind(date)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?;
        let Some(row) = row else {
            return Ok(None);
        };
        let payload: BriefingPayload = serde_json::from_value(row.payload).map_err(store_error)?;
        Ok(Some(BriefingRecord {
            date: row.date,
            message: payload.message,
            cards: payload.cards,
            updated_at: row.updated_at,
        }))
    }

    async fn save_briefing(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        message: &str,
        cards: &[CoachCard],
    ) -> Result<DateTime<Utc>, AiOrchestratorError> {
        let payload = serde_json::to_value(BriefingPayload {
            message: message.to_owned(),
            cards: cards.to_vec(),
        })
        .map_err(store_error)?;
        let updated_at: DateTime<Utc> = sqlx::query_scalar(
            "INSERT INTO ai_briefings (id, user_id, date, payload, created_at, updated_at) \
             VALUES ($1, $2, $3, $4, NOW(), NOW()) \
             ON CONFLICT (user_id, date) DO UPDATE SET \
               payload = EXCLUDED.payload, updated_at = NOW() \
             RETURNING updated_at",
        )
        .bind(Uuid::new_v4())
        .bind(user_id)
        .bind(date)
        .bind(payload)
        .fetch_one(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(updated_at)
    }

    async fn retry_after_seconds(
        &self,
        user_id: Uuid,
        window: QuotaWindow,
    ) -> Result<Option<i64>, AiOrchestratorError> {
        if window != QuotaWindow::FiveHour {
            return Ok(None);
        }
        // The oldest usage row exits the rolling 5-hour window first; waiting
        // for it guarantees capacity starts to free up.
        let seconds: Option<i64> = sqlx::query_scalar(
            "SELECT GREATEST(0, CEIL(EXTRACT(EPOCH FROM \
               (MIN(created_at) + INTERVAL '5 hours' - now()))))::BIGINT \
             FROM ai_quota_usage \
             WHERE user_id = $1 AND created_at > now() - INTERVAL '5 hours'",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(seconds)
    }
}
