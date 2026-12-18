//! `subscriptions` and `subscription_catalog_items` SQLx repositories
//! (Doc 07 §2 Module 5; tenanted on `user_id` in every query).

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::knowledge::ports::{
    CatalogHit, CatalogItem, CatalogStatus, NewCatalogItem, NewSubscription, SubscriptionRecord,
    SubscriptionRepository, SubscriptionUpdate,
};
use lifeos_domain::finance::money::Currency;
use lifeos_domain::knowledge::subscription::BillingCycle;
use lifeos_domain::knowledge::KnowledgeError;
use rust_decimal::Decimal;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed subscription + catalog repository.
pub struct PgSubscriptionRepository {
    pool: PgPool,
}

impl PgSubscriptionRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct SubscriptionRow {
    id: Uuid,
    primary_category_id: Option<Uuid>,
    provider_name: String,
    provider_url: Option<String>,
    cost: Decimal,
    currency: String,
    billing_cycle: String,
    next_renewal_date: Option<NaiveDate>,
    last_30d_usage_min: Option<Decimal>,
    usage_source: String,
    active: bool,
    last_synced_at: Option<DateTime<Utc>>,
    catalog_status: String,
    catalog_indexed_at: Option<DateTime<Utc>>,
    created_at: DateTime<Utc>,
    updated_at: DateTime<Utc>,
}

impl TryFrom<SubscriptionRow> for SubscriptionRecord {
    type Error = KnowledgeError;

    fn try_from(row: SubscriptionRow) -> Result<Self, Self::Error> {
        let currency = Currency::parse_char3(&row.currency).map_err(KnowledgeError::store)?;
        let billing_cycle = BillingCycle::parse(&row.billing_cycle).ok_or_else(|| {
            KnowledgeError::store(format!("unknown billing_cycle: {}", row.billing_cycle))
        })?;
        let catalog_status = CatalogStatus::parse(&row.catalog_status).ok_or_else(|| {
            KnowledgeError::store(format!("unknown catalog_status: {}", row.catalog_status))
        })?;
        Ok(Self {
            id: row.id,
            primary_category_id: row.primary_category_id,
            provider_name: row.provider_name,
            provider_url: row.provider_url,
            cost: row.cost,
            currency,
            billing_cycle,
            next_renewal_date: row.next_renewal_date,
            last_30d_usage_min: row.last_30d_usage_min,
            usage_source: row.usage_source,
            active: row.active,
            last_synced_at: row.last_synced_at,
            catalog_status,
            catalog_indexed_at: row.catalog_indexed_at,
            created_at: row.created_at,
            updated_at: row.updated_at,
        })
    }
}

const SUBSCRIPTION_COLUMNS: &str = "id, primary_category_id, provider_name, provider_url, cost, \
     currency, billing_cycle, next_renewal_date, last_30d_usage_min, usage_source, active, \
     last_synced_at, catalog_status, catalog_indexed_at, created_at, updated_at";

