//! Module 5 knowledge use cases (TASK-402A): owned resources CRUD ranked by
//! Goal Relevance Score, active subscriptions intelligence (pull-sync from the
//! finance ledger + catalog indexing), the 4-tier value-first acquisition
//! waterfall, the 5-day renewal audit and the experiment converter
//! (Doc 03 §5.2, Doc 07 §5).

use std::collections::HashSet;
use std::sync::{Arc, Mutex};

use chrono::{Days, NaiveDate, Utc};
use lifeos_domain::finance::money::Currency;
use lifeos_domain::finance::parser::is_subscription_merchant;
use lifeos_domain::knowledge::audit::is_unused_warning_due;
use lifeos_domain::knowledge::error::KnowledgeError;
use lifeos_domain::knowledge::experiment::ExperimentTarget;
use lifeos_domain::knowledge::item::{
    normalize_topics, validate_progress, validate_title, ItemType,
};
use lifeos_domain::knowledge::pii::sanitize_query;
use lifeos_domain::knowledge::pricing::{extract_price, format_price};
use lifeos_domain::knowledge::relevance::{score, tokenize};
use lifeos_domain::knowledge::subscription::{annual_cost, validate_provider, BillingCycle};
use lifeos_domain::knowledge::waterfall::{resolve_tier, Tier, TierEvidence};
use rust_decimal::Decimal;
use uuid::Uuid;

use super::events::KnowledgeEvent;
use super::ports::{
    AcquisitionRecord, AcquisitionRepository, BudgetReader, BudgetSnapshot, CatalogHit,
    CatalogItem, CatalogResearchQueue, CatalogStatus, ExperimentRecord, ExperimentRepository,
    FinanceLedgerReader, HabitCreator, ItemListFilter, ItemSort, KnowledgeChunk,
    KnowledgeEventPublisher, KnowledgeItemRepository, NewAcquisition, NewCatalogItem,
    NewExperiment, NewOwnedItem, NewSubscription, OwnedItem, OwnedItemHit, PrivateTaskCreator,
    SearchHit, SearchProvider, SeasonReader, SubscriptionRecord, SubscriptionRepository,
    SubscriptionUpdate, UpdateOwnedItem, UsageTelemetryReader,
};

/// Tier-1/Tier-2 maximum hits returned by the waterfall.
const WATERFALL_HIT_LIMIT: i64 = 5;
/// Maximum web candidates returned for the top-N list.
const WATERFALL_CANDIDATE_LIMIT: usize = 5;
/// Maximum characters accepted for an acquisition query or library search.
const MAX_QUERY_CHARS: usize = 200;
/// Default page size for `GET /knowledge/items`.
const DEFAULT_ITEM_PAGE_LIMIT: u32 = 20;
/// Maximum page size for `GET /knowledge/items`.
const MAX_ITEM_PAGE_LIMIT: u32 = 100;
/// Lookback window (days) for recurring finance charges.
const LEDGER_LOOKBACK_DAYS: u64 = 31;
/// 30-day telemetry window for usage minutes.
const USAGE_WINDOW_DAYS: u64 = 30;

/// All ports the knowledge service depends on.
pub struct KnowledgePorts {
    /// Owned resources + chunks.
    pub items: Arc<dyn KnowledgeItemRepository>,
    /// Converted experiments.
    pub experiments: Arc<dyn ExperimentRepository>,
    /// Subscriptions + catalog items.
    pub subscriptions: Arc<dyn SubscriptionRepository>,
    /// Persisted acquisition recommendations.
    pub acquisitions: Arc<dyn AcquisitionRepository>,
    /// Module 1 Active Season reader.
    pub seasons: Arc<dyn SeasonReader>,
    /// Module 4 finance ledger reader.
    pub ledger: Arc<dyn FinanceLedgerReader>,
    /// Module 2 telemetry usage reader.
    pub telemetry: Arc<dyn UsageTelemetryReader>,
    /// Module 4 budget reader.
    pub budgets: Arc<dyn BudgetReader>,
    /// Module 3 micro-habit creator.
    pub habits: Arc<dyn HabitCreator>,
    /// Private ClickUp task exporter.
    pub tasks: Arc<dyn PrivateTaskCreator>,
    /// Pluggable web search provider.
    pub search: Arc<dyn SearchProvider>,
    /// Domain event publisher.
    pub events: Arc<dyn KnowledgeEventPublisher>,
    /// Async catalog-research queue.
    pub research_queue: Arc<dyn CatalogResearchQueue>,
}

/// Input to create an owned resource.
#[derive(Debug, Clone)]
pub struct CreateItemCommand {
    /// Optional taxonomy category.
    pub primary_category_id: Option<Uuid>,
    /// Resource kind.
    pub item_type: ItemType,
    /// Title.
    pub title: String,
    /// Topic tags.
    pub topics: Vec<String>,
    /// Completion percentage.
    pub progress_pct: Decimal,
    /// Optional ISBN.
    pub isbn: Option<String>,
    /// Optional canonical resource URL.
    pub url: Option<String>,
    /// Optional author / instructor.
    pub author: Option<String>,
    /// Optional page count.
    pub total_pages: Option<i32>,
    /// Optional estimated study hours.
    pub estimated_hours: Option<Decimal>,
    /// Optional cover image URL.
    pub cover_url: Option<String>,
}

/// Input to partially update an owned resource.
#[derive(Debug, Clone, Default)]
pub struct UpdateItemCommand {
    /// New title.
    pub title: Option<String>,
    /// New topic tags.
    pub topics: Option<Vec<String>>,
    /// New completion percentage.
    pub progress_pct: Option<Decimal>,
    /// `None` untouched, `Some(None)` clears, `Some(Some(id))` replaces.
    pub primary_category_id: Option<Option<Uuid>>,
    /// `None` untouched, `Some(None)` clears, `Some(Some(value))` replaces.
    pub isbn: Option<Option<String>>,
    /// `None` untouched, `Some(None)` clears, `Some(Some(value))` replaces.
    pub url: Option<Option<String>>,
    /// `None` untouched, `Some(None)` clears, `Some(Some(value))` replaces.
    pub author: Option<Option<String>>,
    /// `None` untouched, `Some(None)` clears, `Some(Some(value))` replaces.
    pub total_pages: Option<Option<i32>>,
    /// `None` untouched, `Some(None)` clears, `Some(Some(value))` replaces.
    pub estimated_hours: Option<Option<Decimal>>,
    /// `None` untouched, `Some(None)` clears, `Some(Some(value))` replaces.
    pub cover_url: Option<Option<String>>,
    /// `None` untouched, `Some(None)` clears, `Some(Some(value))` replaces.
    pub current_chapter: Option<Option<String>>,
}

