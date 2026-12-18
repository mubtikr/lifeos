//! Behavioural tests for the Module 5 knowledge use cases (TASK-402A) with
//! in-memory ports.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::collections::HashMap;
use std::str::FromStr;
use std::sync::{Arc, Mutex};

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::finance::money::Currency;
use lifeos_domain::knowledge::error::KnowledgeError;
use lifeos_domain::knowledge::experiment::ExperimentTarget;
use lifeos_domain::knowledge::item::ItemType;
use lifeos_domain::knowledge::subscription::BillingCycle;
use lifeos_domain::knowledge::waterfall::Tier;
use rust_decimal::Decimal;
use uuid::Uuid;

use super::events::KnowledgeEvent;
use super::ports::{
    AcquisitionRecord, AcquisitionRepository, BudgetReader, BudgetSnapshot, CatalogHit,
    CatalogItem, CatalogResearchQueue, CatalogStatus, ExperimentRecord, ExperimentRepository,
    FinanceLedgerReader, HabitCreator, ItemListFilter, ItemSort, KnowledgeChunk,
    KnowledgeEventPublisher, KnowledgeItemRepository, LedgerChargeGroup, NewAcquisition,
    NewCatalogItem, NewExperiment, NewOwnedItem, NewSubscription, OwnedItem, OwnedItemHit,
    PrivateTaskCreator, SearchHit, SearchProvider, SeasonContext, SeasonReader, SubscriptionRecord,
    SubscriptionRepository, SubscriptionUpdate, UpdateOwnedItem, UsageTelemetryReader,
};
use super::service::{
    ConvertExperimentCommand, CreateItemCommand, KnowledgePorts, KnowledgeService,
    RegisterSubscriptionCommand, UpdateItemCommand,
};

const USER: Uuid = Uuid::from_u128(0x402);
const OTHER: Uuid = Uuid::from_u128(0x403);

fn dec(raw: &str) -> Decimal {
    Decimal::from_str(raw).unwrap()
}

fn day(year: i32, month: u32, day_value: u32) -> NaiveDate {
    NaiveDate::from_ymd_opt(year, month, day_value).unwrap()
}

#[derive(Default)]
struct State {
    items: Vec<(Uuid, OwnedItem)>,
    chunks: Vec<(Uuid, KnowledgeChunk)>,
    subscriptions: Vec<(Uuid, SubscriptionRecord)>,
    catalog: Vec<(Uuid, CatalogItem)>,
    acquisitions: Vec<(Uuid, AcquisitionRecord)>,
    experiments: Vec<(Uuid, ExperimentRecord)>,
    warnings: Vec<(Uuid, KnowledgeEvent)>,
    catalog_events: Vec<(Uuid, KnowledgeEvent)>,
    enqueued: Vec<(Uuid, Uuid)>,
    search_queries: Vec<String>,
    seasons: HashMap<Uuid, SeasonContext>,
    ledger: HashMap<Uuid, Vec<LedgerChargeGroup>>,
    usage: HashMap<(Uuid, String), Decimal>,
    budgets: HashMap<Uuid, BudgetSnapshot>,
    habits: Vec<(Uuid, String)>,
    task_exports_enabled: bool,
}

#[derive(Default)]
struct FakeBackend {
    state: Mutex<State>,
    free_hits: Mutex<Vec<SearchHit>>,
    paid_hits: Mutex<Vec<SearchHit>>,
    research_hits: Mutex<Vec<SearchHit>>,
}

impl FakeBackend {
    fn lock(&self) -> std::sync::MutexGuard<'_, State> {
        self.state.lock().unwrap()
    }

    fn subscriptions_for(&self, user_id: Uuid, provider: &str) -> Option<Uuid> {
        self.lock()
            .subscriptions
            .iter()
            .find_map(|(owner, subscription)| {
                (*owner == user_id && subscription.provider_name.eq_ignore_ascii_case(provider))
                    .then_some(subscription.id)
            })
    }

    fn seed_item(&self, user_id: Uuid, title: &str, topics: &[&str]) -> Uuid {
        let id = Uuid::new_v4();
        let now = Utc::now();
        self.lock().items.push((
            user_id,
            OwnedItem {
                id,
                primary_category_id: None,
                category_name: None,
                item_type: ItemType::Book,
                title: title.to_owned(),
                topics: topics.iter().map(|topic| (*topic).to_owned()).collect(),
                progress_pct: Decimal::ZERO,
                goal_relevance_score: Some(dec("0.7000")),
                isbn: None,
                url: None,
                author: None,
                total_pages: None,
                estimated_hours: None,
                cover_url: None,
                current_chapter: None,
                chunks_count: 0,
                experiments_count: 0,
                created_at: now,
                updated_at: now,
            },
        ));
        id
    }

    fn seed_subscription(
        &self,
        user_id: Uuid,
        provider: &str,
        cost: &str,
        cycle: BillingCycle,
        renewal: Option<NaiveDate>,
    ) -> Uuid {
        let id = Uuid::new_v4();
        let now = Utc::now();
        self.lock().subscriptions.push((
            user_id,
            SubscriptionRecord {
                id,
                primary_category_id: None,
                provider_name: provider.to_owned(),
                provider_url: None,
                cost: dec(cost),
                currency: Currency::Egp,
                billing_cycle: cycle,
                next_renewal_date: renewal,
                last_30d_usage_min: None,
                usage_source: "estimated".to_owned(),
                active: true,
                last_synced_at: None,
                catalog_status: CatalogStatus::Pending,
                catalog_indexed_at: None,
                created_at: now,
                updated_at: now,
            },
        ));
        id
    }

    fn seed_catalog_item(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
        title: &str,
        topics: &[&str],
    ) {
        self.lock().catalog.push((
            user_id,
            CatalogItem {
                id: Uuid::new_v4(),
                subscription_id,
                course_title: title.to_owned(),
                url: Some("https://almentor.net/course/persuasion".to_owned()),
                topics: topics.iter().map(|topic| (*topic).to_owned()).collect(),
                goal_relevance_score: None,
                duration_min: None,
                indexed_at: Utc::now(),
                provider_url: None,
                created_at: Utc::now(),
            },
        ));
    }

    fn item_by_id(&self, user_id: Uuid, item_id: Uuid) -> Option<OwnedItem> {
        self.lock()
            .items
            .iter()
            .find(|(owner, item)| *owner == user_id && item.id == item_id)
            .map(|(_, item)| item.clone())
    }
}

