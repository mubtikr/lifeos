//! `health_conditions` repository: the medical-conditions graph and its
//! structured safety rules (Doc 07 §2, Doc 03 §3.2-4/5).

use async_trait::async_trait;
use lifeos_application::health_habits::ports::{
    HealthConditionRepository, NewHealthCondition, UpdateHealthCondition,
};
use lifeos_application::health_habits::HealthError;
use lifeos_domain::health_habits::{HealthCondition, SafetyConstraint};
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed conditions adapter (tenanted on every statement).
pub struct PgHealthConditionRepository {
    pool: PgPool,
}

impl PgHealthConditionRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct ConditionRow {
    id: Uuid,
    condition_name: String,
    category: Option<String>,
    severity: Option<String>,
    safety_constraints: Option<String>,
    active: bool,
}

impl TryFrom<ConditionRow> for HealthCondition {
    type Error = HealthError;

    fn try_from(row: ConditionRow) -> Result<Self, Self::Error> {
        Ok(Self {
            id: row.id,
            condition_name: row.condition_name,
            category: row.category,
            severity: row.severity,
            safety_constraints: parse_constraints(row.safety_constraints.as_deref())?,
            active: row.active,
        })
    }
}

/// Parses the `safety_constraints` JSONB into typed rules.
///
/// The contract accepts `["no_high_impact_running"]` and, for forward
/// compatibility, objects carrying a `key` field.
fn parse_constraints(raw: Option<&str>) -> Result<Vec<SafetyConstraint>, HealthError> {
    let Some(raw) = raw else {
        return Ok(Vec::new());
    };
    if raw.trim().is_empty() {
        return Ok(Vec::new());
    }
    let value: serde_json::Value = serde_json::from_str(raw).map_err(HealthError::store)?;
    let keys: Vec<String> = match value {
        serde_json::Value::Array(items) => items
            .into_iter()
            .filter_map(|item| match item {
                serde_json::Value::String(key) => Some(key),
                serde_json::Value::Object(map) => map
                    .get("key")
                    .and_then(serde_json::Value::as_str)
                    .map(str::to_owned),
                _ => None,
            })
            .collect(),
        _ => {
            return Err(HealthError::store(
                "safety_constraints must be a JSON array of rule keys",
            ));
        }
    };
    Ok(keys
        .into_iter()
        .map(|key| SafetyConstraint { key })
        .collect())
}

/// Serialises rule keys for the JSONB column.
fn serialize_constraints(constraints: &[String]) -> Result<String, HealthError> {
    let keys: Vec<&str> = constraints
        .iter()
        .map(|key| key.trim())
        .filter(|key| !key.is_empty())
        .collect();
    serde_json::to_string(&keys).map_err(HealthError::store)
}

/// Trims an optional label, treating blank as "no value".
fn clean(value: &str) -> Option<String> {
    let trimmed = value.trim();
    (!trimmed.is_empty()).then(|| trimmed.to_owned())
}

#[async_trait]
impl HealthConditionRepository for PgHealthConditionRepository {
    async fn create(
        &self,
        user_id: Uuid,
        new: &NewHealthCondition,
    ) -> Result<HealthCondition, HealthError> {
        let row: ConditionRow = sqlx::query_as(
            "INSERT INTO health_conditions \
             (user_id, condition_name, category, severity, safety_constraints, active) \
             VALUES ($1::uuid, $2, $3, $4, $5::jsonb, $6) \
             RETURNING id, condition_name, category, severity, \
                       safety_constraints::text AS safety_constraints, active",
        )
        .bind(user_id)
        .bind(new.condition_name.trim())
        .bind(new.category.as_deref().and_then(clean))
        .bind(new.severity.as_deref().and_then(clean))
        .bind(serialize_constraints(&new.safety_constraints)?)
        .bind(new.active)
        .fetch_one(&self.pool)
        .await
        .map_err(HealthError::store)?;
        HealthCondition::try_from(row)
    }

    async fn list(&self, user_id: Uuid) -> Result<Vec<HealthCondition>, HealthError> {
        let rows: Vec<ConditionRow> = sqlx::query_as(
            "SELECT id, condition_name, category, severity, \
                    safety_constraints::text AS safety_constraints, active \
             FROM health_conditions \
             WHERE user_id = $1::uuid ORDER BY created_at DESC",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;
        rows.into_iter().map(HealthCondition::try_from).collect()
    }

    async fn list_active(&self, user_id: Uuid) -> Result<Vec<HealthCondition>, HealthError> {
        let rows: Vec<ConditionRow> = sqlx::query_as(
            "SELECT id, condition_name, category, severity, \
                    safety_constraints::text AS safety_constraints, active \
             FROM health_conditions \
             WHERE user_id = $1::uuid AND active = TRUE ORDER BY created_at DESC",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;
        rows.into_iter().map(HealthCondition::try_from).collect()
    }

    async fn find(
        &self,
        user_id: Uuid,
        condition_id: Uuid,
    ) -> Result<Option<HealthCondition>, HealthError> {
        let row: Option<ConditionRow> = sqlx::query_as(
            "SELECT id, condition_name, category, severity, \
                    safety_constraints::text AS safety_constraints, active \
             FROM health_conditions \
             WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(condition_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        row.map(HealthCondition::try_from).transpose()
    }

    async fn update(
        &self,
        user_id: Uuid,
        condition_id: Uuid,
        changes: &UpdateHealthCondition,
    ) -> Result<HealthCondition, HealthError> {
        let current = self
            .find(user_id, condition_id)
            .await?
            .ok_or(HealthError::NotFound("health condition"))?;
        let condition_name = match changes.condition_name.as_deref() {
            Some(value) => clean(value).unwrap_or(current.condition_name),
            None => current.condition_name,
        };
        let category = match changes.category.as_deref() {
            Some(value) => clean(value),
            None => current.category,
        };
        let severity = match changes.severity.as_deref() {
            Some(value) => clean(value),
            None => current.severity,
        };
        let constraints = changes.safety_constraints.clone().unwrap_or_else(|| {
            current
                .safety_constraints
                .iter()
                .map(|constraint| constraint.key.clone())
                .collect()
        });
        let active = changes.active.unwrap_or(current.active);

        let row: ConditionRow = sqlx::query_as(
            "UPDATE health_conditions SET \
             condition_name = $3, category = $4, severity = $5, \
             safety_constraints = $6::jsonb, active = $7, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2 \
             RETURNING id, condition_name, category, severity, \
                       safety_constraints::text AS safety_constraints, active",
        )
        .bind(user_id)
        .bind(condition_id)
        .bind(condition_name)
        .bind(category)
        .bind(severity)
        .bind(serialize_constraints(&constraints)?)
        .bind(active)
        .fetch_one(&self.pool)
        .await
        .map_err(HealthError::store)?;
        HealthCondition::try_from(row)
    }

    async fn delete(&self, user_id: Uuid, condition_id: Uuid) -> Result<bool, HealthError> {
        let deleted: Option<(Uuid,)> = sqlx::query_as(
            "DELETE FROM health_conditions \
             WHERE user_id = $1::uuid AND id = $2 RETURNING id",
        )
        .bind(user_id)
        .bind(condition_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(deleted.is_some())
    }
}
