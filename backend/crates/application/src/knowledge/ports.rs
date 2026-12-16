//! Ports (traits + records) for the Module 5 knowledge use cases
//! (Doc 06 §2.2 hexagonal boundaries). Every repository method takes
//! `user_id` first so every SQL statement stays tenant-scoped.

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::finance::money::Currency;
use lifeos_domain::knowledge::error::KnowledgeError;
use lifeos_domain::knowledge::experiment::ExperimentTarget;
use lifeos_domain::knowledge::item::ItemType;
use lifeos_domain::knowledge::subscription::BillingCycle;
use lifeos_domain::knowledge::waterfall::Tier;
use rust_decimal::Decimal;
use serde::{Deserialize, Serialize};
use serde_json::Value;
use uuid::Uuid;

use super::events::KnowledgeEvent;

// ----------------------------------------------------------------- records

/// Stored `knowledge_items` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OwnedItem {
    /// Primary key.
    pub id: Uuid,
    /// Optional taxonomy category.
    pub primary_category_id: Option<Uuid>,
    /// Resource kind.
    pub item_type: ItemType,
    /// Display title.
    pub title: String,
    /// Normalized topic tags.
    pub topics: Vec<String>,
    /// Completion percentage 0..=100.
    pub progress_pct: Decimal,
    /// Deterministic Goal Relevance Score.
    pub goal_relevance_score: Option<Decimal>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
}

/// Fields for a new owned resource.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewOwnedItem {
    /// Optional taxonomy category.
    pub primary_category_id: Option<Uuid>,
    /// Resource kind.
    pub item_type: ItemType,
    /// Display title.
    pub title: String,
    /// Normalized topic tags.
    pub topics: Vec<String>,
    /// Completion percentage 0..=100.
    pub progress_pct: Decimal,
    /// Deterministic Goal Relevance Score.
    pub goal_relevance_score: Decimal,
}

/// Partial update of one owned resource (`None` leaves a field untouched).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct UpdateOwnedItem {
    /// New title.
    pub title: Option<String>,
    /// New topics.
    pub topics: Option<Vec<String>>,
    /// New progress.
    pub progress_pct: Option<Decimal>,
    /// `None` untouched, `Some(None)` clears, `Some(Some(id))` replaces.
    pub primary_category_id: Option<Option<Uuid>>,
    /// Recomputed Goal Relevance Score.
    pub goal_relevance_score: Option<Decimal>,
}

/// Stored `knowledge_chunks` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct KnowledgeChunk {
    /// Primary key.
    pub id: Uuid,
    /// Parent item.
    pub knowledge_item_id: Uuid,
    /// Chunk body used by Tier-1 RAG.
    pub content: String,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

/// One Tier-1 owned match with its best chunk snippet.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OwnedItemHit {
    /// Matched owned resource.
    pub item: OwnedItem,
    /// Best chunk snippet when chunks exist.
    pub snippet: Option<String>,
    /// Lexical ts_rank of the best chunk or title match.
    pub lex_rank: Decimal,
}

/// Stored `subscriptions` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SubscriptionRecord {
    /// Primary key.
    pub id: Uuid,
    /// Optional taxonomy category.
    pub primary_category_id: Option<Uuid>,
    /// Provider name (e.g. `almentor.net`).
    pub provider_name: String,
    /// Per-cycle cost.
    pub cost: Decimal,
    /// Cost currency.
    pub currency: Currency,
    /// Renewal cadence.
    pub billing_cycle: BillingCycle,
    /// Next renewal date when known.
    pub next_renewal_date: Option<NaiveDate>,
    /// Usage minutes over the last 30 days.
    pub last_30d_usage_min: Option<Decimal>,
    /// Whether the subscription is active.
    pub active: bool,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
}

/// Fields for a new subscription row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewSubscription {
    /// Optional taxonomy category.
    pub primary_category_id: Option<Uuid>,
    /// Provider name.
    pub provider_name: String,
    /// Per-cycle cost.
    pub cost: Decimal,
    /// Cost currency.
    pub currency: Currency,
    /// Renewal cadence.
    pub billing_cycle: BillingCycle,
    /// Next renewal date when known.
    pub next_renewal_date: Option<NaiveDate>,
}