/// Filters + pagination input for `list_items`.
#[derive(Debug, Clone, Default)]
pub struct ListItemsCommand {
    /// Optional free-text query (≤200 chars).
    pub q: Option<String>,
    /// Optional item type filter.
    pub item_type: Option<ItemType>,
    /// Optional category filter.
    pub primary_category_id: Option<Uuid>,
    /// Sort order (defaults to relevance).
    pub sort: ItemSort,
    /// Requested page size (defaults to 20, capped at 100).
    pub limit: Option<u32>,
    /// Opaque cursor from a previous page.
    pub cursor: Option<String>,
}

/// One page of owned resources.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ItemPage {
    /// Rows on this page.
    pub items: Vec<OwnedItem>,
    /// Opaque cursor for the next page when more rows exist.
    pub next_cursor: Option<String>,
}

/// Input to manually register a subscription.
#[derive(Debug, Clone)]
pub struct RegisterSubscriptionCommand {
    /// Provider name.
    pub provider_name: String,
    /// Per-cycle cost.
    pub cost: Decimal,
    /// Cost currency.
    pub currency: Currency,
    /// Billing cycle wire string.
    pub billing_cycle: String,
    /// Next renewal date when known.
    pub next_renewal_date: Option<NaiveDate>,
}

/// Input to edit or cancel a subscription (all fields optional).
#[derive(Debug, Clone, Default)]
pub struct UpdateSubscriptionCommand {
    /// New provider name.
    pub provider_name: Option<String>,
    /// New per-cycle cost.
    pub cost: Option<Decimal>,
    /// New currency.
    pub currency: Option<Currency>,
    /// New billing cycle wire string.
    pub billing_cycle: Option<String>,
    /// `None` untouched, `Some(None)` clears, `Some(Some(date))` replaces.
    pub next_renewal_date: Option<Option<NaiveDate>>,
    /// `Some(false)` marks the subscription cancelled.
    pub active: Option<bool>,
}

/// Subscription list row with its catalog count.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SubscriptionSummary {
    /// Stored subscription.
    pub subscription: SubscriptionRecord,
    /// Number of indexed included courses.
    pub catalog_items: i64,
}

/// Outcome of one ledger sync.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SyncSummary {
    /// Recurring merchant groups considered.
    pub detected: usize,
    /// Newly persisted subscription rows.
    pub created: usize,
}

/// A Tier-4 paid candidate (Doc 03 §5.2-13).
#[derive(Debug, Clone, PartialEq, Eq, serde::Serialize, serde::Deserialize)]
pub struct PaidOption {
    /// Candidate title.
    pub title: String,
    /// Candidate URL.
    pub url: String,
    /// Candidate snippet.
    pub snippet: String,
    /// Exact price label in EGP/USD when the snippet names one.
    pub price: Option<String>,
}

/// Outcome status of the acquisition waterfall (distinct from provider failure).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AcquisitionStatus {
    /// A tier resolved a recommendation.
    Resolved,
    /// Every tier ran without finding a recommendation (HTTP 200, not 404).
    NoResults,
}

impl AcquisitionStatus {
    /// Wire string returned to clients.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Resolved => "resolved",
            Self::NoResults => "no_results",
        }
    }
}

/// A tier that was not evaluated (or came back empty) with its reason.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SkippedTier {
    /// Tier wire string.
    pub tier: String,
    /// Machine-readable reason code.
    pub reason: String,
}

/// One top-N web candidate returned alongside the best option.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AcquisitionCandidate {
    /// `free_alternative` or `paid`.
    pub kind: String,
    /// Candidate title.
    pub title: String,
    /// Candidate URL.
    pub url: String,
    /// Candidate snippet.
    pub snippet: String,
    /// Exact price label when one was parsed.
    pub price: Option<String>,
}

/// Outcome of the 4-tier acquisition waterfall.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AcquisitionOutcome {
    /// Persisted `acquisition_recommendations.id`.
    pub recommendation_id: Uuid,
    /// Query topic as asked.
    pub query_topic: String,
    /// `resolved` or `no_results`.
    pub status: AcquisitionStatus,
    /// Tier where the waterfall resolved; `None` when `no_results`.
    pub tier_resolved: Option<Tier>,
    /// Why the waterfall resolved or returned no results.
    pub resolution_reason: Option<String>,
    /// Tier-1 owned hits (empty unless Tier 1 resolved).
    pub owned_hits: Vec<OwnedItemHit>,
    /// Tier-2 included-course hits (empty unless Tier 2 resolved).
    pub subscription_hits: Vec<CatalogHit>,
    /// Tier-3 best free alternative.
    pub free_option: Option<SearchHit>,
    /// Tier-4 paid option (never present when Tiers 1–2 resolved).
    pub paid_option: Option<PaidOption>,
    /// Module 4 budget snapshot when Tier 4 ran.
    pub budget: Option<BudgetSnapshot>,
    /// Budget verdict when Tier 4 ran.
    pub budget_ok: Option<bool>,
    /// True when a web search was served by a degraded/fallback provider path.
    pub search_degraded: bool,
    /// Tiers bypassed or empty along the waterfall.
    pub skipped_tiers: Vec<SkippedTier>,
    /// Top-N web candidates (Tier 3/4 hits).
    pub candidates: Vec<AcquisitionCandidate>,
    /// When the recommendation row was persisted.
    pub created_at: chrono::DateTime<Utc>,
}

/// Input to the experiment converter.
#[derive(Debug, Clone)]
pub struct ConvertExperimentCommand {
    /// Source owned resource.
    pub knowledge_item_id: Uuid,
    /// Converter target [A]/[B]/[C].
    pub target: ExperimentTarget,
    /// Action title.
    pub title: String,
    /// Optional notes (used for the ClickUp task body).
    pub notes: String,
}

/// Outcome of one conversion.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ConvertExperimentOutcome {
    /// Persisted experiment row.
    pub experiment: ExperimentRecord,
    /// Linked habit/task id when one was created.
    pub linked_entity_id: Option<Uuid>,
}

/// One emitted renewal warning.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RenewalWarning {
    /// Subscription id.
    pub subscription_id: Uuid,
    /// Provider name.
    pub provider: String,
    /// Renewal date inside the 5-day window.
    pub renewal_date: NaiveDate,
    /// Exact annual savings if cancelled.
    pub annual_savings: Decimal,
    /// Currency of the savings.
    pub currency: Currency,
}

/// Per-user renewal audit summary.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RenewalAuditSummary {
    /// Active subscriptions checked.
    pub checked: usize,
    /// Warnings emitted during this run.
    pub warned: usize,
    /// The emitted warnings.
    pub warnings: Vec<RenewalWarning>,
}