fn matches(item_title: &str, item_topics: &[String], tokens: &[String]) -> bool {
    let haystack = format!("{item_title} {}", item_topics.join(" ")).to_lowercase();
    tokens.iter().any(|token| haystack.contains(token.as_str()))
}

#[async_trait]
impl KnowledgeItemRepository for FakeBackend {
    async fn create_item(
        &self,
        user_id: Uuid,
        new: &NewOwnedItem,
    ) -> Result<OwnedItem, KnowledgeError> {
        let now = Utc::now();
        let item = OwnedItem {
            id: Uuid::new_v4(),
            primary_category_id: new.primary_category_id,
            category_name: None,
            item_type: new.item_type,
            title: new.title.clone(),
            topics: new.topics.clone(),
            progress_pct: new.progress_pct,
            goal_relevance_score: Some(new.goal_relevance_score),
            isbn: new.isbn.clone(),
            url: new.url.clone(),
            author: new.author.clone(),
            total_pages: new.total_pages,
            estimated_hours: new.estimated_hours,
            cover_url: new.cover_url.clone(),
            current_chapter: None,
            chunks_count: 0,
            experiments_count: 0,
            created_at: now,
            updated_at: now,
        };
        self.lock().items.push((user_id, item.clone()));
        Ok(item)
    }

    async fn list_items(
        &self,
        user_id: Uuid,
        filter: &ItemListFilter,
    ) -> Result<Vec<OwnedItem>, KnowledgeError> {
        let needle = filter.q.as_ref().map(|q| q.to_lowercase());
        let mut items: Vec<OwnedItem> = self
            .lock()
            .items
            .iter()
            .filter(|(owner, item)| {
                *owner == user_id
                    && filter.item_type.is_none_or(|kind| item.item_type == kind)
                    && filter
                        .primary_category_id
                        .is_none_or(|id| item.primary_category_id == Some(id))
                    && needle.as_ref().is_none_or(|needle| {
                        item.title.to_lowercase().contains(needle)
                            || item
                                .topics
                                .iter()
                                .any(|topic| topic.to_lowercase().contains(needle))
                            || item
                                .author
                                .as_deref()
                                .is_some_and(|author| author.to_lowercase().contains(needle))
                            || item
                                .isbn
                                .as_deref()
                                .is_some_and(|isbn| isbn.to_lowercase().contains(needle))
                    })
            })
            .map(|(_, item)| item.clone())
            .collect();
        match filter.sort {
            ItemSort::Relevance => items.sort_by(|left, right| {
                right
                    .goal_relevance_score
                    .cmp(&left.goal_relevance_score)
                    .then_with(|| left.created_at.cmp(&right.created_at))
            }),
            ItemSort::Progress => {
                items.sort_by(|left, right| right.progress_pct.cmp(&left.progress_pct));
            }
            ItemSort::Updated => {
                items.sort_by(|left, right| right.updated_at.cmp(&left.updated_at));
            }
            ItemSort::Title => items
                .sort_by(|left, right| left.title.to_lowercase().cmp(&right.title.to_lowercase())),
        }
        let offset = usize::try_from(filter.offset).unwrap_or(0);
        let limit = usize::try_from(filter.limit).unwrap_or(usize::MAX);
        Ok(items.into_iter().skip(offset).take(limit).collect())
    }

    async fn get_item(
        &self,
        user_id: Uuid,
        item_id: Uuid,
    ) -> Result<Option<OwnedItem>, KnowledgeError> {
        Ok(self.item_by_id(user_id, item_id))
    }

