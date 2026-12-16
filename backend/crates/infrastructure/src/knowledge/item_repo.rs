//! `knowledge_items` / `knowledge_chunks` / `knowledge_experiments` SQLx
//! repositories (Doc 07 §2 Module 5; tenanted on `user_id` in every query).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::knowledge::ports::{
    ExperimentRecord, ExperimentRepository, KnowledgeChunk, KnowledgeItemRepository, NewExperiment,
    NewOwnedItem, OwnedItem, OwnedItemHit, UpdateOwnedItem,
};
use lifeos_domain::knowledge::experiment::ExperimentTarget;
use lifeos_domain::knowledge::item::ItemType;
use lifeos_domain::knowledge::KnowledgeError;
use rust_decimal::Decimal;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed owned-resource and experiment repository.
pub struct PgKnowledgeItemRepository {
    pool: PgPool,
}

impl PgKnowledgeItemRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    async fn ensure_category_owned(
        &self,
        user_id: Uuid,
        category_id: Option<Uuid>,
    ) -> Result<(), KnowledgeError> {
        let Some(category_id) = category_id else {
            return Ok(());
        };
        let row: Option<(Uuid,)> =
            sqlx::query_as("SELECT id FROM life_categories WHERE id = $1 AND user_id = $2::uuid")
                .bind(category_id)
                .bind(user_id)
                .fetch_optional(&self.pool)
                .await
                .map_err(KnowledgeError::store)?;
        if row.is_none() {
            return Err(KnowledgeError::Validation(
                "primary_category_id does not belong to this user".to_owned(),
            ));
        }
        Ok(())
    }
}

#[derive(sqlx::FromRow)]
struct ItemRow {
    id: Uuid,
    primary_category_id: Option<Uuid>,
    item_type: String,
    title: String,
    topics: Vec<String>,
    progress_pct: Decimal,
    goal_relevance_score: Option<Decimal>,
    created_at: DateTime<Utc>,
    updated_at: DateTime<Utc>,
}

impl TryFrom<ItemRow> for OwnedItem {
    type Error = KnowledgeError;

    fn try_from(row: ItemRow) -> Result<Self, Self::Error> {
        let item_type = ItemType::parse(&row.item_type).ok_or_else(|| {
            KnowledgeError::store(format!("unknown item_type: {}", row.item_type))
        })?;
        Ok(Self {
            id: row.id,
            primary_category_id: row.primary_category_id,
            item_type,
            title: row.title,
            topics: row.topics,
            progress_pct: row.progress_pct,
            goal_relevance_score: row.goal_relevance_score,
            created_at: row.created_at,
            updated_at: row.updated_at,
        })
    }
}

const ITEM_COLUMNS: &str = "id, primary_category_id, item_type, title, topics, progress_pct, \
     goal_relevance_score, created_at, updated_at";