/// Audit tick across every user with active subscriptions.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct AuditTickSummary {
    /// Users scanned.
    pub users: usize,
    /// Warnings emitted.
    pub warned: usize,
}

/// Module 5 use-case service.
pub struct KnowledgeService {
    ports: KnowledgePorts,
    emitted_warnings: Mutex<HashSet<(Uuid, Uuid, NaiveDate)>>,
}

impl KnowledgeService {
    /// Builds the service from its ports.
    #[must_use]
    pub fn new(ports: KnowledgePorts) -> Self {
        Self {
            ports,
            emitted_warnings: Mutex::new(HashSet::new()),
        }
    }

    /// Creates an owned resource and persists its Goal Relevance Score.
    pub async fn create_item(
        &self,
        user_id: Uuid,
        command: CreateItemCommand,
    ) -> Result<OwnedItem, KnowledgeError> {
        let title = validate_title(&command.title)?;
        let topics = normalize_topics(&command.topics)?;
        let progress_pct = validate_progress(command.progress_pct)?;
        let isbn = validate_isbn(command.isbn)?;
        let url = validate_url(command.url, "url")?;
        let author = validate_optional_text(command.author, "author", 200)?;
        let total_pages = command
            .total_pages
            .map(validate_total_pages_value)
            .transpose()?;
        let estimated_hours = command
            .estimated_hours
            .map(validate_estimated_hours_value)
            .transpose()?;
        let cover_url = validate_url(command.cover_url, "cover_url")?;
        let season = self.ports.seasons.season_context(user_id).await?;
        let goal_relevance_score = score(
            &title,
            &topics,
            season.active_season.as_deref(),
            &season.boss_fights,
        );
        self.ports
            .items
            .create_item(
                user_id,
                &NewOwnedItem {
                    primary_category_id: command.primary_category_id,
                    item_type: command.item_type,
                    title,
                    topics,
                    progress_pct,
                    goal_relevance_score,
                    isbn,
                    url,
                    author,
                    total_pages,
                    estimated_hours,
                    cover_url,
                },
            )
            .await
    }

    /// Lists owned resources with search, filter, sort and cursor pagination.
    pub async fn list_items(
        &self,
        user_id: Uuid,
        command: ListItemsCommand,
    ) -> Result<ItemPage, KnowledgeError> {
        let q = match command.q {
            Some(raw) => {
                let trimmed = raw.trim();
                if trimmed.chars().count() > MAX_QUERY_CHARS {
                    return Err(KnowledgeError::Validation(format!(
                        "q must be at most {MAX_QUERY_CHARS} characters"
                    )));
                }
                if trimmed.is_empty() {
                    None
                } else {
                    Some(trimmed.to_owned())
                }
            }
            None => None,
        };
        let limit = command.limit.unwrap_or(DEFAULT_ITEM_PAGE_LIMIT);
        if limit == 0 || limit > MAX_ITEM_PAGE_LIMIT {
            return Err(KnowledgeError::Validation(format!(
                "limit must be between 1 and {MAX_ITEM_PAGE_LIMIT}"
            )));
        }
        let offset = match command.cursor {
            Some(raw) => decode_cursor(&raw)?,
            None => 0,
        };
        let fetch_limit = i64::from(limit) + 1;
        let mut items = self
            .ports
            .items
            .list_items(
                user_id,
                &ItemListFilter {
                    q,
                    item_type: command.item_type,
                    primary_category_id: command.primary_category_id,
                    sort: command.sort,
                    limit: fetch_limit,
                    offset: i64::from(offset),
                },
            )
            .await?;
        let has_more = usize::try_from(fetch_limit).is_ok_and(|expected| items.len() >= expected);
        if has_more {
            items.truncate(usize::try_from(limit).unwrap_or(usize::MAX));
        }
        let next_cursor = if has_more {
            offset.checked_add(limit).map(encode_cursor)
        } else {
            None
        };
        Ok(ItemPage { items, next_cursor })
    }

    /// Fetches one owned resource.
    pub async fn get_item(
        &self,
        user_id: Uuid,
        item_id: Uuid,
    ) -> Result<OwnedItem, KnowledgeError> {
        self.ports
            .items
            .get_item(user_id, item_id)
            .await?
            .ok_or(KnowledgeError::NotFound("knowledge item"))
    }

    /// Partially updates one owned resource, recomputing its relevance score.
    pub async fn update_item(
        &self,
        user_id: Uuid,
        item_id: Uuid,
        command: UpdateItemCommand,
    ) -> Result<OwnedItem, KnowledgeError> {
        let existing = self.get_item(user_id, item_id).await?;
        let title = match command.title {
            Some(raw) => Some(validate_title(&raw)?),
            None => None,
        };
        let topics = match command.topics {
            Some(raw) => Some(normalize_topics(&raw)?),
            None => None,
        };
        let progress_pct = match command.progress_pct {
            Some(raw) => Some(validate_progress(raw)?),
            None => None,
        };
        let goal_relevance_score = if title.is_some() || topics.is_some() {
            let season = self.ports.seasons.season_context(user_id).await?;
            Some(score(
                title.as_deref().unwrap_or(&existing.title),
                topics.as_deref().unwrap_or(&existing.topics),
                season.active_season.as_deref(),
                &season.boss_fights,
            ))
        } else {
            None
        };
        let isbn = merge_optional_text(command.isbn, "isbn", 32, validate_isbn_value)?;
        let url = merge_optional_text(command.url, "url", 2048, |value| {
            validate_url_named(value, "url")
        })?;
        let author =
            merge_optional_text(command.author, "author", 200, |value| Ok(value.to_owned()))?;
        let cover_url = merge_optional_text(command.cover_url, "cover_url", 2048, |value| {
            validate_url_named(value, "cover_url")
        })?;
        let current_chapter =
            merge_optional_text(command.current_chapter, "current_chapter", 200, |value| {
                Ok(value.to_owned())
            })?;
        let total_pages = merge_optional_value(command.total_pages, validate_total_pages_value)?;
        let estimated_hours =
            merge_optional_value(command.estimated_hours, validate_estimated_hours_value)?;
        self.ports
            .items
            .update_item(
                user_id,
                item_id,
                &UpdateOwnedItem {
                    title,
                    topics,
                    progress_pct,
                    primary_category_id: command.primary_category_id,
                    goal_relevance_score,
                    isbn,
                    url,
                    author,
                    total_pages,
                    estimated_hours,
                    cover_url,
                    current_chapter,
                },
            )
            .await?
            .ok_or(KnowledgeError::NotFound("knowledge item"))
    }

