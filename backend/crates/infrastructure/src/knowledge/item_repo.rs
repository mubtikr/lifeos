//! `knowledge_items` / `knowledge_chunks` / `knowledge_experiments` SQLx
//! repositories (Doc 07 §2 Module 5; tenanted on `user_id` in every query).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::knowledge::ports::{
    ExperimentRecord, ExperimentRepository, ItemListFilter, ItemSort, KnowledgeChunk,
    KnowledgeItemRepository, NewExperiment, NewOwnedItem, OwnedItem, OwnedItemHit, UpdateOwnedItem,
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

const ITEM_SELECT: &str = "SELECT i.id, i.primary_category_id, cat.name AS category_name, \
     i.item_type, i.title, i.topics, i.progress_pct, i.goal_relevance_score, \
     i.isbn, i.url, i.author, i.total_pages, i.estimated_hours, i.cover_url, i.current_chapter, \
     (SELECT COUNT(*) FROM knowledge_chunks kc \
       WHERE kc.user_id = i.user_id AND kc.knowledge_item_id = i.id) AS chunks_count, \
     (SELECT COUNT(*) FROM knowledge_experiments ke \
       WHERE ke.user_id = i.user_id AND ke.knowledge_item_id = i.id) AS experiments_count, \
     i.created_at, i.updated_at \
     FROM knowledge_items i \
     LEFT JOIN life_categories cat ON cat.id = i.primary_category_id AND cat.user_id = i.user_id";

#[derive(sqlx::FromRow)]
struct ItemRow {
    id: Uuid,
    primary_category_id: Option<Uuid>,
    category_name: Option<String>,
    item_type: String,
    title: String,
    topics: Vec<String>,
    progress_pct: Decimal,
    goal_relevance_score: Option<Decimal>,
    isbn: Option<String>,
    url: Option<String>,
    author: Option<String>,
    total_pages: Option<i32>,
    estimated_hours: Option<Decimal>,
    cover_url: Option<String>,
    current_chapter: Option<String>,
    chunks_count: i64,
    experiments_count: i64,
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
            category_name: row.category_name,
            item_type,
            title: row.title,
            topics: row.topics,
            progress_pct: row.progress_pct,
            goal_relevance_score: row.goal_relevance_score,
            isbn: row.isbn,
            url: row.url,
            author: row.author,
            total_pages: row.total_pages,
            estimated_hours: row.estimated_hours,
            cover_url: row.cover_url,
            current_chapter: row.current_chapter,
            chunks_count: row.chunks_count,
            experiments_count: row.experiments_count,
            created_at: row.created_at,
            updated_at: row.updated_at,
        })
    }
}

fn escape_like(raw: &str) -> String {
    raw.replace('\\', "\\\\")
        .replace('%', "\\%")
        .replace('_', "\\_")
}

