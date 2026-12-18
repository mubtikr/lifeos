//! SQLx adapter for the T-API-01 account/settings/quick-capture/today ports.

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use chrono_tz::Tz;
use lifeos_application::account::{
    AccountError, AccountStore, AnchorSnapshot, ExportJob, HabitSnapshot, HighlightSnapshot,
    LatestExport, ModulesRecord, NewQuickCapture, NextUpItem, Preferences, QuickCapture,
    SummaryRecord, TodaySnapshot,
};
use rust_decimal::Decimal;
use serde_json::Value;
use sqlx::{PgPool, Row};
use uuid::Uuid;

/// PostgreSQL implementation of [`AccountStore`].
pub struct PgAccountStore {
    pool: PgPool,
}

impl PgAccountStore {
    /// Wraps a connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

fn store_error(error: &sqlx::Error) -> AccountError {
    AccountError::Store(error.to_string())
}

fn decimal_string(value: Decimal) -> String {
    value.round_dp(2).to_string()
}

fn end_of_day_utc(date: NaiveDate) -> Option<DateTime<Utc>> {
    date.and_hms_opt(23, 59, 59).map(|naive| naive.and_utc())
}

fn row_to_job(
    row: &sqlx::postgres::PgRow,
    include_payload: bool,
) -> Result<ExportJob, AccountError> {
    Ok(ExportJob {
        id: row.try_get("id").map_err(|e| store_error(&e))?,
        status: row.try_get("status").map_err(|e| store_error(&e))?,
        format: row.try_get("format").map_err(|e| store_error(&e))?,
        schema_version: row.try_get("schema_version").map_err(|e| store_error(&e))?,
        payload: if include_payload {
            row.try_get("payload").map_err(|e| store_error(&e))?
        } else {
            None
        },
        size_bytes: row.try_get("size_bytes").map_err(|e| store_error(&e))?,
        generated_at: row.try_get("generated_at").map_err(|e| store_error(&e))?,
        error_code: row.try_get("error_code").map_err(|e| store_error(&e))?,
        created_at: row.try_get("created_at").map_err(|e| store_error(&e))?,
    })
}

fn row_to_capture(row: &sqlx::postgres::PgRow) -> Result<QuickCapture, AccountError> {
    Ok(QuickCapture {
        id: row.try_get("id").map_err(|e| store_error(&e))?,
        kind: row.try_get("kind").map_err(|e| store_error(&e))?,
        status: row.try_get("status").map_err(|e| store_error(&e))?,
        target_type: row.try_get("target_type").map_err(|e| store_error(&e))?,
        target_id: row.try_get("target_id").map_err(|e| store_error(&e))?,
        client_event_id: row
            .try_get("client_event_id")
            .map_err(|e| store_error(&e))?,
        captured_at: row.try_get("captured_at").map_err(|e| store_error(&e))?,
    })
}

#[async_trait]
impl AccountStore for PgAccountStore {
    async fn summary(&self, user_id: Uuid) -> Result<Option<SummaryRecord>, AccountError> {
        let row = sqlx::query(
            "SELECT email, display_name, timezone, locale, created_at \
             FROM users WHERE id = $1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;
        row.map(|row| {
            Ok(SummaryRecord {
                email: row.try_get("email").map_err(|e| store_error(&e))?,
                display_name: row.try_get("display_name").map_err(|e| store_error(&e))?,
                timezone: row.try_get("timezone").map_err(|e| store_error(&e))?,
                locale: row.try_get("locale").map_err(|e| store_error(&e))?,
                created_at: row.try_get("created_at").map_err(|e| store_error(&e))?,
            })
        })
        .transpose()
    }

    async fn latest_export(&self, user_id: Uuid) -> Result<Option<LatestExport>, AccountError> {
        let row = sqlx::query(
            "SELECT id, format, schema_version, size_bytes, generated_at \
             FROM export_jobs \
             WHERE user_id = $1 AND status = 'ready' AND size_bytes IS NOT NULL \
               AND generated_at IS NOT NULL \
             ORDER BY created_at DESC LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;
        row.map(|row| {
            Ok(LatestExport {
                job_id: row.try_get("id").map_err(|e| store_error(&e))?,
                format: row.try_get("format").map_err(|e| store_error(&e))?,
                schema_version: row.try_get("schema_version").map_err(|e| store_error(&e))?,
                size_bytes: row.try_get("size_bytes").map_err(|e| store_error(&e))?,
                generated_at: row.try_get("generated_at").map_err(|e| store_error(&e))?,
            })
        })
        .transpose()
    }

    async fn preferences(&self, user_id: Uuid) -> Result<Preferences, AccountError> {
        let row = sqlx::query(
            "SELECT COALESCE(p.theme_mode, 'system') AS theme_mode, \
                    COALESCE(p.locale, u.locale) AS locale, \
                    COALESCE(p.notifications, '{}'::jsonb) AS notifications, \
                    p.grace_mode \
             FROM users u LEFT JOIN account_preferences p ON p.user_id = u.id \
             WHERE u.id = $1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;
        let row = row.ok_or(AccountError::NotFound)?;
        Ok(Preferences {
            theme_mode: row.try_get("theme_mode").map_err(|e| store_error(&e))?,
            locale: row.try_get("locale").map_err(|e| store_error(&e))?,
            notifications: row.try_get("notifications").map_err(|e| store_error(&e))?,
            grace_mode: row.try_get("grace_mode").map_err(|e| store_error(&e))?,
        })
    }

    async fn save_preferences(
        &self,
        user_id: Uuid,
        preferences: &Preferences,
    ) -> Result<Preferences, AccountError> {
        let mut transaction = self.pool.begin().await.map_err(|e| store_error(&e))?;
        let updated = sqlx::query(
            "UPDATE users SET locale = COALESCE($2, locale), updated_at = NOW() WHERE id = $1",
        )
        .bind(user_id)
        .bind(preferences.locale.as_deref())
        .execute(&mut *transaction)
        .await
        .map_err(|e| store_error(&e))?;
        if updated.rows_affected() == 0 {
            return Err(AccountError::NotFound);
        }
        sqlx::query(
            "INSERT INTO account_preferences \
               (user_id, theme_mode, locale, notifications, grace_mode, updated_at) \
             VALUES ($1, $2, $3, $4, $5, NOW()) \
             ON CONFLICT (user_id) DO UPDATE SET \
               theme_mode = EXCLUDED.theme_mode, \
               locale = EXCLUDED.locale, \
               notifications = EXCLUDED.notifications, \
               grace_mode = EXCLUDED.grace_mode, \
               updated_at = NOW()",
        )
        .bind(user_id)
        .bind(&preferences.theme_mode)
        .bind(preferences.locale.as_deref())
        .bind(&preferences.notifications)
        .bind(preferences.grace_mode.as_ref())
        .execute(&mut *transaction)
        .await
        .map_err(|e| store_error(&e))?;
        transaction.commit().await.map_err(|e| store_error(&e))?;
        self.preferences(user_id).await
    }

    async fn focus_settings(
        &self,
        user_id: Uuid,
    ) -> Result<(bool, Option<NaiveDate>), AccountError> {
        let row = sqlx::query("SELECT grace_mode_until FROM users WHERE id = $1")
            .bind(user_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(|e| store_error(&e))?
            .ok_or(AccountError::NotFound)?;
        let until: Option<DateTime<Utc>> = row
            .try_get("grace_mode_until")
            .map_err(|e| store_error(&e))?;
        let until = until.map(|at| at.date_naive());
        Ok((until.is_some(), until))
    }

    async fn set_grace_until(
        &self,
        user_id: Uuid,
        until: Option<NaiveDate>,
    ) -> Result<(bool, Option<NaiveDate>), AccountError> {
        let stored = until.and_then(end_of_day_utc);
        let updated =
            sqlx::query("UPDATE users SET grace_mode_until = $2, updated_at = NOW() WHERE id = $1")
                .bind(user_id)
                .bind(stored)
                .execute(&self.pool)
                .await
                .map_err(|e| store_error(&e))?;
        if updated.rows_affected() == 0 {
            return Err(AccountError::NotFound);
        }
        let until = stored.map(|at| at.date_naive());
        Ok((until.is_some(), until))
    }

    async fn distraction_blocker(&self, user_id: Uuid) -> Result<bool, AccountError> {
        let enabled: bool = sqlx::query_scalar(
            "SELECT COALESCE((SELECT distraction_blocker_enabled FROM account_preferences \
             WHERE user_id = $1), FALSE)",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;
        Ok(enabled)
    }

    async fn set_distraction_blocker(
        &self,
        user_id: Uuid,
        enabled: bool,
    ) -> Result<bool, AccountError> {
        let exists: bool = sqlx::query_scalar("SELECT EXISTS(SELECT 1 FROM users WHERE id = $1)")
            .bind(user_id)
            .fetch_one(&self.pool)
            .await
            .map_err(|e| store_error(&e))?;
        if !exists {
            return Err(AccountError::NotFound);
        }
        sqlx::query(
            "INSERT INTO account_preferences (user_id, distraction_blocker_enabled, updated_at) \
             VALUES ($1, $2, NOW()) \
             ON CONFLICT (user_id) DO UPDATE SET \
               distraction_blocker_enabled = EXCLUDED.distraction_blocker_enabled, \
               updated_at = NOW()",
        )
        .bind(user_id)
        .bind(enabled)
        .execute(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;
        Ok(enabled)
    }

    async fn insert_export_job(
        &self,
        user_id: Uuid,
        format: &str,
        schema_version: i32,
        payload: &Value,
        size_bytes: i64,
        generated_at: DateTime<Utc>,
    ) -> Result<ExportJob, AccountError> {
        let row = sqlx::query(
            "INSERT INTO export_jobs \
               (user_id, status, format, schema_version, payload, size_bytes, generated_at) \
             VALUES ($1, 'ready', $2, $3, $4, $5, $6) \
             RETURNING id, status, format, schema_version, size_bytes, generated_at, \
                       error_code, created_at",
        )
        .bind(user_id)
        .bind(format)
        .bind(schema_version)
        .bind(payload)
        .bind(size_bytes)
        .bind(generated_at)
        .fetch_one(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;
        row_to_job(&row, false)
    }

    async fn find_export_job(
        &self,
        user_id: Uuid,
        job_id: Uuid,
    ) -> Result<Option<ExportJob>, AccountError> {
        let row = sqlx::query(
            "SELECT id, status, format, schema_version, payload, size_bytes, \
                    generated_at, error_code, created_at \
             FROM export_jobs WHERE id = $1 AND user_id = $2",
        )
        .bind(job_id)
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;
        row.map(|row| row_to_job(&row, true)).transpose()
    }

    async fn is_active_device(&self, user_id: Uuid, device_id: Uuid) -> Result<bool, AccountError> {
        let exists: bool = sqlx::query_scalar(
            "SELECT EXISTS(SELECT 1 FROM devices \
             WHERE id = $1 AND user_id = $2 AND revoked_at IS NULL)",
        )
        .bind(device_id)
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;
        Ok(exists)
    }

    async fn create_quick_capture(
        &self,
        user_id: Uuid,
        capture: &NewQuickCapture,
    ) -> Result<(QuickCapture, bool), AccountError> {
        let inserted = sqlx::query(
            "INSERT INTO quick_captures \
               (id, user_id, kind, payload, client_event_id, idempotency_key, \
                captured_at, source, status) \
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8, 'queued') \
             ON CONFLICT DO NOTHING",
        )
        .bind(capture.id)
        .bind(user_id)
        .bind(&capture.kind)
        .bind(&capture.payload)
        .bind(&capture.client_event_id)
        .bind(&capture.idempotency_key)
        .bind(capture.captured_at)
        .bind(capture.source.as_deref())
        .execute(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;
        if inserted.rows_affected() == 1 {
            return Ok((
                QuickCapture {
                    id: capture.id,
                    kind: capture.kind.clone(),
                    status: "queued".to_owned(),
                    target_type: None,
                    target_id: None,
                    client_event_id: capture.client_event_id.clone(),
                    captured_at: capture.captured_at,
                },
                true,
            ));
        }
        let row = sqlx::query(
            "SELECT id, kind, status, target_type, target_id, client_event_id, captured_at \
             FROM quick_captures \
             WHERE user_id = $1 AND (idempotency_key = $2 OR client_event_id = $3) \
             ORDER BY created_at ASC LIMIT 1",
        )
        .bind(user_id)
        .bind(&capture.idempotency_key)
        .bind(&capture.client_event_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|e| store_error(&e))?
        .ok_or_else(|| AccountError::Store("quick capture dedupe lookup failed".to_owned()))?;
        Ok((row_to_capture(&row)?, false))
    }

    #[allow(clippy::too_many_lines)] // single aggregate query batch for the Today cockpit
    async fn today(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        now: DateTime<Utc>,
    ) -> Result<TodaySnapshot, AccountError> {
        let highlight = sqlx::query(
            "SELECT id, title, category, scheduled_start, scheduled_end, status \
             FROM daily_highlights WHERE user_id = $1 AND date = $2",
        )
        .bind(user_id)
        .bind(date)
        .fetch_optional(&self.pool)
        .await
        .map_err(|e| store_error(&e))?
        .map(|row| {
            Ok(HighlightSnapshot {
                id: row.try_get("id").map_err(|e| store_error(&e))?,
                title: row.try_get("title").map_err(|e| store_error(&e))?,
                category: row.try_get("category").map_err(|e| store_error(&e))?,
                scheduled_start: row
                    .try_get("scheduled_start")
                    .map_err(|e| store_error(&e))?,
                scheduled_end: row.try_get("scheduled_end").map_err(|e| store_error(&e))?,
                status: row.try_get("status").map_err(|e| store_error(&e))?,
            })
        })
        .transpose()?;

        let anchor = sqlx::query(
            "SELECT id, sentence, energy_rating, focus_rating \
             FROM memory_anchors WHERE user_id = $1 AND date = $2",
        )
        .bind(user_id)
        .bind(date)
        .fetch_optional(&self.pool)
        .await
        .map_err(|e| store_error(&e))?
        .map(|row| {
            Ok(AnchorSnapshot {
                id: row.try_get("id").map_err(|e| store_error(&e))?,
                sentence: row.try_get("sentence").map_err(|e| store_error(&e))?,
                energy_rating: row.try_get("energy_rating").map_err(|e| store_error(&e))?,
                focus_rating: row.try_get("focus_rating").map_err(|e| store_error(&e))?,
            })
        })
        .transpose()?;

        let pending_transactions: i64 = sqlx::query_scalar(
            "SELECT COUNT(*)::bigint FROM transactions \
             WHERE user_id = $1 AND triage_status = 'pending_review'",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;

        let pending_proposals: i64 = sqlx::query_scalar(
            "SELECT COUNT(*)::bigint FROM calendar_proposals \
             WHERE user_id = $1 AND status = 'pending'",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;

        let next_up_rows = sqlx::query(
            "SELECT id, title, starts_at, ends_at, source FROM ( \
               SELECT id, title, due_at AS starts_at, NULL::timestamptz AS ends_at, \
                      'clickup'::text AS source \
               FROM external_tasks \
               WHERE user_id = $1 AND due_at IS NOT NULL AND due_at >= $2 \
                 AND lower(status) NOT IN ('completed', 'complete', 'closed', 'cancelled', 'canceled') \
               UNION ALL \
               SELECT id, title, proposed_start AS starts_at, proposed_end AS ends_at, \
                      'calendar'::text AS source \
               FROM calendar_proposals \
               WHERE user_id = $1 AND status = 'approved' AND proposed_start >= $2 \
             ) upcoming ORDER BY starts_at ASC, id ASC LIMIT 10",
        )
        .bind(user_id)
        .bind(now)
        .fetch_all(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;
        let next_up = next_up_rows
            .iter()
            .map(|row| {
                Ok(NextUpItem {
                    id: row.try_get("id").map_err(|e| store_error(&e))?,
                    title: row.try_get("title").map_err(|e| store_error(&e))?,
                    starts_at: row.try_get("starts_at").map_err(|e| store_error(&e))?,
                    ends_at: row.try_get("ends_at").map_err(|e| store_error(&e))?,
                    source: row.try_get("source").map_err(|e| store_error(&e))?,
                })
            })
            .collect::<Result<Vec<_>, AccountError>>()?;

        let habit_rows = sqlx::query(
            "SELECT h.id, h.title, COALESCE(p.pillar_key, '') AS pillar_key, \
                    EXISTS( \
                      SELECT 1 FROM habit_logs l \
                      WHERE l.user_id = h.user_id AND l.habit_id = h.id \
                        AND l.date = $2 AND l.status = 'done' \
                    ) AS done_today, \
                    h.momentum_score \
             FROM habits h \
             LEFT JOIN life_pillars p ON p.id = h.pillar_id AND p.user_id = h.user_id \
             WHERE h.user_id = $1 \
             ORDER BY h.created_at ASC, h.id ASC",
        )
        .bind(user_id)
        .bind(date)
        .fetch_all(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;
        let habits = habit_rows
            .iter()
            .map(|row| {
                let momentum: Decimal =
                    row.try_get("momentum_score").map_err(|e| store_error(&e))?;
                Ok(HabitSnapshot {
                    habit_id: row.try_get("id").map_err(|e| store_error(&e))?,
                    title: row.try_get("title").map_err(|e| store_error(&e))?,
                    pillar_key: row.try_get("pillar_key").map_err(|e| store_error(&e))?,
                    done_today: row.try_get("done_today").map_err(|e| store_error(&e))?,
                    momentum_score: decimal_string(momentum),
                })
            })
            .collect::<Result<Vec<_>, AccountError>>()?;

        Ok(TodaySnapshot {
            highlight,
            memory_anchor: anchor,
            pending_transactions,
            pending_proposals,
            next_up,
            habits,
        })
    }

    async fn resolve_local_date(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<NaiveDate, AccountError> {
        let timezone: Option<String> =
            sqlx::query_scalar("SELECT timezone FROM users WHERE id = $1")
                .bind(user_id)
                .fetch_optional(&self.pool)
                .await
                .map_err(|e| store_error(&e))?;
        let timezone = timezone.ok_or(AccountError::NotFound)?;
        Ok(timezone.parse::<Tz>().map_or_else(
            |_| now.date_naive(),
            |tz| now.with_timezone(&tz).date_naive(),
        ))
    }

    async fn modules_summary(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        _now: DateTime<Utc>,
    ) -> Result<ModulesRecord, AccountError> {
        let pending_transactions: i64 = sqlx::query_scalar(
            "SELECT COUNT(*)::bigint FROM transactions \
             WHERE user_id = $1 AND triage_status = 'pending_review'",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;

        let prayer_logs_today: i64 = sqlx::query_scalar(
            "SELECT COUNT(*)::bigint FROM prayer_logs WHERE user_id = $1 AND date = $2",
        )
        .bind(user_id)
        .bind(date)
        .fetch_one(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;

        let habit_row = sqlx::query(
            "SELECT COUNT(*)::bigint AS total, \
                    COUNT(*) FILTER (WHERE EXISTS ( \
                      SELECT 1 FROM habit_logs l \
                      WHERE l.user_id = h.user_id AND l.habit_id = h.id \
                        AND l.date = $2 AND l.status = 'done' \
                    ))::bigint AS done_today, \
                    AVG(h.momentum_score) AS average_momentum \
             FROM habits h WHERE h.user_id = $1",
        )
        .bind(user_id)
        .bind(date)
        .fetch_one(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;
        let habits_total: i64 = habit_row.try_get("total").map_err(|e| store_error(&e))?;
        let habits_done_today: i64 = habit_row
            .try_get("done_today")
            .map_err(|e| store_error(&e))?;
        let average_momentum: Option<Decimal> = habit_row
            .try_get("average_momentum")
            .map_err(|e| store_error(&e))?;

        let reading_now_count: i64 = sqlx::query_scalar(
            "SELECT COUNT(*)::bigint FROM knowledge_items \
             WHERE user_id = $1 AND progress_pct > 0 AND progress_pct < 100",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;
        let reading_now_title: Option<String> = sqlx::query_scalar(
            "SELECT title FROM knowledge_items \
             WHERE user_id = $1 AND progress_pct > 0 AND progress_pct < 100 \
             ORDER BY updated_at DESC, id ASC LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;

        let renewal_count: i64 = sqlx::query_scalar(
            "SELECT COUNT(*)::bigint FROM subscriptions \
             WHERE user_id = $1 AND active AND next_renewal_date IS NOT NULL \
               AND next_renewal_date >= $2 AND next_renewal_date <= $2 + 30",
        )
        .bind(user_id)
        .bind(date)
        .fetch_one(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;

        let pending_proposals: i64 = sqlx::query_scalar(
            "SELECT COUNT(*)::bigint FROM calendar_proposals \
             WHERE user_id = $1 AND status = 'pending'",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(|e| store_error(&e))?;

        Ok(ModulesRecord {
            pending_transactions,
            prayer_logs_today,
            habits_total,
            habits_done_today,
            average_momentum: average_momentum.map(decimal_string),
            reading_now_count,
            reading_now_title,
            renewal_count,
            pending_proposals,
        })
    }
}
