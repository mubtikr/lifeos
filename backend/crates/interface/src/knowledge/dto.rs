//! Request/response bodies for `/api/v1/knowledge/*`.
//!
//! Amounts travel as **decimal strings** so JSON never passes through a float
//! (Doc 03 §4.3, Doc 06 §2.3-4).

use lifeos_application::knowledge::ports::{
    AcquisitionRecord, CatalogHit, CatalogItem, ExperimentRecord, OwnedItem, OwnedItemHit,
    SearchHit, SubscriptionRecord,
};
use lifeos_application::knowledge::service::{
    AcquisitionOutcome, ConvertExperimentOutcome, PaidOption, SubscriptionSummary,
};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

/// `POST /api/v1/knowledge/items` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct CreateItemRequest {
    /// Optional taxonomy category.
    pub primary_category_id: Option<Uuid>,
    /// `book`, `course`, `playlist`, `article` or `skill`.
    pub item_type: String,
    /// Resource title.
    pub title: String,
    /// Topic tags (normalized server-side).
    #[serde(default)]
    pub topics: Vec<String>,
    /// Completion percentage decimal string (default `0`).
    pub progress_pct: Option<String>,
}

/// `PATCH /api/v1/knowledge/items/:id` body (all fields optional).
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpdateItemRequest {
    /// New title.
    pub title: Option<String>,
    /// New topic tags.
    pub topics: Option<Vec<String>>,
    /// New completion percentage decimal string.
    pub progress_pct: Option<String>,
    /// New taxonomy category when set.
    pub primary_category_id: Option<Uuid>,
    /// When true, clears `primary_category_id`.
    #[serde(default)]
    pub clear_primary_category: bool,
}

/// One owned resource.
#[derive(Debug, Serialize, ToSchema)]
pub struct ItemDto {
    /// Primary key.
    pub id: Uuid,
    /// Optional taxonomy category.
    pub primary_category_id: Option<Uuid>,
    /// Resource kind.
    pub item_type: String,
    /// Title.
    pub title: String,
    /// Topic tags.
    pub topics: Vec<String>,
    /// Decimal string percentage.
    pub progress_pct: String,
    /// Decimal string Goal Relevance Score (0.1–1.0).
    pub goal_relevance_score: Option<String>,
    /// RFC 3339 creation instant.
    pub created_at: String,
    /// RFC 3339 update instant.
    pub updated_at: String,
}

impl From<&OwnedItem> for ItemDto {
    fn from(item: &OwnedItem) -> Self {
        Self {
            id: item.id,
            primary_category_id: item.primary_category_id,
            item_type: item.item_type.as_str().to_owned(),
            title: item.title.clone(),
            topics: item.topics.clone(),
            progress_pct: item.progress_pct.to_string(),
            goal_relevance_score: item.goal_relevance_score.map(|score| score.to_string()),
            created_at: item.created_at.to_rfc3339(),
            updated_at: item.updated_at.to_rfc3339(),
        }
    }
}

/// `POST /api/v1/knowledge/items/:id/chunks` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct AddChunkRequest {
    /// Chunk body (chapter text or saved note).
    pub content: String,
}

/// One indexed chunk.
#[derive(Debug, Serialize, ToSchema)]
pub struct ChunkDto {
    /// Primary key.
    pub id: Uuid,
    /// Parent item.
    pub knowledge_item_id: Uuid,
    /// Chunk body.
    pub content: String,
    /// RFC 3339 creation instant.
    pub created_at: String,
}

/// `POST /api/v1/knowledge/subscriptions` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct RegisterSubscriptionRequest {
    /// Provider name (e.g. `almentor.net`).
    pub provider_name: String,
    /// Per-cycle cost decimal string.
    pub cost: String,
    /// ISO-4217 code; defaults to `EGP`.
    pub currency: Option<String>,
    /// `weekly`, `monthly`, `quarterly` or `yearly`.
    pub billing_cycle: String,
    /// Next renewal date `YYYY-MM-DD`.
    pub next_renewal_date: Option<String>,
}

/// One subscription row.
#[derive(Debug, Serialize, ToSchema)]
pub struct SubscriptionDto {
    /// Primary key.
    pub id: Uuid,
    /// Optional taxonomy category.
    pub primary_category_id: Option<Uuid>,
    /// Provider name.
    pub provider_name: String,
    /// Per-cycle cost decimal string.
    pub cost: String,
    /// ISO-4217 code.
    pub currency: String,
    /// Billing cycle.
    pub billing_cycle: String,
    /// Next renewal date `YYYY-MM-DD`.
    pub next_renewal_date: Option<String>,
    /// Usage minutes over the last 30 days.
    pub last_30d_usage_min: Option<String>,
    /// Whether active.
    pub active: bool,
    /// RFC 3339 creation instant.
    pub created_at: String,
    /// RFC 3339 update instant.
    pub updated_at: String,
}