/// Stored `subscription_catalog_items` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CatalogItem {
    /// Primary key.
    pub id: Uuid,
    /// Owning subscription.
    pub subscription_id: Uuid,
    /// Included course title.
    pub course_title: String,
    /// Course URL.
    pub url: Option<String>,
    /// Normalized topic tags.
    pub topics: Vec<String>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

/// Fields for one catalog row to index.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewCatalogItem {
    /// Included course title.
    pub course_title: String,
    /// Course URL.
    pub url: Option<String>,
    /// Normalized topic tags.
    pub topics: Vec<String>,
}

/// Tier-2 hit: one included course plus its active subscription.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CatalogHit {
    /// Matched catalog item.
    pub item: CatalogItem,
    /// Subscription provider name.
    pub provider_name: String,
    /// Subscription cost (never charged again for the included course).
    pub cost: Decimal,
    /// Subscription currency.
    pub currency: Currency,
}

/// One recurring debit group from the finance ledger.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LedgerChargeGroup {
    /// Merchant display name.
    pub merchant: String,
    /// Charge amount.
    pub amount: Decimal,
    /// Charge currency.
    pub currency: Currency,
    /// Occurrences inside the lookback window.
    pub occurrences: i64,
}

/// Active Season / Boss Fight context for Goal Relevance scoring.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct SeasonContext {
    /// Active Season name from Module 1.
    pub active_season: Option<String>,
    /// Boss Fight titles from Module 1.
    pub boss_fights: Vec<String>,
}

/// Remaining Module 4 Self-Growth / Business budget.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BudgetSnapshot {
    /// Monthly limit minus month-to-date spend.
    pub remaining: Decimal,
    /// Budget currency.
    pub currency: Currency,
}

/// One web-search result.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct SearchHit {
    /// Result title.
    pub title: String,
    /// Result URL.
    pub url: String,
    /// Result snippet.
    pub snippet: String,
}

/// Fields to persist one acquisition recommendation.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewAcquisition {
    /// Query topic as asked.
    pub query_topic: String,
    /// Tier where the waterfall resolved.
    pub tier_resolved: Tier,
    /// Serialized best free option (or first free hit).
    pub free_option: Option<Value>,
    /// Serialized paid option when Tier 4 resolved.
    pub paid_option: Option<Value>,
    /// Module 4 budget check result when Tier 4 resolved.
    pub budget_ok: Option<bool>,
}

/// Stored `acquisition_recommendations` row.
#[derive(Debug, Clone, PartialEq)]
pub struct AcquisitionRecord {
    /// Primary key.
    pub id: Uuid,
    /// Query topic as asked.
    pub query_topic: String,
    /// Tier where the waterfall resolved.
    pub tier_resolved: Tier,
    /// Serialized free option.
    pub free_option: Option<Value>,
    /// Serialized paid option.
    pub paid_option: Option<Value>,
    /// Budget check result.
    pub budget_ok: Option<bool>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

/// Fields to persist one experiment row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewExperiment {
    /// Source owned resource.
    pub knowledge_item_id: Uuid,
    /// Converter target.
    pub experiment_type: ExperimentTarget,
    /// Linked habit/task id when one was created.
    pub linked_entity_id: Option<Uuid>,
    /// Row status (`active` / `linked`).
    pub status: String,
}

/// Stored `knowledge_experiments` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ExperimentRecord {
    /// Primary key.
    pub id: Uuid,
    /// Source owned resource.
    pub knowledge_item_id: Uuid,
    /// Converter target.
    pub experiment_type: ExperimentTarget,
    /// Linked habit/task id when one was created.
    pub linked_entity_id: Option<Uuid>,
    /// Row status.
    pub status: String,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
}

// -------------------------------------------------------------------- ports

