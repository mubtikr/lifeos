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
    CatalogItem, CatalogResearchQueue, ExperimentRecord, ExperimentRepository, FinanceLedgerReader,
    HabitCreator, KnowledgeChunk, KnowledgeEventPublisher, KnowledgeItemRepository, NewAcquisition,
    NewCatalogItem, NewExperiment, NewOwnedItem, NewSubscription, OwnedItem, OwnedItemHit,
    PrivateTaskCreator, SearchHit, SearchProvider, SeasonReader, SubscriptionRecord,
    SubscriptionRepository, UpdateOwnedItem, UsageTelemetryReader,
};

/// Tier-1/Tier-2 maximum hits returned by the waterfall.
const WATERFALL_HIT_LIMIT: i64 = 5;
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

/// Outcome of the 4-tier acquisition waterfall.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AcquisitionOutcome {
    /// Persisted `acquisition_recommendations.id`.
    pub recommendation_id: Uuid,
    /// Query topic as asked.
    pub query_topic: String,
    /// Tier where the waterfall resolved.
    pub tier_resolved: Tier,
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
                },
            )
            .await
    }

    /// Lists owned resources ordered by Goal Relevance Score desc.
    pub async fn list_items(
        &self,
        user_id: Uuid,
        item_type: Option<ItemType>,
    ) -> Result<Vec<OwnedItem>, KnowledgeError> {
        self.ports.items.list_items(user_id, item_type).await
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
        let hits = self.ports.search.search(&query).await?;
        let items: Vec<NewCatalogItem> = hits
            .into_iter()
            .filter(|hit| !hit.title.trim().is_empty() && !hit.url.trim().is_empty())
            .map(|hit| NewCatalogItem {
                topics: tokenize(&hit.title).into_iter().take(8).collect(),
                course_title: hit.title.trim().to_owned(),
                url: Some(hit.url.trim().to_owned()),
            })
            .collect();
        let indexed = self
            .ports
            .subscriptions
            .replace_catalog_items(user_id, subscription_id, &items)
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
        let recommendation_id = self
            .persist_acquisition(user_id, &query, tier_resolved, None, None, None)
            .await?;
        Ok(AcquisitionOutcome {
            recommendation_id,
            query_topic: query,
            tier_resolved,
            owned_hits,
            subscription_hits,
            free_option: None,
            paid_option: None,
            budget: None,
            budget_ok: None,
        })
    }

    async fn resolve_web_tiers(
        &self,
        user_id: Uuid,
        query: String,
    ) -> Result<AcquisitionOutcome, KnowledgeError> {
        let sanitized = sanitize_query(&query);
        let free_hits = self
            .ports
            .search
            .search(&format!("free {sanitized}"))
            .await?;
        if let Some(free) = free_hits.first().cloned() {
            let free_value = serde_json::to_value(&free).map_err(KnowledgeError::store)?;
            let recommendation_id = self
                .persist_acquisition(
                    user_id,
                    &query,
                    Tier::FreeAlternatives,
                    Some(free_value),
                    None,
                    None,
                )
                .await?;
            return Ok(AcquisitionOutcome {
                recommendation_id,
                query_topic: query,
                tier_resolved: Tier::FreeAlternatives,
                owned_hits: Vec::new(),
                subscription_hits: Vec::new(),
                free_option: Some(free),
                paid_option: None,
                budget: None,
                budget_ok: None,
            });
        }
        self.resolve_paid_tier(user_id, query, &sanitized).await
    }

    async fn resolve_paid_tier(
        &self,
        user_id: Uuid,
        query: String,
        sanitized: &str,
    ) -> Result<AcquisitionOutcome, KnowledgeError> {
        let paid_hits = self
            .ports
            .search
            .search(&format!("price {sanitized}"))
            .await?;
        let tier_resolved = resolve_tier(TierEvidence {
            paid_hits: paid_hits.len(),
            ..TierEvidence::default()
        })
        .ok_or(KnowledgeError::NotFound("acquisition option"))?;
        let today = Utc::now().date_naive();
        let budget = self.ports.budgets.budget_snapshot(user_id, today).await?;
        let budget_ok = Some(
            budget
                .as_ref()
                .is_some_and(|snapshot| snapshot.remaining > Decimal::ZERO),
        );
        // Cheapest quality paid option first: whenever any hit names an exact
        // price, pick the lowest one; otherwise keep the best-ranked hit.
        let mut ranked: Vec<(Option<Decimal>, &super::ports::SearchHit)> = paid_hits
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
        let paid_value = paid_option
            .as_ref()
            .map(serde_json::to_value)
            .transpose()
            .map_err(KnowledgeError::store)?;
        let recommendation_id = self
            .persist_acquisition(user_id, &query, tier_resolved, None, paid_value, budget_ok)
            .await?;
        Ok(AcquisitionOutcome {
            recommendation_id,
            query_topic: query,
            tier_resolved,
            owned_hits: Vec::new(),
            subscription_hits: Vec::new(),
            free_option: None,
            paid_option,
            budget,
            budget_ok,
        })
    }

    async fn persist_acquisition(
        &self,
        user_id: Uuid,
        query_topic: &str,
        tier_resolved: Tier,
        free_option: Option<serde_json::Value>,
        paid_option: Option<serde_json::Value>,
        budget_ok: Option<bool>,
    ) -> Result<Uuid, KnowledgeError> {
        let record: AcquisitionRecord = self
            .ports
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
            .await?;
        Ok(record.id)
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