    /// Deletes one owned resource.
    pub async fn delete_item(&self, user_id: Uuid, item_id: Uuid) -> Result<bool, KnowledgeError> {
        let deleted = self.ports.items.delete_item(user_id, item_id).await?;
        if deleted {
            Ok(true)
        } else {
            Err(KnowledgeError::NotFound("knowledge item"))
        }
    }

    /// Appends one chunk of chapter/note content to an owned resource.
    pub async fn add_chunk(
        &self,
        user_id: Uuid,
        item_id: Uuid,
        content: &str,
    ) -> Result<KnowledgeChunk, KnowledgeError> {
        let trimmed = content.trim();
        if trimmed.is_empty() || trimmed.chars().count() > 50_000 {
            return Err(KnowledgeError::Validation(
                "chunk content needs 1–50000 characters".to_owned(),
            ));
        }
        self.ports
            .items
            .add_chunk(user_id, item_id, trimmed)
            .await?
            .ok_or(KnowledgeError::NotFound("knowledge item"))
    }

    /// Lists chunks (chapter notes/highlights) for one owned resource.
    pub async fn list_chunks(
        &self,
        user_id: Uuid,
        item_id: Uuid,
    ) -> Result<Vec<KnowledgeChunk>, KnowledgeError> {
        self.ports
            .items
            .list_chunks(user_id, item_id)
            .await?
            .ok_or(KnowledgeError::NotFound("knowledge item"))
    }

    /// Registers a subscription manually and enqueues catalog research.
    pub async fn register_subscription(
        &self,
        user_id: Uuid,
        command: RegisterSubscriptionCommand,
    ) -> Result<SubscriptionRecord, KnowledgeError> {
        let provider_name = validate_provider(&command.provider_name)?;
        let billing_cycle = BillingCycle::parse(&command.billing_cycle).ok_or_else(|| {
            KnowledgeError::Validation(
                "billing_cycle must be weekly, monthly, quarterly or yearly".to_owned(),
            )
        })?;
        if command.cost.is_sign_negative() {
            return Err(KnowledgeError::Validation(
                "cost must be non-negative".to_owned(),
            ));
        }
        let record = self
            .ports
            .subscriptions
            .create_subscription(
                user_id,
                &NewSubscription {
                    primary_category_id: None,
                    provider_url: default_provider_url(&provider_name),
                    provider_name,
                    cost: command.cost,
                    currency: command.currency,
                    billing_cycle,
                    next_renewal_date: command.next_renewal_date,
                },
            )
            .await?;
        self.enqueue_research(user_id, record.id).await;
        Ok(record)
    }

    /// Edits or cancels an existing subscription (PATCH semantics).
    pub async fn update_subscription(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
        command: UpdateSubscriptionCommand,
    ) -> Result<SubscriptionRecord, KnowledgeError> {
        let existing = self
            .ports
            .subscriptions
            .get_subscription(user_id, subscription_id)
            .await?
            .ok_or(KnowledgeError::NotFound("subscription"))?;
        let provider_name = match command.provider_name {
            Some(raw) => validate_provider(&raw)?,
            None => existing.provider_name.clone(),
        };
        let cost = match command.cost {
            Some(value) => {
                if value.is_sign_negative() {
                    return Err(KnowledgeError::Validation(
                        "cost must be non-negative".to_owned(),
                    ));
                }
                value
            }
            None => existing.cost,
        };
        let currency = command.currency.unwrap_or(existing.currency);
        let billing_cycle = match command.billing_cycle {
            Some(raw) => BillingCycle::parse(&raw).ok_or_else(|| {
                KnowledgeError::Validation(
                    "billing_cycle must be weekly, monthly, quarterly or yearly".to_owned(),
                )
            })?,
            None => existing.billing_cycle,
        };
        let next_renewal_date = match command.next_renewal_date {
            Some(value) => value,
            None => existing.next_renewal_date,
        };
        let active = command.active.unwrap_or(existing.active);
        let provider_url = if provider_name.eq_ignore_ascii_case(&existing.provider_name) {
            existing
                .provider_url
                .clone()
                .or_else(|| default_provider_url(&provider_name))
        } else {
            default_provider_url(&provider_name)
        };
        self.ports
            .subscriptions
            .update_subscription(
                user_id,
                subscription_id,
                &SubscriptionUpdate {
                    provider_name,
                    provider_url,
                    cost,
                    currency,
                    billing_cycle,
                    next_renewal_date,
                    active,
                },
            )
            .await?
            .ok_or(KnowledgeError::NotFound("subscription"))
    }

    /// Re-queues catalog research for one subscription (K12 retry).
    pub async fn retry_catalog_research(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
    ) -> Result<(), KnowledgeError> {
        self.ports
            .subscriptions
            .get_subscription(user_id, subscription_id)
            .await?
            .ok_or(KnowledgeError::NotFound("subscription"))?;
        self.ports
            .subscriptions
            .update_catalog_status(user_id, subscription_id, CatalogStatus::Pending, None)
            .await?;
        self.enqueue_research(user_id, subscription_id).await;
        Ok(())
    }

