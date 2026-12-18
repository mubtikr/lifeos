//! `life_categories` repository for finance category assignment (T-P5-05).

use async_trait::async_trait;
use lifeos_application::finance::ports::{CategoryRepository, LifeCategory};
use lifeos_application::finance::FinanceError;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed life-category adapter (tenanted on every statement).
pub struct PgCategoryRepository {
    pool: PgPool,
}

impl PgCategoryRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct CategoryRow {
    id: Uuid,
    pillar_id: Uuid,
    parent_category_id: Option<Uuid>,
    name: String,
    slug: String,
    icon_key: Option<String>,
    color_override_hex: Option<String>,
    is_pinned_hub: bool,
}

impl From<CategoryRow> for LifeCategory {
    fn from(row: CategoryRow) -> Self {
        Self {
            id: row.id,
            pillar_id: row.pillar_id,
            parent_category_id: row.parent_category_id,
            name: row.name,
            slug: row.slug,
            icon_key: row.icon_key,
            color_override_hex: row.color_override_hex,
            is_pinned_hub: row.is_pinned_hub,
        }
    }
}

#[async_trait]
impl CategoryRepository for PgCategoryRepository {
    async fn list(&self, user_id: Uuid) -> Result<Vec<LifeCategory>, FinanceError> {
        let rows: Vec<CategoryRow> = sqlx::query_as(
            "SELECT id, pillar_id, parent_category_id, name, slug, icon_key, \
                    color_override_hex, is_pinned_hub \
             FROM life_categories WHERE user_id = $1::uuid ORDER BY name, slug, id",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(FinanceError::store)?;
        Ok(rows.into_iter().map(LifeCategory::from).collect())
    }

    async fn exists(&self, user_id: Uuid, category_id: Uuid) -> Result<bool, FinanceError> {
        sqlx::query_scalar::<_, bool>(
            "SELECT EXISTS(SELECT 1 FROM life_categories \
             WHERE user_id = $1::uuid AND id = $2)",
        )
        .bind(user_id)
        .bind(category_id)
        .fetch_one(&self.pool)
        .await
        .map_err(FinanceError::store)
    }
}
