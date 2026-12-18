//! Reads `calendar_auto_rules` for the Calendar Supervisor: the stored
//! prayer location on the `prayer_auto_pause` row and the opt-in protective
//! auto-block rules (TASK-501; Doc 02 §2.4-7, §2.4-15; tenanted).

use async_trait::async_trait;
use lifeos_application::calendar_supervisor::ports::{PrayerLocation, SupervisorRulesPort};
use lifeos_application::calendar_supervisor::SupervisorServiceError;
use lifeos_domain::calendar_supervisor::AutoRule;
use sqlx::PgPool;
use uuid::Uuid;

#[derive(Debug, sqlx::FromRow)]
struct PrayerLocationRow {
    latitude: Option<f64>,
    longitude: Option<f64>,
    utc_offset_seconds: Option<i32>,
    buffer_minutes: i16,
}

#[derive(Debug, sqlx::FromRow)]
struct AutoRuleRow {
    rule_type: String,
    enabled: bool,
    buffer_minutes: i16,
}

/// PostgreSQL `calendar_auto_rules` reader.
pub struct PgSupervisorRulesRepository {
    pool: PgPool,
}

impl PgSupervisorRulesRepository {
    /// Wraps an existing connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

fn to_i16_minutes(value: u16) -> i16 {
    i16::try_from(value).unwrap_or(i16::MAX)
}

fn buffer_minutes(raw: i16) -> u16 {
    u16::try_from(raw.max(0)).unwrap_or(0)
}

#[async_trait]
impl SupervisorRulesPort for PgSupervisorRulesRepository {
    async fn prayer_location(
        &self,
        user_id: Uuid,
    ) -> Result<Option<PrayerLocation>, SupervisorServiceError> {
        let row = sqlx::query_as::<_, PrayerLocationRow>(
            "SELECT latitude, longitude, utc_offset_seconds, buffer_minutes \
             FROM calendar_auto_rules \
             WHERE user_id = $1 AND rule_type = 'prayer_auto_pause' \
             ORDER BY created_at ASC LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        Ok(row.and_then(
            |row| match (row.latitude, row.longitude, row.utc_offset_seconds) {
                (Some(latitude), Some(longitude), Some(utc_offset_seconds)) => {
                    Some(PrayerLocation {
                        latitude,
                        longitude,
                        utc_offset_seconds,
                        buffer_minutes: buffer_minutes(row.buffer_minutes),
                    })
                }
                _ => None,
            },
        ))
    }

    async fn auto_rules(&self, user_id: Uuid) -> Result<Vec<AutoRule>, SupervisorServiceError> {
        let rows = sqlx::query_as::<_, AutoRuleRow>(
            "SELECT rule_type, enabled, buffer_minutes \
             FROM calendar_auto_rules \
             WHERE user_id = $1 \
             ORDER BY rule_type ASC, created_at ASC",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        Ok(rows
            .into_iter()
            .map(|row| AutoRule {
                rule_type: row.rule_type,
                enabled: row.enabled,
                buffer_minutes: buffer_minutes(row.buffer_minutes),
            })
            .collect())
    }

    async fn upsert_rule(
        &self,
        user_id: Uuid,
        rule: &AutoRule,
    ) -> Result<AutoRule, SupervisorServiceError> {
        let minutes = to_i16_minutes(rule.buffer_minutes);
        let updated = sqlx::query(
            "UPDATE calendar_auto_rules \
             SET enabled = $3, buffer_minutes = $4, updated_at = NOW() \
             WHERE user_id = $1 AND rule_type = $2",
        )
        .bind(user_id)
        .bind(&rule.rule_type)
        .bind(rule.enabled)
        .bind(minutes)
        .execute(&self.pool)
        .await
        .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        if updated.rows_affected() == 0 {
            sqlx::query(
                "INSERT INTO calendar_auto_rules (user_id, rule_type, enabled, buffer_minutes) \
                 VALUES ($1, $2, $3, $4)",
            )
            .bind(user_id)
            .bind(&rule.rule_type)
            .bind(rule.enabled)
            .bind(minutes)
            .execute(&self.pool)
            .await
            .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        }
        Ok(rule.clone())
    }

    async fn delete_rule(
        &self,
        user_id: Uuid,
        rule_type: &str,
    ) -> Result<bool, SupervisorServiceError> {
        let result =
            sqlx::query("DELETE FROM calendar_auto_rules WHERE user_id = $1 AND rule_type = $2")
                .bind(user_id)
                .bind(rule_type)
                .execute(&self.pool)
                .await
                .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        Ok(result.rows_affected() > 0)
    }
}