    /// Lists the user's subscriptions with their catalog counts.
    pub async fn list_subscriptions(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<SubscriptionSummary>, KnowledgeError> {
        let subscriptions = self.ports.subscriptions.list_subscriptions(user_id).await?;
        let counts: std::collections::HashMap<Uuid, i64> = self
            .ports
            .subscriptions
            .catalog_item_counts(user_id)
            .await?
            .into_iter()
            .collect();
        let summaries = subscriptions
            .into_iter()
            .map(|subscription| SubscriptionSummary {
                catalog_items: counts.get(&subscription.id).copied().unwrap_or(0),
                subscription,
            })
            .collect();
        Ok(summaries)
    }

    /// Lists indexed included courses for one subscription.
    pub async fn list_catalog_items(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
    ) -> Result<Vec<CatalogItem>, KnowledgeError> {
        self.ports
            .subscriptions
            .get_subscription(user_id, subscription_id)
            .await?
            .ok_or(KnowledgeError::NotFound("subscription"))?;
        self.ports
            .subscriptions
            .list_catalog_items(user_id, subscription_id)
            .await
    }

    /// Pull-syncs recurring learning/SaaS charges from the finance ledger
    /// using the domain's `is_subscription_merchant` rule (Doc 07 §4.1-21).
    pub async fn sync_subscriptions(&self, user_id: Uuid) -> Result<SyncSummary, KnowledgeError> {
        let today = Utc::now().date_naive();
        let since = today
            .checked_sub_days(Days::new(LEDGER_LOOKBACK_DAYS))
            .unwrap_or(today);
        let groups = self
            .ports
            .ledger
            .recurring_candidates(user_id, since)
            .await?;
        let mut detected = 0_usize;
        let mut created = 0_usize;
        for group in groups {
            if !(is_subscription_merchant(&group.merchant) || group.occurrences >= 2) {
                continue;
            }
            let Ok(provider_name) = validate_provider(&group.merchant) else {
                continue;
            };
            detected += 1;
            let new = NewSubscription {
                primary_category_id: None,
                provider_url: default_provider_url(&provider_name),
                provider_name,
                cost: group.amount,
                currency: group.currency,
                billing_cycle: BillingCycle::Monthly,
                next_renewal_date: None,
            };
            if let Some(record) = self
                .ports
                .subscriptions
                .upsert_detected(user_id, &new)
                .await?
            {
                created += 1;
                self.enqueue_research(user_id, record.id).await;
            }
        }
        Ok(SyncSummary { detected, created })
    }

    /// Runs the Subscription Catalog Research for one subscription: builds a
    /// PII-stripped query, searches through the provider and replaces the
    /// indexed catalog items (apalis retries stay idempotent).
    pub async fn research_subscription_catalog(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
    ) -> Result<usize, KnowledgeError> {
        let subscription = self
            .ports
            .subscriptions
            .get_subscription(user_id, subscription_id)
            .await?
            .ok_or(KnowledgeError::NotFound("subscription"))?;
        let query = sanitize_query(&format!("{} included courses", subscription.provider_name));
        if query.is_empty() {
            return Err(KnowledgeError::Validation(
                "subscription provider produced an empty search query".to_owned(),
            ));
        }
        let hits = match self.ports.search.search_with_status(&query).await {
            Ok(outcome) => {
                if outcome.degraded {
                    tracing::warn!(
                        subscription_id = %subscription_id,
                        "catalog research served by degraded search fallback"
                    );
                }
                outcome.hits
            }
            Err(error) => {
                if let Err(mark_error) = self
                    .ports
                    .subscriptions
                    .update_catalog_status(user_id, subscription_id, CatalogStatus::Failed, None)
                    .await
                {
                    tracing::warn!(%mark_error, subscription_id = %subscription_id, "failed to mark catalog indexing failed");
                }
                return Err(error);
            }
        };
        let season = self.ports.seasons.season_context(user_id).await?;
        let items: Vec<NewCatalogItem> = hits
            .into_iter()
            .filter(|hit| !hit.title.trim().is_empty() && !hit.url.trim().is_empty())
            .map(|hit| {
                let topics: Vec<String> = tokenize(&hit.title).into_iter().take(8).collect();
                let goal_relevance_score = score(
                    hit.title.trim(),
                    &topics,
                    season.active_season.as_deref(),
                    &season.boss_fights,
                );
                NewCatalogItem {
                    topics,
                    course_title: hit.title.trim().to_owned(),
                    url: Some(hit.url.trim().to_owned()),
                    goal_relevance_score: Some(goal_relevance_score),
                    duration_min: None,
                }
            })
            .collect();
        let indexed = self
            .ports
            .subscriptions
            .replace_catalog_items(user_id, subscription_id, &items)
            .await?;
        let status = if indexed > 0 {
            CatalogStatus::Indexed
        } else {
            CatalogStatus::Empty
        };
        self.ports
            .subscriptions
            .update_catalog_status(user_id, subscription_id, status, Some(Utc::now()))
            .await?;
        self.ports
            .events
            .publish(
                user_id,
                KnowledgeEvent::SubscriptionCatalogIndexed {
                    provider: subscription.provider_name,
                    indexed_items: indexed,
                },
            )
            .await;
        Ok(indexed)
    }

    async fn enqueue_research(&self, user_id: Uuid, subscription_id: Uuid) {
        if let Err(error) = self
            .ports
            .research_queue
            .enqueue(user_id, subscription_id)
            .await
        {
            tracing::warn!(
                %error,
                subscription_id = %subscription_id,
                "catalog research job could not be enqueued"
            );
        }
    }

    /// Runs the 4-tier value-first acquisition waterfall (Doc 03 §5.2-3).
    ///
    /// Tier 1 (owned RAG) and Tier 2 (active subscriptions, 0 EGP) are
    /// evaluated before any web search; a Tier 1/2 hit returns immediately,
    /// so no paid recommendation can ever accompany it (AC 1).
    pub async fn acquire_research(
        &self,
        user_id: Uuid,
        query_topic: &str,
    ) -> Result<AcquisitionOutcome, KnowledgeError> {
        let query = query_topic.trim().to_owned();
        if query.is_empty() {
            return Err(KnowledgeError::Validation(
                "query_topic must not be blank".to_owned(),
            ));
        }
        if query.chars().count() > MAX_QUERY_CHARS {
            return Err(KnowledgeError::Validation(format!(
                "query_topic must be at most {MAX_QUERY_CHARS} characters"
            )));
        }
        let tokens = tokenize(&query);
        if tokens.is_empty() {
            return Err(KnowledgeError::Validation(
                "query_topic needs at least one topical token".to_owned(),
            ));
        }
        let owned_hits = self
            .ports
            .items
            .search_owned(user_id, &tokens, WATERFALL_HIT_LIMIT)
            .await?;
        let subscription_hits = if owned_hits.is_empty() {
            self.ports
                .subscriptions
                .search_catalog(user_id, &tokens, WATERFALL_HIT_LIMIT)
                .await?
        } else {
            Vec::new()
        };
        if owned_hits.is_empty() && subscription_hits.is_empty() {
            return self.resolve_web_tiers(user_id, query).await;
        }
        let tier_resolved = resolve_tier(TierEvidence {
            owned_hits: owned_hits.len(),
            subscription_hits: subscription_hits.len(),
            ..TierEvidence::default()
        })
        .unwrap_or(Tier::Owned);
        let resolution_reason = match tier_resolved {
            Tier::Owned => "owned_match",
            _ => "active_subscription_match",
        };
        let record = self
            .persist_acquisition(user_id, &query, Some(tier_resolved), None, None, None)
            .await?;
        Ok(AcquisitionOutcome {
            recommendation_id: record.id,
            query_topic: query,
            status: AcquisitionStatus::Resolved,
            tier_resolved: Some(tier_resolved),
            resolution_reason: Some(resolution_reason.to_owned()),
            owned_hits,
            subscription_hits,
            free_option: None,
            paid_option: None,
            budget: None,
            budget_ok: None,
            search_degraded: false,
            skipped_tiers: skipped_tiers_for_resolution(tier_resolved),
            candidates: Vec::new(),
            created_at: record.created_at,
        })
    }

    async fn resolve_web_tiers(
        &self,
        user_id: Uuid,
        query: String,
    ) -> Result<AcquisitionOutcome, KnowledgeError> {
        let sanitized = sanitize_query(&query);
        let free_outcome = self
            .ports
            .search
            .search_with_status(&format!("free {sanitized}"))
            .await?;
        let search_degraded = free_outcome.degraded;
        let free_hits: Vec<SearchHit> = free_outcome
            .hits
            .into_iter()
            .filter(|hit| !hit.title.trim().is_empty() && !hit.url.trim().is_empty())
            .collect();
        if let Some(free) = free_hits.first().cloned() {
            let candidates = free_hits
                .iter()
                .take(WATERFALL_CANDIDATE_LIMIT)
                .map(|hit| AcquisitionCandidate {
                    kind: "free_alternative".to_owned(),
                    title: hit.title.clone(),
                    url: hit.url.clone(),
                    snippet: hit.snippet.clone(),
                    price: extract_price(&format!("{} {}", hit.title, hit.snippet))
                        .filter(|(_, currency)| {
                            *currency == Currency::Egp || *currency == Currency::Usd
                        })
                        .map(format_price),
                })
                .collect();
            let free_value = serde_json::to_value(&free).map_err(KnowledgeError::store)?;
            let record = self
                .persist_acquisition(
                    user_id,
                    &query,
                    Some(Tier::FreeAlternatives),
                    Some(free_value),
                    None,
                    None,
                )
                .await?;
            return Ok(AcquisitionOutcome {
                recommendation_id: record.id,
                query_topic: query,
                status: AcquisitionStatus::Resolved,
                tier_resolved: Some(Tier::FreeAlternatives),
                resolution_reason: Some("free_alternative_found".to_owned()),
                owned_hits: Vec::new(),
                subscription_hits: Vec::new(),
                free_option: Some(free),
                paid_option: None,
                budget: None,
                budget_ok: None,
                search_degraded,
                skipped_tiers: skipped_tiers_for_resolution(Tier::FreeAlternatives),
                candidates,
                created_at: record.created_at,
            });
        }
        self.resolve_paid_tier(user_id, query, &sanitized, search_degraded)
            .await
    }

    #[allow(clippy::too_many_lines)] // linear cheapest-paid fallback flow
    async fn resolve_paid_tier(
        &self,
        user_id: Uuid,
        query: String,
        sanitized: &str,
        mut search_degraded: bool,
    ) -> Result<AcquisitionOutcome, KnowledgeError> {
        let paid_outcome = self
            .ports
            .search
            .search_with_status(&format!("price {sanitized}"))
            .await?;
        search_degraded |= paid_outcome.degraded;
        let paid_hits = paid_outcome.hits;
        if paid_hits.is_empty() {
            let record = self
                .persist_acquisition(user_id, &query, None, None, None, None)
                .await?;
            return Ok(AcquisitionOutcome {
                recommendation_id: record.id,
                query_topic: query,
                status: AcquisitionStatus::NoResults,
                tier_resolved: None,
                resolution_reason: Some("no_results".to_owned()),
                owned_hits: Vec::new(),
                subscription_hits: Vec::new(),
                free_option: None,
                paid_option: None,
                budget: None,
                budget_ok: None,
                search_degraded,
                skipped_tiers: evaluated_empty_tiers(),
                candidates: Vec::new(),
                created_at: record.created_at,
            });
        }
        let tier_resolved = resolve_tier(TierEvidence {
            paid_hits: paid_hits.len(),
            ..TierEvidence::default()
        })
        .unwrap_or(Tier::CheapestPaid);
        let today = Utc::now().date_naive();
        let budget = self.ports.budgets.budget_snapshot(user_id, today).await?;
        let budget_ok = Some(
            budget
                .as_ref()
                .is_some_and(|snapshot| snapshot.remaining > Decimal::ZERO),
        );
        // Cheapest quality paid option first: whenever any hit names an exact
        // price, pick the lowest one; otherwise keep the best-ranked hit.
        let mut ranked: Vec<(Option<Decimal>, &SearchHit)> = paid_hits
            .iter()
            .map(|hit| {
                let price = extract_price(&format!("{} {}", hit.title, hit.snippet))
                    .filter(|(_, currency)| {
                        *currency == Currency::Egp || *currency == Currency::Usd
                    })
                    .map(|(amount, _)| amount);
                (price, hit)
            })
            .collect();
        ranked.sort_by(|left, right| match (left.0, right.0) {
            (Some(a), Some(b)) => a.cmp(&b),
            (Some(_), None) => std::cmp::Ordering::Less,
            (None, Some(_)) => std::cmp::Ordering::Greater,
            (None, None) => std::cmp::Ordering::Equal,
        });
        let paid_option = ranked.first().map(|(_, hit)| PaidOption {
            title: hit.title.clone(),
            url: hit.url.clone(),
            snippet: hit.snippet.clone(),
            price: extract_price(&format!("{} {}", hit.title, hit.snippet)).map(format_price),
        });
        let candidates = ranked
            .iter()
            .filter(|(_, hit)| !hit.title.trim().is_empty() && !hit.url.trim().is_empty())
            .take(WATERFALL_CANDIDATE_LIMIT)
            .map(|(_, hit)| AcquisitionCandidate {
                kind: "paid".to_owned(),
                title: hit.title.clone(),
                url: hit.url.clone(),
                snippet: hit.snippet.clone(),
                price: extract_price(&format!("{} {}", hit.title, hit.snippet)).map(format_price),
            })
            .collect();
        let paid_value = paid_option
            .as_ref()
            .map(serde_json::to_value)
            .transpose()
            .map_err(KnowledgeError::store)?;
        let record = self
            .persist_acquisition(
                user_id,
                &query,
                Some(tier_resolved),
                None,
                paid_value,
                budget_ok,
            )
            .await?;
        Ok(AcquisitionOutcome {
            recommendation_id: record.id,
            query_topic: query,
            status: AcquisitionStatus::Resolved,
            tier_resolved: Some(tier_resolved),
            resolution_reason: Some("cheapest_paid_option".to_owned()),
            owned_hits: Vec::new(),
            subscription_hits: Vec::new(),
            free_option: None,
            paid_option,
            budget,
            budget_ok,
            search_degraded,
            skipped_tiers: skipped_tiers_for_resolution(tier_resolved),
            candidates,
            created_at: record.created_at,
        })
    }

    async fn persist_acquisition(
        &self,
        user_id: Uuid,
        query_topic: &str,
        tier_resolved: Option<Tier>,
        free_option: Option<serde_json::Value>,
        paid_option: Option<serde_json::Value>,
        budget_ok: Option<bool>,
    ) -> Result<AcquisitionRecord, KnowledgeError> {
        self.ports
            .acquisitions
            .save(
                user_id,
                &NewAcquisition {
                    query_topic: query_topic.to_owned(),
                    tier_resolved,
                    free_option,
                    paid_option,
                    budget_ok,
                },
            )
            .await
    }

    /// Converts a finished chapter/course into a 7-day experiment, a Module 3
    /// micro-habit, or a private ClickUp task (Doc 03 §5.2-5).
    pub async fn convert_experiment(
        &self,
        user_id: Uuid,
        command: ConvertExperimentCommand,
    ) -> Result<ConvertExperimentOutcome, KnowledgeError> {
        let title = validate_title(&command.title)?;
        self.get_item(user_id, command.knowledge_item_id).await?;
        let today = Utc::now().date_naive();
        let (linked_entity_id, status) = match command.target {
            ExperimentTarget::SevenDayExperiment => (None, "active"),
            ExperimentTarget::MicroHabit => {
                let id = self
                    .ports
                    .habits
                    .create_micro_habit(user_id, title, today)
                    .await?;
                (Some(id), "linked")
            }
            ExperimentTarget::ClickUpTask => {
                let id = self
                    .ports
                    .tasks
                    .create_private_task(user_id, title, command.notes)
                    .await?;
                (Some(id), "linked")
            }
        };
        let experiment = self
            .ports
            .experiments
            .create_experiment(
                user_id,
                &NewExperiment {
                    knowledge_item_id: command.knowledge_item_id,
                    experiment_type: command.target,
                    linked_entity_id,
                    status: status.to_owned(),
                },
            )
            .await?;
        Ok(ConvertExperimentOutcome {
            experiment,
            linked_entity_id,
        })
    }

    /// Lists converted experiments newest first.
    pub async fn list_experiments(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<ExperimentRecord>, KnowledgeError> {
        self.ports.experiments.list_experiments(user_id).await
    }

    /// 5-day pre-renewal audit for one user: refreshes
    /// `subscriptions.last_30d_usage_min` from Module 2 telemetry and emits
    /// `subscription.unused_warning` with exact annual savings math (AC 2).
    pub async fn run_renewal_audit(
        &self,
        user_id: Uuid,
        today: NaiveDate,
    ) -> Result<RenewalAuditSummary, KnowledgeError> {
        let subscriptions = self.ports.subscriptions.list_subscriptions(user_id).await?;
        let since = today
            .checked_sub_days(Days::new(USAGE_WINDOW_DAYS))
            .unwrap_or(today);
        let mut checked = 0_usize;
        let mut warnings = Vec::new();
        for subscription in subscriptions.into_iter().filter(|row| row.active) {
            checked += 1;
            let usage = self
                .ports
                .telemetry
                .usage_minutes_last_30d(user_id, &subscription.provider_name, since)
                .await?;
            self.ports
                .subscriptions
                .update_usage(user_id, subscription.id, usage)
                .await?;
            if let Some(warning) = self
                .maybe_emit_warning(user_id, today, &subscription, usage)
                .await?
            {
                warnings.push(warning);
            }
        }
        Ok(RenewalAuditSummary {
            checked,
            warned: warnings.len(),
            warnings,
        })
    }

    async fn maybe_emit_warning(
        &self,
        user_id: Uuid,
        today: NaiveDate,
        subscription: &SubscriptionRecord,
        usage: Decimal,
    ) -> Result<Option<RenewalWarning>, KnowledgeError> {
        if !is_unused_warning_due(today, subscription.next_renewal_date, Some(usage)) {
            return Ok(None);
        }
        let Some(renewal_date) = subscription.next_renewal_date else {
            return Ok(None);
        };
        let warning_key = (user_id, subscription.id, renewal_date);
        let already_emitted = {
            let mut emitted = self
                .emitted_warnings
                .lock()
                .unwrap_or_else(std::sync::PoisonError::into_inner);
            emitted.retain(|(_, _, key_date)| *key_date >= today);
            !emitted.insert(warning_key)
        };
        if already_emitted {
            return Ok(None);
        }
        let annual_savings = annual_cost(subscription.cost, subscription.billing_cycle)?;
        self.ports
            .events
            .publish(
                user_id,
                KnowledgeEvent::SubscriptionUnusedWarning {
                    provider: subscription.provider_name.clone(),
                    renewal_date,
                    cost: subscription.cost,
                    currency: subscription.currency,
                    annual_savings,
                },
            )
            .await;
        Ok(Some(RenewalWarning {
            subscription_id: subscription.id,
            provider: subscription.provider_name.clone(),
            renewal_date,
            annual_savings,
            currency: subscription.currency,
        }))
    }

    /// Runs the renewal audit for every user with active subscriptions.
    pub async fn run_audit_tick(
        &self,
        today: NaiveDate,
    ) -> Result<AuditTickSummary, KnowledgeError> {
        let users = self
            .ports
            .subscriptions
            .list_active_subscription_users()
            .await?;
        let mut warned = 0_usize;
        for user_id in &users {
            match self.run_renewal_audit(*user_id, today).await {
                Ok(summary) => warned += summary.warned,
                Err(error) => {
                    tracing::warn!(%error, user_id = %user_id, "knowledge renewal audit failed");
                }
            }
        }
        Ok(AuditTickSummary {
            users: users.len(),
            warned,
        })
    }
}

fn validate_optional_text(
    raw: Option<String>,
    field: &str,
    max: usize,
) -> Result<Option<String>, KnowledgeError> {
    let Some(raw) = raw else {
        return Ok(None);
    };
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Ok(None);
    }
    if trimmed.chars().count() > max {
        return Err(KnowledgeError::Validation(format!(
            "{field} needs at most {max} characters"
        )));
    }
    Ok(Some(trimmed.to_owned()))
}

fn validate_isbn_value(raw: &str) -> Result<String, KnowledgeError> {
    let compact: Vec<char> = raw.chars().filter(|ch| *ch != '-' && *ch != ' ').collect();
    let isbn10 = compact.len() == 10;
    let isbn13 = compact.len() == 13;
    let digits_ok = compact.iter().enumerate().all(|(index, ch)| {
        ch.is_ascii_digit() || (isbn10 && index == 9 && (*ch == 'X' || *ch == 'x'))
    });
    if !(isbn10 || isbn13) || !digits_ok {
        return Err(KnowledgeError::Validation(
            "isbn must be 10 or 13 digits (hyphens allowed)".to_owned(),
        ));
    }
    Ok(raw.to_owned())
}

fn validate_isbn(raw: Option<String>) -> Result<Option<String>, KnowledgeError> {
    validate_optional_text(raw, "isbn", 32)?
        .map(|value| validate_isbn_value(&value))
        .transpose()
}

fn validate_url_named(raw: &str, field: &str) -> Result<String, KnowledgeError> {
    let lowered = raw.to_ascii_lowercase();
    let scheme_ok = lowered.starts_with("http://") || lowered.starts_with("https://");
    if !scheme_ok || raw.chars().any(char::is_whitespace) {
        return Err(KnowledgeError::Validation(format!(
            "{field} must be an http(s) URL"
        )));
    }
    Ok(raw.to_owned())
}

fn validate_url(raw: Option<String>, field: &str) -> Result<Option<String>, KnowledgeError> {
    validate_optional_text(raw, field, 2048)?
        .map(|value| validate_url_named(&value, field))
        .transpose()
}

fn validate_total_pages_value(value: i32) -> Result<i32, KnowledgeError> {
    if !(1..=100_000).contains(&value) {
        return Err(KnowledgeError::Validation(
            "total_pages must be between 1 and 100000".to_owned(),
        ));
    }
    Ok(value)
}

fn validate_estimated_hours_value(value: Decimal) -> Result<Decimal, KnowledgeError> {
    if value.is_sign_negative() || value > Decimal::from(100_000) {
        return Err(KnowledgeError::Validation(
            "estimated_hours must be between 0 and 100000".to_owned(),
        ));
    }
    Ok(value)
}

#[allow(clippy::option_option)] // PATCH tri-state: absent, clear, set
fn merge_optional_text<F>(
    update: Option<Option<String>>,
    field: &str,
    max: usize,
    validate: F,
) -> Result<Option<Option<String>>, KnowledgeError>
where
    F: Fn(&str) -> Result<String, KnowledgeError>,
{
    match update {
        None => Ok(None),
        Some(None) => Ok(Some(None)),
        Some(Some(raw)) => {
            let trimmed = raw.trim();
            if trimmed.is_empty() {
                return Ok(Some(None));
            }
            if trimmed.chars().count() > max {
                return Err(KnowledgeError::Validation(format!(
                    "{field} needs at most {max} characters"
                )));
            }
            Ok(Some(Some(validate(trimmed)?)))
        }
    }
}

#[allow(clippy::option_option)] // PATCH tri-state: absent, clear, set
fn merge_optional_value<T, F>(
    update: Option<Option<T>>,
    validate: F,
) -> Result<Option<Option<T>>, KnowledgeError>
where
    F: Fn(T) -> Result<T, KnowledgeError>,
{
    match update {
        None => Ok(None),
        Some(None) => Ok(Some(None)),
        Some(Some(value)) => Ok(Some(Some(validate(value)?))),
    }
}

fn encode_cursor(offset: u32) -> String {
    const DIGITS: &[u8; 16] = b"0123456789abcdef";
    let raw = format!("k1:{offset}");
    let mut encoded = String::with_capacity(raw.len() * 2);
    for byte in raw.as_bytes() {
        encoded.push(char::from(DIGITS[usize::from(byte >> 4)]));
        encoded.push(char::from(DIGITS[usize::from(byte & 0x0f)]));
    }
    encoded
}

fn decode_cursor(raw: &str) -> Result<u32, KnowledgeError> {
    let invalid = || KnowledgeError::Validation("cursor is not valid".to_owned());
    let trimmed = raw.trim();
    if trimmed.is_empty() || !trimmed.len().is_multiple_of(2) {
        return Err(invalid());
    }
    let bytes = trimmed.as_bytes();
    let mut decoded = Vec::with_capacity(bytes.len() / 2);
    for [high, low] in bytes.as_chunks::<2>().0 {
        let high = char::from(*high).to_digit(16).ok_or_else(invalid)?;
        let low = char::from(*low).to_digit(16).ok_or_else(invalid)?;
        let value = u8::try_from(high * 16 + low).map_err(|_| invalid())?;
        decoded.push(value);
    }
    let text = String::from_utf8(decoded).map_err(|_| invalid())?;
    let digits = text.strip_prefix("k1:").ok_or_else(invalid)?;
    digits.parse::<u32>().map_err(|_| invalid())
}

fn default_provider_url(provider: &str) -> Option<String> {
    let trimmed = provider.trim();
    let lowered = trimmed.to_ascii_lowercase();
    if lowered.starts_with("http://") || lowered.starts_with("https://") {
        return Some(trimmed.to_owned());
    }
    if trimmed.contains('.') && !trimmed.chars().any(char::is_whitespace) {
        return Some(format!("https://{trimmed}"));
    }
    None
}

fn skipped_lower_tiers(resolved: Tier) -> Vec<SkippedTier> {
    let reason = format!("{}_resolved", resolved.as_str());
    [
        Tier::ActiveSubscription,
        Tier::FreeAlternatives,
        Tier::CheapestPaid,
    ]
    .into_iter()
    .filter(|tier| tier.number() > resolved.number())
    .map(|tier| SkippedTier {
        tier: tier.as_str().to_owned(),
        reason: reason.clone(),
    })
    .collect()
}

fn skipped_tiers_for_resolution(resolved: Tier) -> Vec<SkippedTier> {
    let owned = SkippedTier {
        tier: Tier::Owned.as_str().to_owned(),
        reason: "no_owned_match".to_owned(),
    };
    let included = SkippedTier {
        tier: Tier::ActiveSubscription.as_str().to_owned(),
        reason: "no_included_course_match".to_owned(),
    };
    let free = SkippedTier {
        tier: Tier::FreeAlternatives.as_str().to_owned(),
        reason: "no_free_results".to_owned(),
    };
    match resolved {
        Tier::Owned => skipped_lower_tiers(Tier::Owned),
        Tier::ActiveSubscription => {
            let mut tiers = vec![owned];
            tiers.extend(skipped_lower_tiers(Tier::ActiveSubscription));
            tiers
        }
        Tier::FreeAlternatives => {
            let mut tiers = vec![owned, included];
            tiers.extend(skipped_lower_tiers(Tier::FreeAlternatives));
            tiers
        }
        Tier::CheapestPaid => vec![owned, included, free],
    }
}

fn evaluated_empty_tiers() -> Vec<SkippedTier> {
    vec![
        SkippedTier {
            tier: Tier::Owned.as_str().to_owned(),
            reason: "no_owned_match".to_owned(),
        },
        SkippedTier {
            tier: Tier::ActiveSubscription.as_str().to_owned(),
            reason: "no_included_course_match".to_owned(),
        },
        SkippedTier {
            tier: Tier::FreeAlternatives.as_str().to_owned(),
            reason: "no_free_results".to_owned(),
        },
        SkippedTier {
            tier: Tier::CheapestPaid.as_str().to_owned(),
            reason: "no_paid_results".to_owned(),
        },
    ]
}