#[async_trait]
impl KnowledgeItemRepository for PgKnowledgeItemRepository {
    async fn create_item(
        &self,
        user_id: Uuid,
        new: &NewOwnedItem,
    ) -> Result<OwnedItem, KnowledgeError> {
        self.ensure_category_owned(user_id, new.primary_category_id)
            .await?;
        let row: ItemRow = sqlx::query_as(sqlx::AssertSqlSafe(format!(
            "INSERT INTO knowledge_items \
             (user_id, primary_category_id, item_type, title, topics, progress_pct, goal_relevance_score) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6, $7) \
             RETURNING {ITEM_COLUMNS}"
        )))
        .bind(user_id)
        .bind(new.primary_category_id)
        .bind(new.item_type.as_str())
        .bind(&new.title)
        .bind(&new.topics)
        .bind(new.progress_pct)
        .bind(new.goal_relevance_score)
        .fetch_one(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        OwnedItem::try_from(row)
    }

    async fn list_items(
        &self,
        user_id: Uuid,
        item_type: Option<ItemType>,
    ) -> Result<Vec<OwnedItem>, KnowledgeError> {
        let rows: Vec<ItemRow> = sqlx::query_as(
            "SELECT id, primary_category_id, item_type, title, topics, progress_pct, \
                    goal_relevance_score, created_at, updated_at \
             FROM knowledge_items \
             WHERE user_id = $1::uuid \
               AND ($2::text IS NULL OR item_type = $2) \
             ORDER BY COALESCE(goal_relevance_score, 0) DESC, created_at DESC",
        )
        .bind(user_id)
        .bind(item_type.map(ItemType::as_str))
        .fetch_all(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        rows.into_iter().map(OwnedItem::try_from).collect()
    }

    async fn get_item(
        &self,
        user_id: Uuid,
        item_id: Uuid,
    ) -> Result<Option<OwnedItem>, KnowledgeError> {
        let row: Option<ItemRow> = sqlx::query_as(
            "SELECT id, primary_category_id, item_type, title, topics, progress_pct, \
                    goal_relevance_score, created_at, updated_at \
             FROM knowledge_items \
             WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(item_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        row.map(OwnedItem::try_from).transpose()
    }

    async fn update_item(
        &self,
        user_id: Uuid,
        item_id: Uuid,
        update: &UpdateOwnedItem,
    ) -> Result<Option<OwnedItem>, KnowledgeError> {
        let (set_category, category) = match update.primary_category_id {
            Some(category) => (true, category),
            None => (false, None),
        };
        self.ensure_category_owned(user_id, category).await?;
        let row: Option<ItemRow> = sqlx::query_as(
            "UPDATE knowledge_items SET \
               title = COALESCE($3, title), \
               topics = COALESCE($4, topics), \
               progress_pct = COALESCE($5, progress_pct), \
               primary_category_id = CASE WHEN $6 THEN $7 ELSE primary_category_id END, \
               goal_relevance_score = COALESCE($8, goal_relevance_score), \
               updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2 \
             RETURNING id, primary_category_id, item_type, title, topics, progress_pct, \
                       goal_relevance_score, created_at, updated_at",
        )
        .bind(user_id)
        .bind(item_id)
        .bind(&update.title)
        .bind(&update.topics)
        .bind(update.progress_pct)
        .bind(set_category)
        .bind(category)
        .bind(update.goal_relevance_score)
        .fetch_optional(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        row.map(OwnedItem::try_from).transpose()
    }

    async fn delete_item(&self, user_id: Uuid, item_id: Uuid) -> Result<bool, KnowledgeError> {
        let result =
            sqlx::query("DELETE FROM knowledge_items WHERE user_id = $1::uuid AND id = $2")
                .bind(user_id)
                .bind(item_id)
                .execute(&self.pool)
                .await
                .map_err(KnowledgeError::store)?;
        Ok(result.rows_affected() > 0)
    }

    async fn add_chunk(
        &self,
        user_id: Uuid,
        item_id: Uuid,
        content: &str,
    ) -> Result<Option<KnowledgeChunk>, KnowledgeError> {
        let row: Option<(Uuid, Uuid, String, DateTime<Utc>)> = sqlx::query_as(
            "INSERT INTO knowledge_chunks (user_id, knowledge_item_id, content) \
             SELECT $1::uuid, i.id, $3 \
             FROM knowledge_items i \
             WHERE i.id = $2 AND i.user_id = $1::uuid \
             RETURNING id, knowledge_item_id, content, created_at",
        )
        .bind(user_id)
        .bind(item_id)
        .bind(content)
        .fetch_optional(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        Ok(row.map(
            |(id, knowledge_item_id, content, created_at)| KnowledgeChunk {
                id,
                knowledge_item_id,
                content,
                created_at,
            },
        ))
    }

    async fn search_owned(
        &self,
        user_id: Uuid,
        tokens: &[String],
        limit: i64,
    ) -> Result<Vec<OwnedItemHit>, KnowledgeError> {
        let query = tokens.join(" ");
        let patterns: Vec<String> = tokens
            .iter()
            .map(|token| format!("%{}%", token.replace('%', "\\%").replace('_', "\\_")))
            .collect();
        let rows: Vec<OwnedHitRow> = sqlx::query_as(
            "SELECT i.id, i.primary_category_id, i.item_type, i.title, i.topics, i.progress_pct, \
                    i.goal_relevance_score, i.created_at, i.updated_at, \
                    COALESCE(MAX(ts_rank(c.tsv, websearch_to_tsquery('simple', $2))), 0)::numeric(10,6) AS lex_rank, \
                    (SELECT c2.content FROM knowledge_chunks c2 \
                      WHERE c2.user_id = $1::uuid AND c2.knowledge_item_id = i.id \
                      ORDER BY ts_rank(c2.tsv, websearch_to_tsquery('simple', $2)) DESC, c2.created_at ASC \
                      LIMIT 1) AS snippet \
             FROM knowledge_items i \
             LEFT JOIN knowledge_chunks c ON c.knowledge_item_id = i.id AND c.user_id = i.user_id \
             WHERE i.user_id = $1::uuid \
               AND (i.title ILIKE ANY($3) \
                    OR EXISTS (SELECT 1 FROM unnest(i.topics) AS t(topic) WHERE t.topic ILIKE ANY($3)) \
                    OR c.tsv @@ websearch_to_tsquery('simple', $2)) \
             GROUP BY i.id \
             ORDER BY COALESCE(i.goal_relevance_score, 0) DESC, lex_rank DESC, i.created_at DESC \
             LIMIT $4",
        )
        .bind(user_id)
        .bind(&query)
        .bind(&patterns)
        .bind(limit)
        .fetch_all(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        rows.into_iter()
            .map(|row| {
                let item = OwnedItem::try_from(ItemRow {
                    id: row.id,
                    primary_category_id: row.primary_category_id,
                    item_type: row.item_type,
                    title: row.title,
                    topics: row.topics,
                    progress_pct: row.progress_pct,
                    goal_relevance_score: row.goal_relevance_score,
                    created_at: row.created_at,
                    updated_at: row.updated_at,
                })?;
                Ok(OwnedItemHit {
                    item,
                    snippet: row.snippet,
                    lex_rank: row.lex_rank,
                })
            })
            .collect()
    }
}

#[derive(sqlx::FromRow)]
struct OwnedHitRow {
    id: Uuid,
    primary_category_id: Option<Uuid>,
    item_type: String,
    title: String,
    topics: Vec<String>,
    progress_pct: Decimal,
    goal_relevance_score: Option<Decimal>,
    created_at: DateTime<Utc>,
    updated_at: DateTime<Utc>,
    lex_rank: Decimal,
    snippet: Option<String>,
}

#[derive(sqlx::FromRow)]
struct ExperimentRow {
    id: Uuid,
    knowledge_item_id: Uuid,
    experiment_type: String,
    linked_entity_id: Option<Uuid>,
    status: String,
    created_at: DateTime<Utc>,
    updated_at: DateTime<Utc>,
}

impl TryFrom<ExperimentRow> for ExperimentRecord {
    type Error = KnowledgeError;

    fn try_from(row: ExperimentRow) -> Result<Self, Self::Error> {
        let experiment_type = ExperimentTarget::parse(&row.experiment_type).ok_or_else(|| {
            KnowledgeError::store(format!("unknown experiment_type: {}", row.experiment_type))
        })?;
        Ok(Self {
            id: row.id,
            knowledge_item_id: row.knowledge_item_id,
            experiment_type,
            linked_entity_id: row.linked_entity_id,
            status: row.status,
            created_at: row.created_at,
            updated_at: row.updated_at,
        })
    }
}

#[async_trait]
impl ExperimentRepository for PgKnowledgeItemRepository {
    async fn create_experiment(
        &self,
        user_id: Uuid,
        new: &NewExperiment,
    ) -> Result<ExperimentRecord, KnowledgeError> {
        let row: Option<ExperimentRow> = sqlx::query_as(
            "INSERT INTO knowledge_experiments \
             (user_id, knowledge_item_id, experiment_type, linked_entity_id, status) \
             SELECT $1::uuid, i.id, $3, $4, $5 \
             FROM knowledge_items i \
             WHERE i.id = $2 AND i.user_id = $1::uuid \
             RETURNING id, knowledge_item_id, experiment_type, linked_entity_id, status, \
                       created_at, updated_at",
        )
        .bind(user_id)
        .bind(new.knowledge_item_id)
        .bind(new.experiment_type.as_str())
        .bind(new.linked_entity_id)
        .bind(&new.status)
        .fetch_optional(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        row.map(ExperimentRecord::try_from)
            .transpose()?
            .ok_or(KnowledgeError::NotFound("knowledge item"))
    }

    async fn list_experiments(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<ExperimentRecord>, KnowledgeError> {
        let rows: Vec<ExperimentRow> = sqlx::query_as(
            "SELECT id, knowledge_item_id, experiment_type, linked_entity_id, status, \
                    created_at, updated_at \
             FROM knowledge_experiments \
             WHERE user_id = $1::uuid \
             ORDER BY created_at DESC, id DESC",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        rows.into_iter().map(ExperimentRecord::try_from).collect()
    }
}
