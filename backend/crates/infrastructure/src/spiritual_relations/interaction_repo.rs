//! `relationship_interactions` repository for Module 6 (TASK-401,
//! Doc 07 §2). Inserting a 1-tap interaction advances
//! `relationships.last_contact_at` monotonically in the same transaction;
//! every statement is tenanted on `user_id`.

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::spiritual_relations::ports::{
    InteractionInsertOutcome, NewInteraction, RelationshipInteraction,
    RelationshipInteractionRepository,
};
use lifeos_application::spiritual_relations::SpiritualError;
use lifeos_domain::spiritual_relations::InteractionType;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed interactions adapter.
pub struct PgRelationshipInteractionRepository {
    pool: PgPool,
}

impl PgRelationshipInteractionRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct InteractionRow {
    id: Uuid,
    relationship_id: Uuid,
    interaction_type: String,
    occurred_at: DateTime<Utc>,
    summary: Option<String>,
    created_at: DateTime<Utc>,
}

impl InteractionRow {
    fn into_interaction(self) -> Result<RelationshipInteraction, SpiritualError> {
        let interaction_type = InteractionType::parse(&self.interaction_type).ok_or_else(|| {
            SpiritualError::store(format!(
                "unknown interaction_type in storage: {}",
                self.interaction_type
            ))
        })?;
        Ok(RelationshipInteraction {
            id: self.id,
            relationship_id: self.relationship_id,
            interaction_type,
            occurred_at: self.occurred_at,
            summary: self.summary,
            created_at: self.created_at,
        })
    }
}

#[async_trait]
impl RelationshipInteractionRepository for PgRelationshipInteractionRepository {
    async fn insert_and_touch(
        &self,
        user_id: Uuid,
        new: &NewInteraction,
    ) -> Result<Option<InteractionInsertOutcome>, SpiritualError> {
        let mut tx = self.pool.begin().await.map_err(SpiritualError::store)?;
        let owned: Option<(Uuid,)> = sqlx::query_as(
            "SELECT id FROM relationships \
             WHERE user_id = $1::uuid AND id = $2 FOR UPDATE",
        )
        .bind(user_id)
        .bind(new.relationship_id)
        .fetch_optional(&mut *tx)
        .await
        .map_err(SpiritualError::store)?;
        if owned.is_none() {
            return Ok(None);
        }
        if let Some(client_event_id) = new.client_event_id.as_deref() {
            let replay: Option<InteractionRow> = sqlx::query_as(
                "SELECT id, relationship_id, interaction_type, occurred_at, summary, created_at \
                 FROM relationship_interactions \
                 WHERE user_id = $1::uuid AND client_event_id = $2",
            )
            .bind(user_id)
            .bind(client_event_id)
            .fetch_optional(&mut *tx)
            .await
            .map_err(SpiritualError::store)?;
            if let Some(existing) = replay {
                tx.commit().await.map_err(SpiritualError::store)?;
                return Ok(Some(InteractionInsertOutcome {
                    interaction: existing.into_interaction()?,
                    persisted: false,
                }));
            }
        }
        let inserted: Option<InteractionRow> = sqlx::query_as(
            "INSERT INTO relationship_interactions \
             (user_id, relationship_id, interaction_type, occurred_at, summary, client_event_id) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6) \
             ON CONFLICT (user_id, client_event_id) \
                 WHERE client_event_id IS NOT NULL DO NOTHING \
             RETURNING id, relationship_id, interaction_type, occurred_at, summary, created_at",
        )
        .bind(user_id)
        .bind(new.relationship_id)
        .bind(new.interaction_type.as_str())
        .bind(new.occurred_at)
        .bind(&new.summary)
        .bind(&new.client_event_id)
        .fetch_optional(&mut *tx)
        .await
        .map_err(SpiritualError::store)?;
        let Some(row) = inserted else {
            // Concurrent replay of the same client_event_id: return the row
            // that won the race without touching `last_contact_at` again.
            let existing: InteractionRow = sqlx::query_as(
                "SELECT id, relationship_id, interaction_type, occurred_at, summary, created_at \
                 FROM relationship_interactions \
                 WHERE user_id = $1::uuid AND client_event_id = $2",
            )
            .bind(user_id)
            .bind(&new.client_event_id)
            .fetch_one(&mut *tx)
            .await
            .map_err(SpiritualError::store)?;
            tx.commit().await.map_err(SpiritualError::store)?;
            return Ok(Some(InteractionInsertOutcome {
                interaction: existing.into_interaction()?,
                persisted: false,
            }));
        };
        sqlx::query(
            "UPDATE relationships SET \
               last_contact_at = CASE \
                 WHEN last_contact_at IS NULL OR last_contact_at < $3 THEN $3 \
                 ELSE last_contact_at END, \
               updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(new.relationship_id)
        .bind(new.occurred_at)
        .execute(&mut *tx)
        .await
        .map_err(SpiritualError::store)?;
        tx.commit().await.map_err(SpiritualError::store)?;
        Ok(Some(InteractionInsertOutcome {
            interaction: row.into_interaction()?,
            persisted: true,
        }))
    }

    async fn list_for(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
    ) -> Result<Vec<RelationshipInteraction>, SpiritualError> {
        let rows: Vec<InteractionRow> = sqlx::query_as(
            "SELECT id, relationship_id, interaction_type, occurred_at, summary, created_at \
             FROM relationship_interactions \
             WHERE user_id = $1::uuid AND relationship_id = $2 \
             ORDER BY occurred_at DESC, created_at DESC, id DESC",
        )
        .bind(user_id)
        .bind(relationship_id)
        .fetch_all(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        rows.into_iter()
            .map(InteractionRow::into_interaction)
            .collect()
    }
}