    async fn update_item(
        &self,
        user_id: Uuid,
        item_id: Uuid,
        update: &UpdateOwnedItem,
    ) -> Result<Option<OwnedItem>, KnowledgeError> {
        let mut state = self.lock();
        let Some((_, item)) = state
            .items
            .iter_mut()
            .find(|(owner, item)| *owner == user_id && item.id == item_id)
        else {
            return Ok(None);
        };
        if let Some(title) = &update.title {
            item.title.clone_from(title);
        }
        if let Some(topics) = &update.topics {
            item.topics.clone_from(topics);
        }
        if let Some(progress) = update.progress_pct {
            item.progress_pct = progress;
        }
        if let Some(category) = update.primary_category_id {
            item.primary_category_id = category;
        }
        if let Some(score) = update.goal_relevance_score {
            item.goal_relevance_score = Some(score);
        }
        if let Some(isbn) = &update.isbn {
            item.isbn.clone_from(isbn);
        }
        if let Some(url) = &update.url {
            item.url.clone_from(url);
        }
        if let Some(author) = &update.author {
            item.author.clone_from(author);
        }
        if let Some(total_pages) = update.total_pages {
            item.total_pages = total_pages;
        }
        if let Some(estimated_hours) = update.estimated_hours {
            item.estimated_hours = estimated_hours;
        }
        if let Some(cover_url) = &update.cover_url {
            item.cover_url.clone_from(cover_url);
        }
        if let Some(current_chapter) = &update.current_chapter {
            item.current_chapter.clone_from(current_chapter);
        }
        item.updated_at = Utc::now();
        Ok(Some(item.clone()))
    }

    async fn delete_item(&self, user_id: Uuid, item_id: Uuid) -> Result<bool, KnowledgeError> {
        let mut state = self.lock();
        let before = state.items.len();
        state
            .items
            .retain(|(owner, item)| !(*owner == user_id && item.id == item_id));
        Ok(state.items.len() != before)
    }

    async fn add_chunk(
        &self,
        user_id: Uuid,
        item_id: Uuid,
        content: &str,
    ) -> Result<Option<KnowledgeChunk>, KnowledgeError> {
        if self.item_by_id(user_id, item_id).is_none() {
            return Ok(None);
        }
        let chunk = KnowledgeChunk {
            id: Uuid::new_v4(),
            knowledge_item_id: item_id,
            content: content.to_owned(),
            created_at: Utc::now(),
        };
        self.lock().chunks.push((user_id, chunk.clone()));
        Ok(Some(chunk))
    }

    async fn list_chunks(
        &self,
        user_id: Uuid,
        item_id: Uuid,
    ) -> Result<Option<Vec<KnowledgeChunk>>, KnowledgeError> {
        if self.item_by_id(user_id, item_id).is_none() {
            return Ok(None);
        }
        Ok(Some(
            self.lock()
                .chunks
                .iter()
                .filter(|(owner, chunk)| *owner == user_id && chunk.knowledge_item_id == item_id)
                .map(|(_, chunk)| chunk.clone())
                .collect(),
        ))
    }

    async fn search_owned(
        &self,
        user_id: Uuid,
        tokens: &[String],
        limit: i64,
    ) -> Result<Vec<OwnedItemHit>, KnowledgeError> {
        let state = self.lock();
        let mut hits: Vec<OwnedItemHit> = state
            .items
            .iter()
            .filter(|(owner, _)| *owner == user_id)
            .filter(|(_, item)| {
                matches(&item.title, &item.topics, tokens)
                    || state.chunks.iter().any(|(chunk_owner, chunk)| {
                        *chunk_owner == user_id
                            && chunk.knowledge_item_id == item.id
                            && matches(&chunk.content, &[], tokens)
                    })
            })
            .map(|(_, item)| {
                let snippet = state
                    .chunks
                    .iter()
                    .find(|(chunk_owner, chunk)| {
                        *chunk_owner == user_id && chunk.knowledge_item_id == item.id
                    })
                    .map(|(_, chunk)| chunk.content.clone());
                OwnedItemHit {
                    item: item.clone(),
                    snippet,
                    lex_rank: dec("0.500000"),
                }
            })
            .collect();
        hits.sort_by(|left, right| {
            right
                .item
                .goal_relevance_score
                .cmp(&left.item.goal_relevance_score)
        });
        hits.truncate(usize::try_from(limit).unwrap_or(usize::MAX));
        Ok(hits)
    }
}

#[async_trait]
impl ExperimentRepository for FakeBackend {
    async fn create_experiment(
        &self,
        user_id: Uuid,
        new: &NewExperiment,
    ) -> Result<ExperimentRecord, KnowledgeError> {
        let now = Utc::now();
        let record = ExperimentRecord {
            id: Uuid::new_v4(),
            knowledge_item_id: new.knowledge_item_id,
            experiment_type: new.experiment_type,
            linked_entity_id: new.linked_entity_id,
            status: new.status.clone(),
            created_at: now,
            updated_at: now,
        };
        self.lock().experiments.push((user_id, record.clone()));
        Ok(record)
    }