#[async_trait]
impl KnowledgeItemRepository for PgKnowledgeItemRepository {
    async fn create_item(
        &self,
        user_id: Uuid,
        new: &NewOwnedItem,
    ) -> Result<OwnedItem, KnowledgeError> {
        self.ensure_category_owned(user_id, new.primary_category_id)
            .await?;
        let item_id: Uuid = sqlx::query_scalar(
            "INSERT INTO knowledge_items \
             (user_id, primary_category_id, item_type, title, topics, progress_pct, \
              goal_relevance_score, isbn, url, author, total_pages, estimated_hours, cover_url) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13) \
             RETURNING id",
        )
        .bind(user_id)
        .bind(new.primary_category_id)
        .bind(new.item_type.as_str())
        .bind(&new.title)
        .bind(&new.topics)
        .bind(new.progress_pct)
        .bind(new.goal_relevance_score)
        .bind(&new.isbn)
        .bind(&new.url)
        .bind(&new.author)
        .bind(new.total_pages)
        .bind(new.estimated_hours)
        .bind(&new.cover_url)
        .fetch_one(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        self.get_item(user_id, item_id)
            .await?
            .ok_or_else(|| KnowledgeError::store("created knowledge item disappeared"))
    }

    async fn list_items(
        &self,
        user_id: Uuid,
        filter: &ItemListFilter,
    ) -> Result<Vec<OwnedItem>, KnowledgeError> {
        let pattern = filter
            .q
            .as_ref()
            .map(|query| format!("%{}%", escape_like(query)));
        let order_by = match filter.sort {
            ItemSort::Relevance => {
                "COALESCE(i.goal_relevance_score, 0) DESC, i.created_at DESC, i.id DESC"
            }
            ItemSort::Progress => "i.progress_pct DESC, i.created_at DESC, i.id DESC",
            ItemSort::Updated => "i.updated_at DESC, i.id DESC",
            ItemSort::Title => "lower(i.title) ASC, i.id ASC",
        };
        let sql = format!(
            "{ITEM_SELECT} \
             WHERE i.user_id = $1::uuid \
               AND ($2::text IS NULL OR i.item_type = $2) \
               AND ($3::uuid IS NULL OR i.primary_category_id = $3) \
               AND ($4::text IS NULL OR (i.title ILIKE $4 \
                    OR COALESCE(i.author, '') ILIKE $4 \
                    OR COALESCE(i.isbn, '') ILIKE $4 \
                    OR EXISTS (SELECT 1 FROM unnest(i.topics) AS t(topic) WHERE t.topic ILIKE $4))) \
             ORDER BY {order_by} \
             LIMIT $5 OFFSET $6"
        );
        let rows: Vec<ItemRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(filter.item_type.map(ItemType::as_str))
            .bind(filter.primary_category_id)
            .bind(pattern)
            .bind(filter.limit)
            .bind(filter.offset)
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
        let sql = format!("{ITEM_SELECT} WHERE i.user_id = $1::uuid AND i.id = $2");
        let row: Option<ItemRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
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
        let (set_isbn, isbn) = match &update.isbn {
            Some(value) => (true, value.clone()),
            None => (false, None),
        };
        let (set_url, url) = match &update.url {
            Some(value) => (true, value.clone()),
            None => (false, None),
        };
        let (set_author, author) = match &update.author {
            Some(value) => (true, value.clone()),
            None => (false, None),
        };
        let (set_pages, total_pages) = match update.total_pages {
            Some(value) => (true, value),
            None => (false, None),
        };
        let (set_hours, estimated_hours) = match update.estimated_hours {
            Some(value) => (true, value),
            None => (false, None),
        };
        let (set_cover, cover_url) = match &update.cover_url {
            Some(value) => (true, value.clone()),
            None => (false, None),
        };
        let (set_chapter, current_chapter) = match &update.current_chapter {
            Some(value) => (true, value.clone()),
            None => (false, None),
        };
        self.ensure_category_owned(user_id, category).await?;
        let updated: Option<(Uuid,)> = sqlx::query_as(
            "UPDATE knowledge_items SET \
               title = COALESCE($3, title), \
               topics = COALESCE($4, topics), \
               progress_pct = COALESCE($5, progress_pct), \
               primary_category_id = CASE WHEN $6 THEN $7::uuid ELSE primary_category_id END, \
               goal_relevance_score = COALESCE($8, goal_relevance_score), \
               isbn = CASE WHEN $9 THEN $10::text ELSE isbn END, \
               url = CASE WHEN $11 THEN $12::text ELSE url END, \
               author = CASE WHEN $13 THEN $14::text ELSE author END, \
               total_pages = CASE WHEN $15 THEN $16::integer ELSE total_pages END, \
               estimated_hours = CASE WHEN $17 THEN $18::numeric ELSE estimated_hours END, \
               cover_url = CASE WHEN $19 THEN $20::text ELSE cover_url END, \
               current_chapter = CASE WHEN $21 THEN $22::text ELSE current_chapter END, \
               updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2 \
             RETURNING id",
        )
        .bind(user_id)
        .bind(item_id)
        .bind(&update.title)
        .bind(&update.topics)
        .bind(update.progress_pct)
        .bind(set_category)
        .bind(category)
        .bind(update.goal_relevance_score)
        .bind(set_isbn)
        .bind(isbn)
        .bind(set_url)
        .bind(url)
        .bind(set_author)
        .bind(author)
        .bind(set_pages)
        .bind(total_pages)
        .bind(set_hours)
        .bind(estimated_hours)
        .bind(set_cover)
        .bind(cover_url)
        .bind(set_chapter)
        .bind(current_chapter)
        .fetch_optional(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        let Some((updated_id,)) = updated else {
            return Ok(None);
        };
        self.get_item(user_id, updated_id).await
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

    async fn list_chunks(
        &self,
        user_id: Uuid,
        item_id: Uuid,
    ) -> Result<Option<Vec<KnowledgeChunk>>, KnowledgeError> {
        let exists: Option<(Uuid,)> =
            sqlx::query_as("SELECT id FROM knowledge_items WHERE user_id = $1::uuid AND id = $2")
                .bind(user_id)
                .bind(item_id)
                .fetch_optional(&self.pool)
                .await
                .map_err(KnowledgeError::store)?;
        if exists.is_none() {
            return Ok(None);
        }
        let rows: Vec<(Uuid, Uuid, String, DateTime<Utc>)> = sqlx::query_as(
            "SELECT id, knowledge_item_id, content, created_at \
             FROM knowledge_chunks \
             WHERE user_id = $1::uuid AND knowledge_item_id = $2 \
             ORDER BY created_at ASC, id ASC",
        )
        .bind(user_id)
        .bind(item_id)
        .fetch_all(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        Ok(Some(
            rows.into_iter()
                .map(
                    |(id, knowledge_item_id, content, created_at)| KnowledgeChunk {
                        id,
                        knowledge_item_id,
                        content,
                        created_at,
                    },
                )
                .collect(),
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
            .map(|token| format!("%{}%", escape_like(token)))
            .collect();
        let rows: Vec<OwnedHitRow> = sqlx::query_as(
            "SELECT i.id, i.primary_category_id, cat.name AS category_name, i.item_type, \
                    i.title, i.topics, i.progress_pct, i.goal_relevance_score, i.isbn, i.url, \
                    i.author, i.total_pages, i.estimated_hours, i.cover_url, i.current_chapter, \
                    (SELECT COUNT(*) FROM knowledge_chunks kc \
                      WHERE kc.user_id = i.user_id AND kc.knowledge_item_id = i.id) AS chunks_count, \
                    (SELECT COUNT(*) FROM knowledge_experiments ke \
                      WHERE ke.user_id = i.user_id AND ke.knowledge_item_id = i.id) AS experiments_count, \
                    i.created_at, i.updated_at, \
                    COALESCE(MAX(ts_rank(c.tsv, websearch_to_tsquery('simple', $2))), 0)::numeric(10,6) AS lex_rank, \
                    (SELECT c2.content FROM knowledge_chunks c2 \
                      WHERE c2.user_id = $1::uuid AND c2.knowledge_item_id = i.id \
                      ORDER BY ts_rank(c2.tsv, websearch_to_tsquery('simple', $2)) DESC, c2.created_at ASC \
                      LIMIT 1) AS snippet \
             FROM knowledge_items i \
             LEFT JOIN life_categories cat ON cat.id = i.primary_category_id AND cat.user_id = i.user_id \
             LEFT JOIN knowledge_chunks c ON c.knowledge_item_id = i.id AND c.user_id = i.user_id \
             WHERE i.user_id = $1::uuid \
               AND (i.title ILIKE ANY($3) \
                    OR COALESCE(i.author, '') ILIKE ANY($3) \
                    OR COALESCE(i.isbn, '') ILIKE ANY($3) \
                    OR EXISTS (SELECT 1 FROM unnest(i.topics) AS t(topic) WHERE t.topic ILIKE ANY($3)) \
                    OR c.tsv @@ websearch_to_tsquery('simple', $2)) \
             GROUP BY i.id, cat.name \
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
                    category_name: row.category_name,
                    item_type: row.item_type,
                    title: row.title,
                    topics: row.topics,
                    progress_pct: row.progress_pct,
                    goal_relevance_score: row.goal_relevance_score,
                    isbn: row.isbn,
                    url: row.url,
                    author: row.author,
                    total_pages: row.total_pages,
                    estimated_hours: row.estimated_hours,
                    cover_url: row.cover_url,
                    current_chapter: row.current_chapter,
                    chunks_count: row.chunks_count,
                    experiments_count: row.experiments_count,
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
    category_name: Option<String>,
    item_type: String,
    title: String,
    topics: Vec<String>,
    progress_pct: Decimal,
    goal_relevance_score: Option<Decimal>,
    isbn: Option<String>,
    url: Option<String>,
    author: Option<String>,
    total_pages: Option<i32>,
    estimated_hours: Option<Decimal>,
    cover_url: Option<String>,
    current_chapter: Option<String>,
    chunks_count: i64,
    experiments_count: i64,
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