/// Persists `knowledge_items` and `knowledge_chunks`.
#[async_trait]
pub trait KnowledgeItemRepository: Send + Sync {
    /// Inserts one owned resource.
    async fn create_item(
        &self,
        user_id: Uuid,
        new: &NewOwnedItem,
    ) -> Result<OwnedItem, KnowledgeError>;

    /// Lists owned resources ordered by Goal Relevance Score desc.
    async fn list_items(
        &self,
        user_id: Uuid,
        item_type: Option<ItemType>,
    ) -> Result<Vec<OwnedItem>, KnowledgeError>;

    /// Fetches one owned resource.
    async fn get_item(
        &self,
        user_id: Uuid,
        item_id: Uuid,
    ) -> Result<Option<OwnedItem>, KnowledgeError>;

    /// Applies a partial update; `None` when the row does not exist.
    async fn update_item(
        &self,
        user_id: Uuid,
        item_id: Uuid,
        update: &UpdateOwnedItem,
    ) -> Result<Option<OwnedItem>, KnowledgeError>;

    /// Deletes one owned resource (chunks cascade); false when absent.
    async fn delete_item(&self, user_id: Uuid, item_id: Uuid) -> Result<bool, KnowledgeError>;

    /// Appends one chunk to an owned resource; `None` when the item is absent.
    async fn add_chunk(
        &self,
        user_id: Uuid,
        item_id: Uuid,
        content: &str,
    ) -> Result<Option<KnowledgeChunk>, KnowledgeError>;

    /// Tier-1 lexical search over item titles/topics and chunk tsvectors.
    async fn search_owned(
        &self,
        user_id: Uuid,
        tokens: &[String],
        limit: i64,
    ) -> Result<Vec<OwnedItemHit>, KnowledgeError>;
}

/// Persists `knowledge_experiments`.
#[async_trait]
pub trait ExperimentRepository: Send + Sync {
    /// Inserts one converted experiment.
    async fn create_experiment(
        &self,
        user_id: Uuid,
        new: &NewExperiment,
    ) -> Result<ExperimentRecord, KnowledgeError>;

    /// Lists experiments newest first.
    async fn list_experiments(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<ExperimentRecord>, KnowledgeError>;
}

/// Persists `subscriptions` and `subscription_catalog_items`.
#[async_trait]
pub trait SubscriptionRepository: Send + Sync {
    /// Inserts one manually registered subscription.
    async fn create_subscription(
        &self,
        user_id: Uuid,
        new: &NewSubscription,
    ) -> Result<SubscriptionRecord, KnowledgeError>;

    /// Upserts one ledger-detected subscription (`Some` only when newly created).
    async fn upsert_detected(
        &self,
        user_id: Uuid,
        new: &NewSubscription,
    ) -> Result<Option<SubscriptionRecord>, KnowledgeError>;

    /// Lists subscriptions for a user.
    async fn list_subscriptions(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<SubscriptionRecord>, KnowledgeError>;

    /// Fetches one subscription.
    async fn get_subscription(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
    ) -> Result<Option<SubscriptionRecord>, KnowledgeError>;

    /// Stores the refreshed 30-day usage minutes.
    async fn update_usage(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
        usage_min: Decimal,
    ) -> Result<(), KnowledgeError>;

    /// Lists indexed catalog items for one subscription.
    async fn list_catalog_items(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
    ) -> Result<Vec<CatalogItem>, KnowledgeError>;

    /// Replaces the indexed catalog of one subscription (idempotent retries).
    async fn replace_catalog_items(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
        items: &[NewCatalogItem],
    ) -> Result<usize, KnowledgeError>;

    /// Tier-2 search over included courses of active subscriptions.
    async fn search_catalog(
        &self,
        user_id: Uuid,
        tokens: &[String],
        limit: i64,
    ) -> Result<Vec<CatalogHit>, KnowledgeError>;

    /// Number of indexed catalog items for one subscription.
    async fn count_catalog_items(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
    ) -> Result<i64, KnowledgeError>;

    /// Catalog item counts per subscription for the list view (single query).
    async fn catalog_item_counts(&self, user_id: Uuid) -> Result<Vec<(Uuid, i64)>, KnowledgeError>;

    /// Every user with at least one active subscription (audit tick input).
    async fn list_active_subscription_users(&self) -> Result<Vec<Uuid>, KnowledgeError>;
}

/// Persists `acquisition_recommendations`.
#[async_trait]
pub trait AcquisitionRepository: Send + Sync {
    /// Stores one waterfall resolution.
    async fn save(
        &self,
        user_id: Uuid,
        new: &NewAcquisition,
    ) -> Result<AcquisitionRecord, KnowledgeError>;