impl From<&SubscriptionRecord> for SubscriptionDto {
    fn from(record: &SubscriptionRecord) -> Self {
        Self {
            id: record.id,
            primary_category_id: record.primary_category_id,
            provider_name: record.provider_name.clone(),
            cost: record.cost.to_string(),
            currency: record.currency.as_char3().to_owned(),
            billing_cycle: record.billing_cycle.as_str().to_owned(),
            next_renewal_date: record.next_renewal_date.map(|date| date.to_string()),
            last_30d_usage_min: record.last_30d_usage_min.map(|minutes| minutes.to_string()),
            active: record.active,
            created_at: record.created_at.to_rfc3339(),
            updated_at: record.updated_at.to_rfc3339(),
        }
    }
}

/// Subscription list row with its catalog count.
#[derive(Debug, Serialize, ToSchema)]
pub struct SubscriptionSummaryDto {
    /// The subscription.
    pub subscription: SubscriptionDto,
    /// Number of indexed included courses.
    pub catalog_items: i64,
}

impl From<&SubscriptionSummary> for SubscriptionSummaryDto {
    fn from(summary: &SubscriptionSummary) -> Self {
        Self {
            subscription: SubscriptionDto::from(&summary.subscription),
            catalog_items: summary.catalog_items,
        }
    }
}

/// One indexed catalog item.
#[derive(Debug, Serialize, ToSchema)]
pub struct CatalogItemDto {
    /// Primary key.
    pub id: Uuid,
    /// Owning subscription.
    pub subscription_id: Uuid,
    /// Included course title.
    pub course_title: String,
    /// Course URL.
    pub url: Option<String>,
    /// Topic tags.
    pub topics: Vec<String>,
    /// RFC 3339 creation instant.
    pub created_at: String,
}

impl From<&CatalogItem> for CatalogItemDto {
    fn from(item: &CatalogItem) -> Self {
        Self {
            id: item.id,
            subscription_id: item.subscription_id,
            course_title: item.course_title.clone(),
            url: item.url.clone(),
            topics: item.topics.clone(),
            created_at: item.created_at.to_rfc3339(),
        }
    }
}

/// Outcome of a ledger subscription sync.
#[derive(Debug, Serialize, ToSchema)]
pub struct SyncResponse {
    /// Recurring merchant groups detected.
    pub detected: usize,
    /// Newly created subscription rows.
    pub created: usize,
}

/// `POST /api/v1/knowledge/acquire-research` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct AcquireResearchRequest {
    /// What the user wants to learn or acquire.
    pub query_topic: String,
}

/// One Tier-1 owned hit.
#[derive(Debug, Serialize, ToSchema)]
pub struct OwnedHitDto {
    /// Matched resource.
    pub item: ItemDto,
    /// Best chunk snippet.
    pub snippet: Option<String>,
    /// Decimal string lexical rank.
    pub lex_rank: String,
}

impl From<&OwnedItemHit> for OwnedHitDto {
    fn from(hit: &OwnedItemHit) -> Self {
        Self {
            item: ItemDto::from(&hit.item),
            snippet: hit.snippet.clone(),
            lex_rank: hit.lex_rank.to_string(),
        }
    }
}

/// One Tier-2 included-course hit (0 EGP extra cost).
#[derive(Debug, Serialize, ToSchema)]
pub struct CatalogHitDto {
    /// Included course.
    pub item: CatalogItemDto,
    /// Subscription provider.
    pub provider_name: String,
    /// Subscription per-cycle cost.
    pub cost: String,
    /// Currency.
    pub currency: String,
}

impl From<&CatalogHit> for CatalogHitDto {
    fn from(hit: &CatalogHit) -> Self {
        Self {
            item: CatalogItemDto::from(&hit.item),
            provider_name: hit.provider_name.clone(),
            cost: hit.cost.to_string(),
            currency: hit.currency.as_char3().to_owned(),
        }
    }
}

/// One web-search hit.
#[derive(Debug, Serialize, ToSchema)]
pub struct SearchHitDto {
    /// Title.
    pub title: String,
    /// URL.
    pub url: String,
    /// Snippet.
    pub snippet: String,
}

impl From<&SearchHit> for SearchHitDto {
    fn from(hit: &SearchHit) -> Self {
        Self {
            title: hit.title.clone(),
            url: hit.url.clone(),
            snippet: hit.snippet.clone(),
        }
    }
}

/// Tier-4 paid option.
#[derive(Debug, Serialize, ToSchema)]
pub struct PaidOptionDto {
    /// Title.
    pub title: String,
    /// URL.
    pub url: String,
    /// Snippet.
    pub snippet: String,
    /// Exact price label in EGP/USD when the snippet names one.
    pub price: Option<String>,
}

impl From<&PaidOption> for PaidOptionDto {
    fn from(option: &PaidOption) -> Self {
        Self {
            title: option.title.clone(),
            url: option.url.clone(),
            snippet: option.snippet.clone(),
            price: option.price.clone(),
        }
    }
}