#[async_trait]
impl SubscriptionRepository for PgSubscriptionRepository {
    async fn create_subscription(
        &self,
        user_id: Uuid,
        new: &NewSubscription,
    ) -> Result<SubscriptionRecord, KnowledgeError> {
        let row: SubscriptionRow = sqlx::query_as(sqlx::AssertSqlSafe(format!(
            "INSERT INTO subscriptions \
             (user_id, primary_category_id, provider_name, provider_url, cost, currency, \
              billing_cycle, next_renewal_date) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6, $7, $8) \
             RETURNING {SUBSCRIPTION_COLUMNS}"
        )))
        .bind(user_id)
        .bind(new.primary_category_id)
        .bind(&new.provider_name)
        .bind(&new.provider_url)
        .bind(new.cost)
        .bind(new.currency.as_char3())
        .bind(new.billing_cycle.as_str())
        .bind(new.next_renewal_date)
        .fetch_one(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        SubscriptionRecord::try_from(row)
    }

    async fn upsert_detected(
        &self,
        user_id: Uuid,
        new: &NewSubscription,
    ) -> Result<Option<SubscriptionRecord>, KnowledgeError> {
        let mut tx = self.pool.begin().await.map_err(KnowledgeError::store)?;
        let existing: Option<(Uuid,)> = sqlx::query_as(
            "SELECT id FROM subscriptions \
             WHERE user_id = $1::uuid AND lower(provider_name) = lower($2) AND active = TRUE \
             ORDER BY created_at ASC LIMIT 1 \
             FOR UPDATE",
        )
        .bind(user_id)
        .bind(&new.provider_name)
        .fetch_optional(&mut *tx)
        .await
        .map_err(KnowledgeError::store)?;
        if let Some((id,)) = existing {
            sqlx::query(
                "UPDATE subscriptions SET \
                   cost = $3, currency = $4, billing_cycle = $5, \
                   next_renewal_date = COALESCE($6, next_renewal_date), \
                   primary_category_id = COALESCE($7, primary_category_id), \
                   provider_url = COALESCE(provider_url, $8), \
                   last_synced_at = NOW(), \
                   updated_at = NOW() \
                 WHERE user_id = $1::uuid AND id = $2",
            )
            .bind(user_id)
            .bind(id)
            .bind(new.cost)
            .bind(new.currency.as_char3())
            .bind(new.billing_cycle.as_str())
            .bind(new.next_renewal_date)
            .bind(new.primary_category_id)
            .bind(&new.provider_url)
            .execute(&mut *tx)
            .await
            .map_err(KnowledgeError::store)?;
            tx.commit().await.map_err(KnowledgeError::store)?;
            return Ok(None);
        }
        let row: SubscriptionRow = sqlx::query_as(sqlx::AssertSqlSafe(format!(
            "INSERT INTO subscriptions \
             (user_id, primary_category_id, provider_name, provider_url, cost, currency, \
              billing_cycle, next_renewal_date, last_synced_at) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6, $7, $8, NOW()) \
             RETURNING {SUBSCRIPTION_COLUMNS}"
        )))
        .bind(user_id)
        .bind(new.primary_category_id)
        .bind(&new.provider_name)
        .bind(&new.provider_url)
        .bind(new.cost)
        .bind(new.currency.as_char3())
        .bind(new.billing_cycle.as_str())
        .bind(new.next_renewal_date)
        .fetch_one(&mut *tx)
        .await
        .map_err(KnowledgeError::store)?;
        tx.commit().await.map_err(KnowledgeError::store)?;
        SubscriptionRecord::try_from(row).map(Some)
    }

    async fn list_subscriptions(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<SubscriptionRecord>, KnowledgeError> {
        let rows: Vec<SubscriptionRow> = sqlx::query_as(sqlx::AssertSqlSafe(format!(
            "SELECT {SUBSCRIPTION_COLUMNS} \
             FROM subscriptions \
             WHERE user_id = $1::uuid \
             ORDER BY active DESC, created_at DESC, id DESC"
        )))
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        rows.into_iter().map(SubscriptionRecord::try_from).collect()
    }

    async fn get_subscription(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
    ) -> Result<Option<SubscriptionRecord>, KnowledgeError> {
        let row: Option<SubscriptionRow> = sqlx::query_as(sqlx::AssertSqlSafe(format!(
            "SELECT {SUBSCRIPTION_COLUMNS} \
             FROM subscriptions \
             WHERE user_id = $1::uuid AND id = $2"
        )))
        .bind(user_id)
        .bind(subscription_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        row.map(SubscriptionRecord::try_from).transpose()
    }

    async fn update_usage(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
        usage_min: Decimal,
    ) -> Result<(), KnowledgeError> {
        sqlx::query(
            "UPDATE subscriptions \
             SET last_30d_usage_min = $3, usage_source = 'telemetry', updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(subscription_id)
        .bind(usage_min)
        .execute(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        Ok(())
    }

    async fn update_subscription(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
        update: &SubscriptionUpdate,
    ) -> Result<Option<SubscriptionRecord>, KnowledgeError> {
        let row: Option<SubscriptionRow> = sqlx::query_as(sqlx::AssertSqlSafe(format!(
            "UPDATE subscriptions SET \
               provider_name = $3, \
               provider_url = $4, \
               cost = $5, \
               currency = $6, \
               billing_cycle = $7, \
               next_renewal_date = $8, \
               active = $9, \
               updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2 \
             RETURNING {SUBSCRIPTION_COLUMNS}"
        )))
        .bind(user_id)
        .bind(subscription_id)
        .bind(&update.provider_name)
        .bind(&update.provider_url)
        .bind(update.cost)
        .bind(update.currency.as_char3())
        .bind(update.billing_cycle.as_str())
        .bind(update.next_renewal_date)
        .bind(update.active)
        .fetch_optional(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        row.map(SubscriptionRecord::try_from).transpose()
    }

    async fn update_catalog_status(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
        status: CatalogStatus,
        indexed_at: Option<DateTime<Utc>>,
    ) -> Result<(), KnowledgeError> {
        sqlx::query(
            "UPDATE subscriptions SET \
               catalog_status = $3, \
               catalog_indexed_at = CASE \
                 WHEN $3 = 'pending' THEN NULL \
                 WHEN $3 = 'failed' THEN catalog_indexed_at \
                 ELSE COALESCE($4::timestamptz, NOW()) \
               END, \
               last_synced_at = CASE \
                 WHEN $3 IN ('indexed', 'empty') THEN COALESCE($4::timestamptz, NOW()) \
                 ELSE last_synced_at \
               END, \
               updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(subscription_id)
        .bind(status.as_str())
        .bind(indexed_at)
        .execute(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        Ok(())
    }

    async fn list_catalog_items(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
    ) -> Result<Vec<CatalogItem>, KnowledgeError> {
        let rows: Vec<CatalogRow> = sqlx::query_as(
            "SELECT ci.id, ci.subscription_id, ci.course_title, ci.url, ci.topics, \
                    ci.goal_relevance_score, ci.duration_min, ci.indexed_at, ci.created_at, \
                    s.provider_url \
             FROM subscription_catalog_items ci \
             JOIN subscriptions s ON s.id = ci.subscription_id AND s.user_id = ci.user_id \
             WHERE ci.user_id = $1::uuid AND ci.subscription_id = $2 \
             ORDER BY ci.created_at ASC, ci.id ASC",
        )
        .bind(user_id)
        .bind(subscription_id)
        .fetch_all(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        Ok(rows.into_iter().map(CatalogRow::into_item).collect())
    }

    async fn replace_catalog_items(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
        items: &[NewCatalogItem],
    ) -> Result<usize, KnowledgeError> {
        let mut tx = self.pool.begin().await.map_err(KnowledgeError::store)?;
        sqlx::query(
            "DELETE FROM subscription_catalog_items \
             WHERE user_id = $1::uuid AND subscription_id = $2",
        )
        .bind(user_id)
        .bind(subscription_id)
        .execute(&mut *tx)
        .await
        .map_err(KnowledgeError::store)?;
        let mut inserted = 0_usize;
        for item in items {
            let row: Option<(Uuid,)> = sqlx::query_as(
                "INSERT INTO subscription_catalog_items \
                 (user_id, subscription_id, course_title, url, topics, \
                  goal_relevance_score, duration_min) \
                 SELECT $1::uuid, s.id, $3, $4, $5, $6, $7 \
                 FROM subscriptions s \
                 WHERE s.id = $2 AND s.user_id = $1::uuid \
                 RETURNING id",
            )
            .bind(user_id)
            .bind(subscription_id)
            .bind(&item.course_title)
            .bind(&item.url)
            .bind(&item.topics)
            .bind(item.goal_relevance_score)
            .bind(item.duration_min)
            .fetch_optional(&mut *tx)
            .await
            .map_err(KnowledgeError::store)?;
            if row.is_some() {
                inserted += 1;
            }
        }
        tx.commit().await.map_err(KnowledgeError::store)?;
        Ok(inserted)
    }

    async fn search_catalog(
        &self,
        user_id: Uuid,
        tokens: &[String],
        limit: i64,
    ) -> Result<Vec<CatalogHit>, KnowledgeError> {
        let patterns: Vec<String> = tokens
            .iter()
            .map(|token| format!("%{}%", token.replace('%', "\\%").replace('_', "\\_")))
            .collect();
        let rows: Vec<CatalogHitRow> = sqlx::query_as(
            "SELECT ci.id, ci.subscription_id, ci.course_title, ci.url, ci.topics, \
                    ci.goal_relevance_score, ci.duration_min, ci.indexed_at, ci.created_at, \
                    s.provider_name, s.provider_url, s.cost, s.currency \
             FROM subscription_catalog_items ci \
             JOIN subscriptions s ON s.id = ci.subscription_id AND s.user_id = ci.user_id \
             WHERE ci.user_id = $1::uuid AND s.active = TRUE \
               AND (ci.course_title ILIKE ANY($2) \
                    OR EXISTS (SELECT 1 FROM unnest(ci.topics) AS t(topic) WHERE t.topic ILIKE ANY($2))) \
             ORDER BY s.cost ASC, ci.created_at DESC \
             LIMIT $3",
        )
        .bind(user_id)
        .bind(&patterns)
        .bind(limit)
        .fetch_all(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        rows.into_iter().map(CatalogHitRow::into_hit).collect()
    }

    async fn count_catalog_items(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
    ) -> Result<i64, KnowledgeError> {
        let (count,): (i64,) = sqlx::query_as(
            "SELECT COUNT(*) FROM subscription_catalog_items \
             WHERE user_id = $1::uuid AND subscription_id = $2",
        )
        .bind(user_id)
        .bind(subscription_id)
        .fetch_one(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        Ok(count)
    }

    async fn catalog_item_counts(&self, user_id: Uuid) -> Result<Vec<(Uuid, i64)>, KnowledgeError> {
        let rows: Vec<(Uuid, i64)> = sqlx::query_as(
            "SELECT subscription_id, COUNT(*) \
             FROM subscription_catalog_items \
             WHERE user_id = $1::uuid \
             GROUP BY subscription_id",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        Ok(rows)
    }

    async fn list_active_subscription_users(&self) -> Result<Vec<Uuid>, KnowledgeError> {
        let users: Vec<(Uuid,)> = sqlx::query_as(
            "SELECT DISTINCT user_id FROM subscriptions WHERE active = TRUE ORDER BY user_id ASC",
        )
        .fetch_all(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        Ok(users.into_iter().map(|(user_id,)| user_id).collect())
    }
}

#[derive(sqlx::FromRow)]
struct CatalogRow {
    id: Uuid,
    subscription_id: Uuid,
    course_title: String,
    url: Option<String>,
    topics: Vec<String>,
    goal_relevance_score: Option<Decimal>,
    duration_min: Option<i32>,
    indexed_at: DateTime<Utc>,
    created_at: DateTime<Utc>,
    provider_url: Option<String>,
}

impl CatalogRow {
    fn into_item(self) -> CatalogItem {
        CatalogItem {
            id: self.id,
            subscription_id: self.subscription_id,
            course_title: self.course_title,
            url: self.url,
            topics: self.topics,
            goal_relevance_score: self.goal_relevance_score,
            duration_min: self.duration_min,
            indexed_at: self.indexed_at,
            provider_url: self.provider_url,
            created_at: self.created_at,
        }
    }
}

#[derive(sqlx::FromRow)]
struct CatalogHitRow {
    id: Uuid,
    subscription_id: Uuid,
    course_title: String,
    url: Option<String>,
    topics: Vec<String>,
    goal_relevance_score: Option<Decimal>,
    duration_min: Option<i32>,
    indexed_at: DateTime<Utc>,
    created_at: DateTime<Utc>,
    provider_name: String,
    provider_url: Option<String>,
    cost: Decimal,
    currency: String,
}

impl CatalogHitRow {
    fn into_hit(self) -> Result<CatalogHit, KnowledgeError> {
        let currency = Currency::parse_char3(&self.currency).map_err(KnowledgeError::store)?;
        Ok(CatalogHit {
            item: CatalogItem {
                id: self.id,
                subscription_id: self.subscription_id,
                course_title: self.course_title,
                url: self.url,
                topics: self.topics,
                goal_relevance_score: self.goal_relevance_score,
                duration_min: self.duration_min,
                indexed_at: self.indexed_at,
                provider_url: self.provider_url,
                created_at: self.created_at,
            },
            provider_name: self.provider_name,
            cost: self.cost,
            currency,
        })
    }
}