    /// Lists past resolutions newest first.
    async fn list(&self, user_id: Uuid) -> Result<Vec<AcquisitionRecord>, KnowledgeError>;
}

/// Reads Module 1 Active Season and Boss Fight titles.
#[async_trait]
pub trait SeasonReader: Send + Sync {
    /// Returns the user's Active Season and Boss Fight titles.
    async fn season_context(&self, user_id: Uuid) -> Result<SeasonContext, KnowledgeError>;
}

/// Reads recurring debit groups from the Module 4 finance ledger.
#[async_trait]
pub trait FinanceLedgerReader: Send + Sync {
    /// Groups debits since `since` by `(merchant, amount, currency)`.
    async fn recurring_candidates(
        &self,
        user_id: Uuid,
        since: NaiveDate,
    ) -> Result<Vec<LedgerChargeGroup>, KnowledgeError>;
}

/// Reads Module 2 telemetry usage minutes for a provider.
#[async_trait]
pub trait UsageTelemetryReader: Send + Sync {
    /// Minutes logged against `provider_key` since `since` (inclusive date).
    async fn usage_minutes_last_30d(
        &self,
        user_id: Uuid,
        provider_key: &str,
        since: NaiveDate,
    ) -> Result<Decimal, KnowledgeError>;
}

/// Reads the Module 4 remaining Self-Growth / Business budget.
#[async_trait]
pub trait BudgetReader: Send + Sync {
    /// Monthly limit minus month-to-date spend; `None` when no budget exists.
    async fn budget_snapshot(
        &self,
        user_id: Uuid,
        today: NaiveDate,
    ) -> Result<Option<BudgetSnapshot>, KnowledgeError>;
}

/// Creates a Module 3 micro-habit for the converter.
#[async_trait]
pub trait HabitCreator: Send + Sync {
    /// Creates a capacity-capped micro-habit and returns its id.
    async fn create_micro_habit(
        &self,
        user_id: Uuid,
        title: String,
        today: NaiveDate,
    ) -> Result<Uuid, KnowledgeError>;
}

/// Exports a private ClickUp task (TASK-205A) for the converter.
#[async_trait]
pub trait PrivateTaskCreator: Send + Sync {
    /// Creates a task in the user's private ClickUp workspace.
    async fn create_private_task(
        &self,
        user_id: Uuid,
        title: String,
        notes: String,
    ) -> Result<Uuid, KnowledgeError>;
}

/// Pluggable web search (Doc 03 Ext-Int §3, Doc 04 §3.3). Callers must pass
/// an already PII-stripped query.
#[async_trait]
pub trait SearchProvider: Send + Sync {
    /// Runs one web search and returns up to a handful of hits.
    async fn search(&self, query: &str) -> Result<Vec<SearchHit>, KnowledgeError>;
}

/// Publishes Module 5 domain events.
#[async_trait]
pub trait KnowledgeEventPublisher: Send + Sync {
    /// Publishes one event; publishing must never fail the mutation.
    async fn publish(&self, user_id: Uuid, event: KnowledgeEvent);
}

/// Enqueues one asynchronous Subscription Catalog Research job.
#[async_trait]
pub trait CatalogResearchQueue: Send + Sync {
    /// Enqueues research for one subscription.
    async fn enqueue(&self, user_id: Uuid, subscription_id: Uuid) -> Result<(), KnowledgeError>;
}