/// Module 4 remaining budget snapshot.
#[derive(Debug, Serialize, ToSchema)]
pub struct BudgetDto {
    /// Decimal string remaining amount.
    pub remaining: String,
    /// ISO-4217 code.
    pub currency: String,
}

/// The Acquisition ROI Card returned by the waterfall.
#[derive(Debug, Serialize, ToSchema)]
pub struct AcquireResearchResponse {
    /// Persisted recommendation id.
    pub recommendation_id: Uuid,
    /// Query topic as asked.
    pub query_topic: String,
    /// Resolved tier wire string.
    pub tier_resolved: String,
    /// Tier-1 owned hits.
    pub owned_hits: Vec<OwnedHitDto>,
    /// Tier-2 included-course hits.
    pub subscription_hits: Vec<CatalogHitDto>,
    /// Tier-3 best free alternative.
    pub free_option: Option<SearchHitDto>,
    /// Tier-4 paid option (never present when Tiers 1–2 resolved).
    pub paid_option: Option<PaidOptionDto>,
    /// Module 4 remaining budget when Tier 4 ran.
    pub budget: Option<BudgetDto>,
    /// Budget verdict when Tier 4 ran.
    pub budget_ok: Option<bool>,
}

impl From<&AcquisitionOutcome> for AcquireResearchResponse {
    fn from(outcome: &AcquisitionOutcome) -> Self {
        Self {
            recommendation_id: outcome.recommendation_id,
            query_topic: outcome.query_topic.clone(),
            tier_resolved: outcome.tier_resolved.as_str().to_owned(),
            owned_hits: outcome.owned_hits.iter().map(OwnedHitDto::from).collect(),
            subscription_hits: outcome
                .subscription_hits
                .iter()
                .map(CatalogHitDto::from)
                .collect(),
            free_option: outcome.free_option.as_ref().map(SearchHitDto::from),
            paid_option: outcome.paid_option.as_ref().map(PaidOptionDto::from),
            budget: outcome.budget.as_ref().map(|snapshot| BudgetDto {
                remaining: snapshot.remaining.to_string(),
                currency: snapshot.currency.as_char3().to_owned(),
            }),
            budget_ok: outcome.budget_ok,
        }
    }
}

/// Persisted acquisition recommendation row.
#[derive(Debug, Serialize, ToSchema)]
pub struct AcquisitionRecordDto {
    /// Primary key.
    pub id: Uuid,
    /// Query topic.
    pub query_topic: String,
    /// Resolved tier wire string.
    pub tier_resolved: String,
    /// Budget verdict when present.
    pub budget_ok: Option<bool>,
    /// RFC 3339 creation instant.
    pub created_at: String,
}

impl From<&AcquisitionRecord> for AcquisitionRecordDto {
    fn from(record: &AcquisitionRecord) -> Self {
        Self {
            id: record.id,
            query_topic: record.query_topic.clone(),
            tier_resolved: record.tier_resolved.as_str().to_owned(),
            budget_ok: record.budget_ok,
            created_at: record.created_at.to_rfc3339(),
        }
    }
}

/// `POST /api/v1/knowledge/experiments` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct ConvertExperimentRequest {
    /// Source owned resource.
    pub knowledge_item_id: Uuid,
    /// `seven_day_experiment`, `micro_habit` or `clickup_task`.
    pub target: String,
    /// Action title.
    pub title: String,
    /// Optional notes (ClickUp task body).
    #[serde(default)]
    pub notes: String,
}

/// One experiment row.
#[derive(Debug, Serialize, ToSchema)]
pub struct ExperimentDto {
    /// Primary key.
    pub id: Uuid,
    /// Source owned resource.
    pub knowledge_item_id: Uuid,
    /// Conversion target.
    pub experiment_type: String,
    /// Linked habit/task id when created.
    pub linked_entity_id: Option<Uuid>,
    /// Row status.
    pub status: String,
    /// RFC 3339 creation instant.
    pub created_at: String,
    /// RFC 3339 update instant.
    pub updated_at: String,
}

impl From<&ExperimentRecord> for ExperimentDto {
    fn from(record: &ExperimentRecord) -> Self {
        Self {
            id: record.id,
            knowledge_item_id: record.knowledge_item_id,
            experiment_type: record.experiment_type.as_str().to_owned(),
            linked_entity_id: record.linked_entity_id,
            status: record.status.clone(),
            created_at: record.created_at.to_rfc3339(),
            updated_at: record.updated_at.to_rfc3339(),
        }
    }
}

/// Response for the experiment converter.
#[derive(Debug, Serialize, ToSchema)]
pub struct ConvertExperimentResponse {
    /// Persisted experiment.
    pub experiment: ExperimentDto,
    /// Linked habit/task id when created.
    pub linked_entity_id: Option<Uuid>,
}

impl From<&ConvertExperimentOutcome> for ConvertExperimentResponse {
    fn from(outcome: &ConvertExperimentOutcome) -> Self {
        Self {
            experiment: ExperimentDto::from(&outcome.experiment),
            linked_entity_id: outcome.linked_entity_id,
        }
    }
}