    async fn list_experiments(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<ExperimentRecord>, KnowledgeError> {
        Ok(self
            .lock()
            .experiments
            .iter()
            .filter(|(owner, _)| *owner == user_id)
            .map(|(_, record)| record.clone())
            .collect())
    }
}

#[async_trait]
impl SubscriptionRepository for FakeBackend {
    async fn create_subscription(
        &self,
        user_id: Uuid,
        new: &NewSubscription,
    ) -> Result<SubscriptionRecord, KnowledgeError> {
        let now: DateTime<Utc> = Utc::now();
        let record = SubscriptionRecord {
            id: Uuid::new_v4(),
            primary_category_id: new.primary_category_id,
            provider_name: new.provider_name.clone(),
            provider_url: new.provider_url.clone(),
            cost: new.cost,
            currency: new.currency,
            billing_cycle: new.billing_cycle,
            next_renewal_date: new.next_renewal_date,
            last_30d_usage_min: None,
            usage_source: "estimated".to_owned(),
            active: true,
            last_synced_at: None,
            catalog_status: CatalogStatus::Pending,
            catalog_indexed_at: None,
            created_at: now,
            updated_at: now,
        };
        self.lock().subscriptions.push((user_id, record.clone()));
        Ok(record)
    }

    async fn upsert_detected(
        &self,
        user_id: Uuid,
        new: &NewSubscription,
    ) -> Result<Option<SubscriptionRecord>, KnowledgeError> {
        if self
            .subscriptions_for(user_id, &new.provider_name)
            .is_some()
        {
            return Ok(None);
        }
        self.create_subscription(user_id, new).await.map(Some)
    }

    async fn list_subscriptions(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<SubscriptionRecord>, KnowledgeError> {
        Ok(self
            .lock()
            .subscriptions
            .iter()
            .filter(|(owner, _)| *owner == user_id)
            .map(|(_, record)| record.clone())
            .collect())
    }

    async fn get_subscription(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
    ) -> Result<Option<SubscriptionRecord>, KnowledgeError> {
        Ok(self
            .lock()
            .subscriptions
            .iter()
            .find(|(owner, record)| *owner == user_id && record.id == subscription_id)
            .map(|(_, record)| record.clone()))
    }

    async fn update_usage(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
        usage_min: Decimal,
    ) -> Result<(), KnowledgeError> {
        let mut state = self.lock();
        if let Some((_, record)) = state
            .subscriptions
            .iter_mut()
            .find(|(owner, record)| *owner == user_id && record.id == subscription_id)
        {
            record.last_30d_usage_min = Some(usage_min);
        }
        Ok(())
    }

    async fn update_subscription(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
        update: &SubscriptionUpdate,
    ) -> Result<Option<SubscriptionRecord>, KnowledgeError> {
        let mut state = self.lock();
        let Some((_, record)) = state
            .subscriptions
            .iter_mut()
            .find(|(owner, record)| *owner == user_id && record.id == subscription_id)
        else {
            return Ok(None);
        };
        record.provider_name.clone_from(&update.provider_name);
        record.provider_url.clone_from(&update.provider_url);
        record.cost = update.cost;
        record.currency = update.currency;
        record.billing_cycle = update.billing_cycle;
        record.next_renewal_date = update.next_renewal_date;
        record.active = update.active;
        record.updated_at = Utc::now();
        Ok(Some(record.clone()))
    }

    async fn update_catalog_status(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
        status: CatalogStatus,
        indexed_at: Option<DateTime<Utc>>,
    ) -> Result<(), KnowledgeError> {
        let mut state = self.lock();
        if let Some((_, record)) = state
            .subscriptions
            .iter_mut()
            .find(|(owner, record)| *owner == user_id && record.id == subscription_id)
        {
            record.catalog_status = status;
            if indexed_at.is_some() {
                record.catalog_indexed_at = indexed_at;
            }
        }
        Ok(())
    }

    async fn list_catalog_items(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
    ) -> Result<Vec<CatalogItem>, KnowledgeError> {
        Ok(self
            .lock()
            .catalog
            .iter()
            .filter(|(owner, item)| *owner == user_id && item.subscription_id == subscription_id)
            .map(|(_, item)| item.clone())
            .collect())
    }

    async fn replace_catalog_items(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
        items: &[NewCatalogItem],
    ) -> Result<usize, KnowledgeError> {
        let mut state = self.lock();
        state.catalog.retain(|(owner, item)| {
            !(*owner == user_id && item.subscription_id == subscription_id)
        });
        for new in items {
            state.catalog.push((
                user_id,
                CatalogItem {
                    id: Uuid::new_v4(),
                    subscription_id,
                    course_title: new.course_title.clone(),
                    url: new.url.clone(),
                    topics: new.topics.clone(),
                    goal_relevance_score: new.goal_relevance_score,
                    duration_min: new.duration_min,
                    indexed_at: Utc::now(),
                    provider_url: None,
                    created_at: Utc::now(),
                },
            ));
        }
        Ok(items.len())
    }

    async fn search_catalog(
        &self,
        user_id: Uuid,
        tokens: &[String],
        limit: i64,
    ) -> Result<Vec<CatalogHit>, KnowledgeError> {
        let state = self.lock();
        let mut hits: Vec<CatalogHit> = Vec::new();
        for (owner, item) in &state.catalog {
            if *owner != user_id || !matches(&item.course_title, &item.topics, tokens) {
                continue;
            }
            let Some((_, subscription)) =
                state
                    .subscriptions
                    .iter()
                    .find(|(sub_owner, subscription)| {
                        *sub_owner == user_id
                            && subscription.id == item.subscription_id
                            && subscription.active
                    })
            else {
                continue;
            };
            hits.push(CatalogHit {
                item: item.clone(),
                provider_name: subscription.provider_name.clone(),
                cost: subscription.cost,
                currency: subscription.currency,
            });
        }
        hits.sort_by_key(|hit| hit.cost);
        hits.truncate(usize::try_from(limit).unwrap_or(usize::MAX));
        Ok(hits)
    }

    async fn count_catalog_items(
        &self,
        user_id: Uuid,
        subscription_id: Uuid,
    ) -> Result<i64, KnowledgeError> {
        let count = self
            .lock()
            .catalog
            .iter()
            .filter(|(owner, item)| *owner == user_id && item.subscription_id == subscription_id)
            .count();
        Ok(i64::try_from(count).unwrap_or(i64::MAX))
    }

    async fn catalog_item_counts(&self, user_id: Uuid) -> Result<Vec<(Uuid, i64)>, KnowledgeError> {
        let mut counts: HashMap<Uuid, i64> = HashMap::new();
        for (owner, item) in &self.lock().catalog {
            if *owner == user_id {
                *counts.entry(item.subscription_id).or_insert(0) += 1;
            }
        }
        Ok(counts.into_iter().collect())
    }

    async fn list_active_subscription_users(&self) -> Result<Vec<Uuid>, KnowledgeError> {
        let mut users: Vec<Uuid> = self
            .lock()
            .subscriptions
            .iter()
            .filter(|(_, record)| record.active)
            .map(|(owner, _)| *owner)
            .collect();
        users.sort();
        users.dedup();
        Ok(users)
    }
}

#[async_trait]
impl AcquisitionRepository for FakeBackend {
    async fn save(
        &self,
        user_id: Uuid,
        new: &NewAcquisition,
    ) -> Result<AcquisitionRecord, KnowledgeError> {
        let record = AcquisitionRecord {
            id: Uuid::new_v4(),
            query_topic: new.query_topic.clone(),
            tier_resolved: new.tier_resolved,
            free_option: new.free_option.clone(),
            paid_option: new.paid_option.clone(),
            budget_ok: new.budget_ok,
            created_at: Utc::now(),
        };
        self.lock().acquisitions.push((user_id, record.clone()));
        Ok(record)
    }

