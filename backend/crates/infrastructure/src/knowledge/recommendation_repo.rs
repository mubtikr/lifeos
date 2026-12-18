//! `acquisition_recommendations` repository (Doc 07 §2 Module 5).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::knowledge::ports::{
    AcquisitionRecord, AcquisitionRepository, NewAcquisition,
};
use lifeos_domain::knowledge::waterfall::Tier;
use lifeos_domain::knowledge::KnowledgeError;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed acquisition recommendation repository (tenanted).
pub struct PgAcquisitionRepository {
    pool: PgPool,
}

impl PgAcquisitionRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct RecommendationRow {
    id: Uuid,
    query_topic: String,
    tier_resolved: Option<String>,
    free_option: Option<serde_json::Value>,
    paid_option: Option<serde_json::Value>,
    budget_ok: Option<bool>,
    created_at: DateTime<Utc>,
}

fn into_record(row: RecommendationRow) -> Result<AcquisitionRecord, KnowledgeError> {
    let tier = match row.tier_resolved.as_deref() {
        Some(raw) => Some(
            Tier::parse(raw).ok_or_else(|| KnowledgeError::store("unknown tier_resolved value"))?,
        ),
        None => None,
    };
    Ok(AcquisitionRecord {
        id: row.id,
        query_topic: row.query_topic,
        tier_resolved: tier,
        free_option: row.free_option,
        paid_option: row.paid_option,
        budget_ok: row.budget_ok,
        created_at: row.created_at,
    })
}

#[async_trait]
impl AcquisitionRepository for PgAcquisitionRepository {
    async fn save(
        &self,
        user_id: Uuid,
        new: &NewAcquisition,
    ) -> Result<AcquisitionRecord, KnowledgeError> {
        let row: RecommendationRow = sqlx::query_as(
            "INSERT INTO acquisition_recommendations \
             (user_id, query_topic, tier_resolved, free_option, paid_option, budget_ok) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6) \
             RETURNING id, query_topic, tier_resolved, free_option, paid_option, budget_ok, created_at",
        )
        .bind(user_id)
        .bind(&new.query_topic)
        .bind(new.tier_resolved.map(Tier::as_str))
        .bind(&new.free_option)
        .bind(&new.paid_option)
        .bind(new.budget_ok)
        .fetch_one(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        into_record(row)
    }

    async fn list(&self, user_id: Uuid) -> Result<Vec<AcquisitionRecord>, KnowledgeError> {
        let rows: Vec<RecommendationRow> = sqlx::query_as(
            "SELECT id, query_topic, tier_resolved, free_option, paid_option, budget_ok, created_at \
             FROM acquisition_recommendations \
             WHERE user_id = $1::uuid \
             ORDER BY created_at DESC, id DESC",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        rows.into_iter().map(into_record).collect()
    }
}