    async fn list(&self, user_id: Uuid) -> Result<Vec<AcquisitionRecord>, KnowledgeError> {
        Ok(self
            .lock()
            .acquisitions
            .iter()
            .filter(|(owner, _)| *owner == user_id)
            .map(|(_, record)| record.clone())
            .collect())
    }
}

#[async_trait]
impl SeasonReader for FakeBackend {
    async fn season_context(&self, user_id: Uuid) -> Result<SeasonContext, KnowledgeError> {
        Ok(self
            .lock()
            .seasons
            .get(&user_id)
            .cloned()
            .unwrap_or_default())
    }
}

#[async_trait]
impl FinanceLedgerReader for FakeBackend {
    async fn recurring_candidates(
        &self,
        user_id: Uuid,
        _since: NaiveDate,
    ) -> Result<Vec<LedgerChargeGroup>, KnowledgeError> {
        Ok(self
            .lock()
            .ledger
            .get(&user_id)
            .cloned()
            .unwrap_or_default())
    }
}

#[async_trait]
impl UsageTelemetryReader for FakeBackend {
    async fn usage_minutes_last_30d(
        &self,
        user_id: Uuid,
        provider_key: &str,
        _since: NaiveDate,
    ) -> Result<Decimal, KnowledgeError> {
        Ok(self
            .lock()
            .usage
            .get(&(user_id, provider_key.to_lowercase()))
            .copied()
            .unwrap_or(Decimal::ZERO))
    }
}

#[async_trait]
impl BudgetReader for FakeBackend {
    async fn budget_snapshot(
        &self,
        user_id: Uuid,
        _today: NaiveDate,
    ) -> Result<Option<BudgetSnapshot>, KnowledgeError> {
        Ok(self.lock().budgets.get(&user_id).cloned())
    }
}

#[async_trait]
impl HabitCreator for FakeBackend {
    async fn create_micro_habit(
        &self,
        user_id: Uuid,
        title: String,
        _today: NaiveDate,
    ) -> Result<Uuid, KnowledgeError> {
        self.lock().habits.push((user_id, title));
        Ok(Uuid::new_v4())
    }
}

#[async_trait]
impl PrivateTaskCreator for FakeBackend {
    async fn create_private_task(
        &self,
        _user_id: Uuid,
        _title: String,
        _notes: String,
    ) -> Result<Uuid, KnowledgeError> {
        if self.lock().task_exports_enabled {
            Ok(Uuid::new_v4())
        } else {
            Err(KnowledgeError::ClickUpExportUnavailable)
        }
    }
}

#[async_trait]
impl SearchProvider for FakeBackend {
    async fn search(&self, query: &str) -> Result<Vec<SearchHit>, KnowledgeError> {
        self.lock().search_queries.push(query.to_owned());
        if query.starts_with("free ") {
            return Ok(self.free_hits.lock().unwrap().clone());
        }
        if query.starts_with("price ") {
            return Ok(self.paid_hits.lock().unwrap().clone());
        }
        Ok(self.research_hits.lock().unwrap().clone())
    }
}

#[async_trait]
impl KnowledgeEventPublisher for FakeBackend {
    async fn publish(&self, user_id: Uuid, event: KnowledgeEvent) {
        match event {
            KnowledgeEvent::SubscriptionUnusedWarning { .. } => {
                self.lock().warnings.push((user_id, event));
            }
            KnowledgeEvent::SubscriptionCatalogIndexed { .. } => {
                self.lock().catalog_events.push((user_id, event));
            }
        }
    }
}

#[async_trait]
impl CatalogResearchQueue for FakeBackend {
    async fn enqueue(&self, user_id: Uuid, subscription_id: Uuid) -> Result<(), KnowledgeError> {
        self.lock().enqueued.push((user_id, subscription_id));
        Ok(())
    }
}

fn service(backend: &Arc<FakeBackend>) -> KnowledgeService {
    KnowledgeService::new(KnowledgePorts {
        items: backend.clone(),
        experiments: backend.clone(),
        subscriptions: backend.clone(),
        acquisitions: backend.clone(),
        seasons: backend.clone(),
        ledger: backend.clone(),
        telemetry: backend.clone(),
        budgets: backend.clone(),
        habits: backend.clone(),
        tasks: backend.clone(),
        search: backend.clone(),
        events: backend.clone(),
        research_queue: backend.clone(),
    })
}

fn hit(title: &str, url: &str) -> SearchHit {
    SearchHit {
        title: title.to_owned(),
        url: url.to_owned(),
        snippet: format!("{title} snippet"),
    }
}

#[tokio::test]
async fn waterfall_resolves_tier1_before_tier2_and_never_recommends_a_paid_duplicate() {
    let backend = Arc::new(FakeBackend::default());
    let service = service(&backend);
    service
        .create_item(
            USER,
            CreateItemCommand {
                primary_category_id: None,
                item_type: ItemType::Book,
                title: "The Lean Startup".to_owned(),
                topics: vec!["pricing".to_owned(), "startup".to_owned()],
                progress_pct: dec("40"),
                isbn: None,
                url: None,
                author: None,
                total_pages: None,
                estimated_hours: None,
                cover_url: None,
            },
        )
        .await
        .unwrap();
    let subscription = backend.seed_subscription(
        USER,
        "almentor.net",
        "299.0000",
        BillingCycle::Monthly,
        Some(day(2026, 12, 21)),
    );
    backend.seed_catalog_item(
        USER,
        subscription,
        "Executive Presence & Persuasion",
        &["persuasion"],
    );
    *backend.paid_hits.lock().unwrap() = vec![hit(
        "Paid Persuasion Bootcamp",
        "https://paid.example/persuasion",
    )];

    let owned = service
        .acquire_research(USER, "learn pricing")
        .await
        .unwrap();
    assert_eq!(owned.tier_resolved, Some(Tier::Owned));
    assert_eq!(owned.owned_hits.len(), 1);
    assert_eq!(owned.subscription_hits.len(), 0);
    assert!(owned.paid_option.is_none());
    assert!(owned.budget_ok.is_none());

    let subscribed = service
        .acquire_research(USER, "learn persuasion")
        .await
        .unwrap();
    assert_eq!(subscribed.tier_resolved, Some(Tier::ActiveSubscription));
    assert_eq!(subscribed.subscription_hits.len(), 1);
    assert_eq!(
        subscribed.subscription_hits[0].provider_name,
        "almentor.net"
    );
    assert_eq!(subscribed.owned_hits.len(), 0);
    assert!(subscribed.paid_option.is_none());
    assert_eq!(
        backend.lock().search_queries.len(),
        0,
        "Tier 1/2 resolution must never call web search or recommend a paid course"
    );
}

#[tokio::test]
async fn waterfall_falls_through_to_free_search_then_paid_with_budget_flag() {
    let backend = Arc::new(FakeBackend::default());
    let service = service(&backend);
    backend.lock().budgets.insert(
        USER,
        BudgetSnapshot {
            remaining: dec("300.0000"),
            currency: Currency::Egp,
        },
    );
    *backend.free_hits.lock().unwrap() = vec![hit(
        "Free Pricing Course",
        "https://youtube.com/free-pricing",
    )];
    let free = service
        .acquire_research(USER, "learn pricing")
        .await
        .unwrap();
    assert_eq!(free.tier_resolved, Some(Tier::FreeAlternatives));
    assert_eq!(
        free.free_option.unwrap().url,
        "https://youtube.com/free-pricing"
    );
    assert!(free.paid_option.is_none());
    assert!(free.budget_ok.is_none());

    backend.free_hits.lock().unwrap().clear();
    *backend.paid_hits.lock().unwrap() = vec![
        hit(
            "Pricing Masterclass",
            "https://udemy.com/pricing-masterclass",
        ),
        {
            let base = hit("Budget Pricing Course", "https://regional.example/pricing");
            SearchHit {
                snippet: format!("{} — only $25 today", base.snippet),
                ..base
            }
        },
    ];
    let paid = service
        .acquire_research(USER, "learn pricing")
        .await
        .unwrap();
    assert_eq!(paid.tier_resolved, Some(Tier::CheapestPaid));
    let option = paid.paid_option.unwrap();
    assert_eq!(
        option.title, "Budget Pricing Course",
        "cheapest priced option wins"
    );
    assert_eq!(option.price.as_deref(), Some("25 USD"));
    assert_eq!(paid.budget_ok, Some(true));
    assert_eq!(paid.budget.unwrap().remaining, dec("300.0000"));
    assert_eq!(backend.lock().acquisitions.len(), 2);
}

#[tokio::test]
async fn sync_subscriptions_dedupes_recurring_merchants_and_is_idempotent() {
    let backend = Arc::new(FakeBackend::default());
    let service = service(&backend);
    backend.lock().ledger.insert(
        USER,
        vec![
            LedgerChargeGroup {
                merchant: "OPENCODE.AI".to_owned(),
                amount: dec("10.0000"),
                currency: Currency::Usd,
                occurrences: 1,
            },
            LedgerChargeGroup {
                merchant: "Cairo Gym".to_owned(),
                amount: dec("500.0000"),
                currency: Currency::Egp,
                occurrences: 2,
            },
            LedgerChargeGroup {
                merchant: "Corner Coffee".to_owned(),
                amount: dec("80.0000"),
                currency: Currency::Egp,
                occurrences: 1,
            },
        ],
    );
    let first = service.sync_subscriptions(USER).await.unwrap();
    assert_eq!(first.detected, 2);
    assert_eq!(first.created, 2);
    let second = service.sync_subscriptions(USER).await.unwrap();
    assert_eq!(second.detected, 2);
    assert_eq!(second.created, 0);
    assert_eq!(service.list_subscriptions(USER).await.unwrap().len(), 2);
    assert_eq!(backend.lock().enqueued.len(), 2);
    assert_eq!(
        service.list_subscriptions(OTHER).await.unwrap().len(),
        0,
        "tenancy: other user sees nothing"
    );
}

#[tokio::test]
async fn convert_experiment_creates_seven_day_row_and_micro_habit() {
    let backend = Arc::new(FakeBackend::default());
    let service = service(&backend);
    let item_id = backend.seed_item(USER, "The Lean Startup", &["pricing"]);
    let experiment = service
        .convert_experiment(
            USER,
            ConvertExperimentCommand {
                knowledge_item_id: item_id,
                target: ExperimentTarget::SevenDayExperiment,
                title: "Run 7-day pricing experiment".to_owned(),
                notes: String::new(),
            },
        )
        .await
        .unwrap();
    assert_eq!(experiment.linked_entity_id, None);
    assert_eq!(experiment.experiment.status, "active");

    let habit = service
        .convert_experiment(
            USER,
            ConvertExperimentCommand {
                knowledge_item_id: item_id,
                target: ExperimentTarget::MicroHabit,
                title: "Ask one customer a pricing question".to_owned(),
                notes: String::new(),
            },
        )
        .await
        .unwrap();
    assert!(habit.linked_entity_id.is_some());
    assert_eq!(habit.experiment.status, "linked");
    assert_eq!(backend.lock().habits.len(), 1);
    assert_eq!(service.list_experiments(USER).await.unwrap().len(), 2);
}

#[tokio::test]
async fn convert_experiment_without_clickup_creator_returns_typed_unavailable() {
    let backend = Arc::new(FakeBackend::default());
    let service = service(&backend);
    let item_id = backend.seed_item(USER, "The Lean Startup", &["pricing"]);
    let error = service
        .convert_experiment(
            USER,
            ConvertExperimentCommand {
                knowledge_item_id: item_id,
                target: ExperimentTarget::ClickUpTask,
                title: "Pricing task".to_owned(),
                notes: "from chapter 3".to_owned(),
            },
        )
        .await
        .unwrap_err();
    assert_eq!(error, KnowledgeError::ClickUpExportUnavailable);
    assert_eq!(service.list_experiments(USER).await.unwrap().len(), 0);
}

#[tokio::test]
async fn audit_emits_unused_warning_with_annual_savings() {
    let backend = Arc::new(FakeBackend::default());
    let service = service(&backend);
    let today = day(2026, 12, 16);
    let subscription = backend.seed_subscription(
        USER,
        "almentor.net",
        "299.0000",
        BillingCycle::Monthly,
        Some(day(2026, 12, 21)),
    );
    backend
        .lock()
        .usage
        .insert((USER, "almentor.net".to_owned()), Decimal::ZERO);
    let summary = service.run_renewal_audit(USER, today).await.unwrap();
    assert_eq!(summary.checked, 1);
    assert_eq!(summary.warned, 1);
    let warning = &summary.warnings[0];
    assert_eq!(warning.subscription_id, subscription);
    assert_eq!(warning.annual_savings, dec("3588.0000"));
    let warnings = backend.lock().warnings.clone();
    assert_eq!(warnings.len(), 1);
    match &warnings[0].1 {
        KnowledgeEvent::SubscriptionUnusedWarning {
            provider,
            renewal_date,
            annual_savings,
            ..
        } => {
            assert_eq!(provider, "almentor.net");
            assert_eq!(*renewal_date, day(2026, 12, 21));
            assert_eq!(*annual_savings, dec("3588.0000"));
        }
        KnowledgeEvent::SubscriptionCatalogIndexed { .. } => {
            panic!("unexpected catalog event");
        }
    }
    let stored = service.list_subscriptions(USER).await.unwrap();
    assert_eq!(
        stored[0].subscription.last_30d_usage_min,
        Some(Decimal::ZERO)
    );
}

#[tokio::test]
async fn audit_does_not_reemit_for_same_renewal_window() {
    let backend = Arc::new(FakeBackend::default());
    let service = service(&backend);
    let today = day(2026, 12, 16);
    backend.seed_subscription(
        USER,
        "Chess.com",
        "120.0000",
        BillingCycle::Yearly,
        Some(day(2026, 12, 20)),
    );
    let first = service.run_renewal_audit(USER, today).await.unwrap();
    let second = service.run_renewal_audit(USER, today).await.unwrap();
    assert_eq!(first.warned, 1);
    assert_eq!(second.warned, 0);
    assert_eq!(backend.lock().warnings.len(), 1);
    let tick = service.run_audit_tick(today).await.unwrap();
    assert_eq!(tick.users, 1);
    assert_eq!(tick.warned, 0);
}

#[tokio::test]
async fn search_queries_are_pii_sanitized_before_reaching_the_provider() {
    let backend = Arc::new(FakeBackend::default());
    let service = service(&backend);
    *backend.paid_hits.lock().unwrap() = vec![hit(
        "Pricing Masterclass",
        "https://udemy.com/pricing-masterclass",
    )];
    let outcome = service
        .acquire_research(USER, "learn persuasion ahmed@example.com +20 100 123 4567")
        .await
        .unwrap();
    assert_eq!(outcome.tier_resolved, Some(Tier::CheapestPaid));
    let queries = backend.lock().search_queries.clone();
    assert_eq!(queries.len(), 2, "free search then paid search");
    for query in &queries {
        assert!(!query.contains('@'), "email leaked: {query}");
        assert!(
            !query.chars().any(|character| character.is_ascii_digit()),
            "phone leaked: {query}"
        );
        assert!(query.contains("persuasion"), "topic kept: {query}");
    }
}

#[tokio::test]
async fn register_subscription_validates_and_enqueues_catalog_research() {
    let backend = Arc::new(FakeBackend::default());
    let service = service(&backend);
    let record = service
        .register_subscription(
            USER,
            RegisterSubscriptionCommand {
                provider_name: " Coursera ".to_owned(),
                cost: dec("39.0000"),
                currency: Currency::Usd,
                billing_cycle: "monthly".to_owned(),
                next_renewal_date: Some(day(2026, 12, 20)),
            },
        )
        .await
        .unwrap();
    assert_eq!(record.provider_name, "Coursera");
    assert_eq!(backend.lock().enqueued.len(), 1);
    let invalid = service
        .register_subscription(
            USER,
            RegisterSubscriptionCommand {
                provider_name: "Coursera".to_owned(),
                cost: dec("39.0000"),
                currency: Currency::Usd,
                billing_cycle: "decade".to_owned(),
                next_renewal_date: None,
            },
        )
        .await
        .unwrap_err();
    assert!(matches!(invalid, KnowledgeError::Validation(_)));
}

#[tokio::test]
async fn update_item_recomputes_relevance_and_crud_enforces_tenancy() {
    let backend = Arc::new(FakeBackend::default());
    let service = service(&backend);
    backend.lock().seasons.insert(
        USER,
        SeasonContext {
            active_season: Some("Build My Business".to_owned()),
            boss_fights: vec!["Launch B2B pricing".to_owned()],
        },
    );
    let item = service
        .create_item(
            USER,
            CreateItemCommand {
                primary_category_id: None,
                item_type: ItemType::Book,
                title: "General History".to_owned(),
                topics: vec!["history".to_owned()],
                progress_pct: Decimal::ZERO,
                isbn: None,
                url: None,
                author: None,
                total_pages: None,
                estimated_hours: None,
                cover_url: None,
            },
        )
        .await
        .unwrap();
    assert_eq!(item.goal_relevance_score, Some(dec("0.1")));
    let updated = service
        .update_item(
            USER,
            item.id,
            UpdateItemCommand {
                topics: Some(vec!["pricing".to_owned()]),
                progress_pct: Some(dec("25")),
                ..UpdateItemCommand::default()
            },
        )
        .await
        .unwrap();
    assert!(updated.goal_relevance_score.unwrap() >= dec("0.7"));
    assert_eq!(updated.progress_pct, dec("25"));
    let cross_user = service.get_item(OTHER, item.id).await.unwrap_err();
    assert_eq!(cross_user, KnowledgeError::NotFound("knowledge item"));
    assert!(service.delete_item(USER, item.id).await.unwrap());
    assert!(service.delete_item(USER, item.id).await.is_err());
}
