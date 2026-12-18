//! Testcontainers integration tests for the Module 5 knowledge adapters
//! (TASK-402A): repositories, telemetry/budget readers, the search chain and
//! the apalis catalog research worker.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::path::PathBuf;
use std::str::FromStr;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::Arc;
use std::time::Duration;

use crate::health_habits::{PgHabitLogRepository, PgHabitRepository, TracingHealthEventPublisher};
use async_trait::async_trait;
use chrono::{Duration as ChronoDuration, NaiveDate, Utc};
use lifeos_application::health_habits::HabitService;
use lifeos_application::knowledge::ports::{
    AcquisitionRepository, BudgetReader, CatalogResearchQueue, ExperimentRepository,
    FinanceLedgerReader, ItemListFilter, ItemSort, KnowledgeItemRepository, NewCatalogItem,
    NewExperiment, NewOwnedItem, NewSubscription, SearchHit, SearchProvider, SeasonReader,
    SubscriptionRepository, UsageTelemetryReader,
};
use lifeos_application::knowledge::{KnowledgePorts, KnowledgeService};
use lifeos_domain::finance::money::Currency;
use lifeos_domain::knowledge::experiment::ExperimentTarget;
use lifeos_domain::knowledge::item::ItemType;
use lifeos_domain::knowledge::subscription::BillingCycle;
use lifeos_domain::knowledge::waterfall::Tier;
use lifeos_domain::knowledge::KnowledgeError;
use rust_decimal::Decimal;
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use uuid::Uuid;

use super::{
    apalis_jobs::spawn_knowledge_catalog_runtime, budget_reader::PgBudgetReader,
    event_publisher::TracingKnowledgeEventPublisher, finance_ledger::PgFinanceLedgerReader,
    habit_creator::HabitServiceHabitCreator, identity_reader::PgSeasonReader,
    item_repo::PgKnowledgeItemRepository, recommendation_repo::PgAcquisitionRepository,
    subscription_repo::PgSubscriptionRepository, task_exporter::UnavailablePrivateTaskCreator,
    telemetry_reader::PgUsageTelemetryReader,
};

fn migrations_dir() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations")
}

async fn start_pg() -> (ContainerAsync<GenericImage>, PgPool) {
    let container = GenericImage::new("timescale/timescaledb-ha", "pg16")
        .with_exposed_port(5432_u16.tcp())
        .with_wait_for(WaitFor::seconds(8))
        .with_env_var("POSTGRES_USER", "lifeos")
        .with_env_var("POSTGRES_PASSWORD", "lifeos")
        .with_env_var("POSTGRES_DB", "lifeos")
        .with_cmd(vec![
            "postgres",
            "-c",
            "shared_preload_libraries=timescaledb,pg_stat_statements,vector",
        ])
        .start()
        .await
        .unwrap();
    let port = container.get_host_port_ipv4(5432).await.unwrap();
    let url = format!("postgres://lifeos:lifeos@127.0.0.1:{port}/lifeos");
    let pool = loop {
        match PgPoolOptions::new().max_connections(5).connect(&url).await {
            Ok(pool) => break pool,
            Err(_) => tokio::time::sleep(Duration::from_millis(300)).await,
        }
    };
    let mut files: Vec<PathBuf> = std::fs::read_dir(migrations_dir())
        .unwrap()
        .filter_map(|entry| entry.ok().map(|entry| entry.path()))
        .filter(|path| path.to_string_lossy().ends_with(".up.sql"))
        .collect();
    files.sort();
    for path in files {
        let sql = std::fs::read_to_string(&path).unwrap();
        sqlx::raw_sql(sqlx::AssertSqlSafe(sql))
            .execute(&pool)
            .await
            .unwrap();
    }
    (container, pool)
}

async fn start_valkey() -> (ContainerAsync<GenericImage>, String) {
    let container = GenericImage::new("valkey/valkey", "8-alpine")
        .with_exposed_port(6379_u16.tcp())
        .with_wait_for(WaitFor::seconds(2))
        .start()
        .await
        .unwrap();
    let port = container.get_host_port_ipv4(6379).await.unwrap();
    (container, format!("redis://127.0.0.1:{port}"))
}

async fn insert_user(pool: &PgPool, email: &str) -> Uuid {
    sqlx::query_scalar::<_, Uuid>(
        "INSERT INTO users (email, password_hash_argon2id, timezone) \
         VALUES ($1, 'hash', 'Africa/Cairo') RETURNING id",
    )
    .bind(email)
    .fetch_one(pool)
    .await
    .unwrap()
}

fn day(year: i32, month: u32, day_value: u32) -> NaiveDate {
    NaiveDate::from_ymd_opt(year, month, day_value).unwrap()
}

fn dec(raw: &str) -> Decimal {
    Decimal::from_str(raw).unwrap()
}

fn item(title: &str, topics: &[&str], score: &str) -> NewOwnedItem {
    NewOwnedItem {
        primary_category_id: None,
        item_type: ItemType::Book,
        title: title.to_owned(),
        topics: topics.iter().map(|topic| (*topic).to_owned()).collect(),
        progress_pct: dec("10"),
        goal_relevance_score: dec(score),
        isbn: None,
        url: None,
        author: None,
        total_pages: None,
        estimated_hours: None,
        cover_url: None,
    }
}

fn list_filter(item_type: Option<ItemType>) -> ItemListFilter {
    ItemListFilter {
        q: None,
        item_type,
        primary_category_id: None,
        sort: ItemSort::Relevance,
        limit: 100,
        offset: 0,
    }
}

#[tokio::test]
async fn knowledge_item_repo_crud_ranks_by_goal_relevance_and_respects_tenancy() {
    let (_pg, pool) = start_pg().await;
    let repo = PgKnowledgeItemRepository::new(pool.clone());
    let user = insert_user(&pool, "knowledge-items@example.com").await;
    let other = insert_user(&pool, "knowledge-other@example.com").await;

    let low = repo
        .create_item(user, &item("General History", &["history"], "0.1000"))
        .await
        .unwrap();
    let high = repo
        .create_item(
            user,
            &item("The Lean Startup", &["pricing", "startup"], "0.9000"),
        )
        .await
        .unwrap();
    let ranked = repo.list_items(user, &list_filter(None)).await.unwrap();
    assert_eq!(
        ranked[0].id, high.id,
        "Goal Relevance Score orders the queue"
    );
    assert_eq!(ranked[1].id, low.id);
    assert_eq!(
        repo.list_items(user, &list_filter(Some(ItemType::Course)))
            .await
            .unwrap()
            .len(),
        0
    );
    assert_eq!(repo.get_item(other, high.id).await.unwrap(), None);
    assert_eq!(
        repo.list_items(other, &list_filter(None))
            .await
            .unwrap()
            .len(),
        0
    );

    let chunk = repo
        .add_chunk(
            user,
            high.id,
            "Pricing experiments validate willingness to pay",
        )
        .await
        .unwrap()
        .unwrap();
    assert_eq!(chunk.knowledge_item_id, high.id);
    assert!(repo
        .add_chunk(other, high.id, "intruder note")
        .await
        .unwrap()
        .is_none());
    let hits = repo
        .search_owned(user, &["pricing".to_owned()], 5)
        .await
        .unwrap();
    assert_eq!(hits.len(), 1);
    assert_eq!(hits[0].item.id, high.id);
    assert!(hits[0].snippet.is_some());
    assert_eq!(
        repo.search_owned(other, &["pricing".to_owned()], 5)
            .await
            .unwrap()
            .len(),
        0
    );

    let experiment = repo
        .create_experiment(
            user,
            &NewExperiment {
                knowledge_item_id: high.id,
                experiment_type: ExperimentTarget::SevenDayExperiment,
                linked_entity_id: None,
                status: "active".to_owned(),
            },
        )
        .await
        .unwrap();
    assert_eq!(
        experiment.experiment_type,
        ExperimentTarget::SevenDayExperiment
    );
    assert_eq!(repo.list_experiments(user).await.unwrap().len(), 1);
    assert_eq!(repo.list_experiments(other).await.unwrap().len(), 0);

    let updated = repo
        .update_item(
            user,
            high.id,
            &lifeos_application::knowledge::ports::UpdateOwnedItem {
                progress_pct: Some(dec("75")),
                ..lifeos_application::knowledge::ports::UpdateOwnedItem::default()
            },
        )
        .await
        .unwrap()
        .unwrap();
    assert_eq!(updated.progress_pct, dec("75"));
    assert!(repo
        .update_item(
            other,
            high.id,
            &lifeos_application::knowledge::ports::UpdateOwnedItem::default()
        )
        .await
        .unwrap()
        .is_none());
    assert!(!repo.delete_item(other, high.id).await.unwrap());
    assert!(repo.delete_item(user, high.id).await.unwrap());
}

#[tokio::test]
async fn item_category_must_belong_to_the_same_user() {
    let (_pg, pool) = start_pg().await;
    let repo = PgKnowledgeItemRepository::new(pool.clone());
    let owner = insert_user(&pool, "knowledge-cat-owner@example.com").await;
    let intruder = insert_user(&pool, "knowledge-cat-intruder@example.com").await;
    let pillar: Uuid = sqlx::query_scalar(
        "INSERT INTO life_pillars (user_id, pillar_key) VALUES ($1::uuid, 'growth') RETURNING id",
    )
    .bind(owner)
    .fetch_one(&pool)
    .await
    .unwrap();
    let category: Uuid = sqlx::query_scalar(
        "INSERT INTO life_categories (user_id, pillar_id, name, slug) \
         VALUES ($1::uuid, $2, 'Chess Mastery', 'chess-mastery') RETURNING id",
    )
    .bind(owner)
    .bind(pillar)
    .fetch_one(&pool)
    .await
    .unwrap();
    let mut cross_tenant = item("Owned Book", &["chess"], "0.2000");
    cross_tenant.primary_category_id = Some(category);
    let error = repo.create_item(intruder, &cross_tenant).await.unwrap_err();
    assert!(matches!(error, KnowledgeError::Validation(_)));

    let own = repo.create_item(owner, &cross_tenant).await.unwrap();
    assert_eq!(own.primary_category_id, Some(category));
}

#[tokio::test]
async fn subscription_repo_upsert_catalog_indexing_and_included_search() {
    let (_pg, pool) = start_pg().await;
    let repo = PgSubscriptionRepository::new(pool.clone());
    let user = insert_user(&pool, "knowledge-subs@example.com").await;
    let other = insert_user(&pool, "knowledge-subs-other@example.com").await;
    let new = NewSubscription {
        primary_category_id: None,
        provider_url: None,
        provider_name: "almentor.net".to_owned(),
        cost: dec("299.0000"),
        currency: Currency::Egp,
        billing_cycle: BillingCycle::Monthly,
        next_renewal_date: Some(day(2026, 12, 21)),
    };
    let first = repo.upsert_detected(user, &new).await.unwrap().unwrap();
    assert!(repo.upsert_detected(user, &new).await.unwrap().is_none());
    assert_eq!(repo.list_subscriptions(user).await.unwrap().len(), 1);
    assert_eq!(
        repo.list_active_subscription_users().await.unwrap(),
        vec![user]
    );

    repo.update_usage(user, first.id, dec("0")).await.unwrap();
    let fetched = repo
        .get_subscription(user, first.id)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(fetched.last_30d_usage_min, Some(Decimal::ZERO));
    assert_eq!(repo.get_subscription(other, first.id).await.unwrap(), None);

    let indexed = repo
        .replace_catalog_items(
            user,
            first.id,
            &[NewCatalogItem {
                course_title: "Executive Presence & Persuasion".to_owned(),
                url: Some("https://almentor.net/course/persuasion".to_owned()),
                topics: vec!["persuasion".to_owned(), "presence".to_owned()],
                goal_relevance_score: None,
                duration_min: None,
            }],
        )
        .await
        .unwrap();
    assert_eq!(indexed, 1);
    assert_eq!(repo.count_catalog_items(user, first.id).await.unwrap(), 1);
    assert_eq!(repo.count_catalog_items(other, first.id).await.unwrap(), 0);

    let hits = repo
        .search_catalog(user, &["persuasion".to_owned()], 5)
        .await
        .unwrap();
    assert_eq!(hits.len(), 1);
    assert_eq!(hits[0].provider_name, "almentor.net");
    assert_eq!(hits[0].cost, dec("299.0000"));
    assert_eq!(
        repo.search_catalog(other, &["persuasion".to_owned()], 5)
            .await
            .unwrap()
            .len(),
        0
    );

    let replaced = repo
        .replace_catalog_items(
            user,
            first.id,
            &[NewCatalogItem {
                course_title: "Executive Presence & Persuasion".to_owned(),
                url: None,
                topics: vec!["persuasion".to_owned()],
                goal_relevance_score: None,
                duration_min: None,
            }],
        )
        .await
        .unwrap();
    assert_eq!(replaced, 1, "replace keeps a single indexed copy");
    assert_eq!(repo.count_catalog_items(user, first.id).await.unwrap(), 1);
}

#[tokio::test]
async fn telemetry_reader_aggregates_30_day_minutes_per_provider() {
    let (_pg, pool) = start_pg().await;
    let reader = PgUsageTelemetryReader::new(pool.clone());
    let user = insert_user(&pool, "knowledge-telemetry@example.com").await;
    let other = insert_user(&pool, "knowledge-telemetry-other@example.com").await;
    let now = Utc::now();
    for (bundle, domain, seconds, offset_hours, owner) in [
        (Some("com.chess.app"), Some("chess.com"), 1800, 2, user),
        (Some("com.chess.app"), Some("chess.com"), 900, 6, user),
        (None, Some("almentor.net"), 600, 3, user),
        (Some("com.chess.app"), Some("chess.com"), 3600, 2, other),
        (
            Some("com.chess.app"),
            Some("chess.com"),
            3600,
            24 * 40,
            user,
        ),
    ] {
        sqlx::query(
            "INSERT INTO activity_sessions \
             (user_id, started_at, duration_sec, app_bundle_id, sanitized_domain, focus_class, client_event_id) \
             VALUES ($1::uuid, $2, $3, $4, $5, 'other', $6)",
        )
        .bind(owner)
        .bind(now - ChronoDuration::hours(offset_hours))
        .bind(seconds)
        .bind(bundle)
        .bind(domain)
        .bind(Uuid::new_v4().to_string())
        .execute(&pool)
        .await
        .unwrap();
    }
    let since = (now - ChronoDuration::days(30)).date_naive();
    let minutes = reader
        .usage_minutes_last_30d(user, "Chess.com", since)
        .await
        .unwrap();
    assert_eq!(minutes, dec("45"), "30 min data + 15 min data in window");
    assert_eq!(
        reader
            .usage_minutes_last_30d(user, "unknown.app", since)
            .await
            .unwrap(),
        Decimal::ZERO
    );
}

#[tokio::test]
async fn budget_reader_subtracts_month_to_date_bucket_spend() {
    let (_pg, pool) = start_pg().await;
    let reader = PgBudgetReader::new(pool.clone());
    let user = insert_user(&pool, "knowledge-budget@example.com").await;
    let today = Utc::now().date_naive();
    assert_eq!(reader.budget_snapshot(user, today).await.unwrap(), None);
    sqlx::query(
        "INSERT INTO budgets (user_id, intent_bucket, monthly_limit, currency) \
         VALUES ($1::uuid, 'self_growth', 500.0000, 'EGP')",
    )
    .bind(user)
    .execute(&pool)
    .await
    .unwrap();
    let account: Uuid = sqlx::query_scalar(
        "INSERT INTO accounts (user_id, name, account_type, currency, balance) \
         VALUES ($1::uuid, 'Wallet', 'cash', 'EGP', 1000.0000) RETURNING id",
    )
    .bind(user)
    .fetch_one(&pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO transactions \
         (user_id, account_id, direction, amount, balance_amount, currency, intent_bucket, idempotency_key) \
         VALUES ($1::uuid, $2, 'debit', 200.0000, 200.0000, 'EGP', 'self_growth', 'k1'), \
                ($1::uuid, $2, 'debit', 50.0000, 50.0000, 'EGP', 'lifestyle_want', 'k2')",
    )
    .bind(user)
    .bind(account)
    .execute(&pool)
    .await
    .unwrap();
    let snapshot = reader.budget_snapshot(user, today).await.unwrap().unwrap();
    assert_eq!(snapshot.remaining, dec("300.0000"));
    assert_eq!(snapshot.currency, Currency::Egp);
}

#[tokio::test]
async fn finance_ledger_and_season_readers_feed_the_service() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "knowledge-ledger@example.com").await;
    let account: Uuid = sqlx::query_scalar(
        "INSERT INTO accounts (user_id, name, account_type, currency, balance) \
         VALUES ($1::uuid, 'Card', 'bank', 'EGP', 1000.0000) RETURNING id",
    )
    .bind(user)
    .fetch_one(&pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO transactions \
         (user_id, account_id, direction, amount, balance_amount, currency, merchant, idempotency_key) \
         VALUES ($1::uuid, $2, 'debit', 10.0000, 10.0000, 'USD', 'OPENCODE.AI', 's1'), \
                ($1::uuid, $2, 'debit', 10.0000, 10.0000, 'USD', 'OPENCODE.AI', 's2')",
    )
    .bind(user)
    .bind(account)
    .execute(&pool)
    .await
    .unwrap();
    let today = Utc::now().date_naive();
    let groups = PgFinanceLedgerReader::new(pool.clone())
        .recurring_candidates(user, today - ChronoDuration::days(31))
        .await
        .unwrap();
    assert_eq!(groups.len(), 1);
    assert_eq!(groups[0].merchant, "OPENCODE.AI");
    assert_eq!(groups[0].occurrences, 2);

    let profile_columns: Option<(Uuid,)> =
        sqlx::query_as("SELECT id FROM identity_profiles WHERE user_id = $1::uuid LIMIT 1")
            .bind(user)
            .fetch_optional(&pool)
            .await
            .unwrap();
    assert_eq!(profile_columns, None);
    let season = PgSeasonReader::new(pool.clone())
        .season_context(user)
        .await
        .unwrap();
    assert_eq!(season.active_season, None);
    assert_eq!(season.boss_fights.len(), 0);
}

struct StubSearch {
    calls: AtomicUsize,
}

#[async_trait]
impl SearchProvider for StubSearch {
    async fn search(&self, _query: &str) -> Result<Vec<SearchHit>, KnowledgeError> {
        self.calls.fetch_add(1, Ordering::SeqCst);
        Ok(vec![
            SearchHit {
                title: "Persuasion Fundamentals".to_owned(),
                url: "https://almentor.net/course/persuasion".to_owned(),
                snippet: "Included in almentor.net".to_owned(),
            },
            SearchHit {
                title: "Executive Presence".to_owned(),
                url: "https://almentor.net/course/presence".to_owned(),
                snippet: "Included in almentor.net".to_owned(),
            },
        ])
    }
}

fn build_service(
    pool: &PgPool,
    search: Arc<dyn SearchProvider>,
    queue: Arc<dyn CatalogResearchQueue>,
) -> Arc<KnowledgeService> {
    let items = Arc::new(PgKnowledgeItemRepository::new(pool.clone()));
    let habits = Arc::new(HabitService::new(
        Arc::new(PgHabitRepository::new(pool.clone())),
        Arc::new(PgHabitLogRepository::new(pool.clone())),
        Arc::new(TracingHealthEventPublisher),
    ));
    Arc::new(KnowledgeService::new(KnowledgePorts {
        items: items.clone(),
        experiments: items,
        subscriptions: Arc::new(PgSubscriptionRepository::new(pool.clone())),
        acquisitions: Arc::new(PgAcquisitionRepository::new(pool.clone())),
        seasons: Arc::new(PgSeasonReader::new(pool.clone())),
        ledger: Arc::new(PgFinanceLedgerReader::new(pool.clone())),
        telemetry: Arc::new(PgUsageTelemetryReader::new(pool.clone())),
        budgets: Arc::new(PgBudgetReader::new(pool.clone())),
        habits: Arc::new(HabitServiceHabitCreator::new(habits, pool.clone())),
        tasks: Arc::new(UnavailablePrivateTaskCreator),
        search,
        events: Arc::new(TracingKnowledgeEventPublisher),
        research_queue: queue,
    }))
}

#[tokio::test]
async fn catalog_research_job_runs_through_apalis_and_indexes_once() {
    let (_pg, pool) = start_pg().await;
    let (_vk, valkey_url) = start_valkey().await;
    let user = insert_user(&pool, "knowledge-apalis@example.com").await;
    let repo = PgSubscriptionRepository::new(pool.clone());
    let subscription = repo
        .create_subscription(
            user,
            &NewSubscription {
                primary_category_id: None,
                provider_url: None,
                provider_name: "almentor.net".to_owned(),
                cost: dec("299.0000"),
                currency: Currency::Egp,
                billing_cycle: BillingCycle::Monthly,
                next_renewal_date: None,
            },
        )
        .await
        .unwrap();
    let stub = Arc::new(StubSearch {
        calls: AtomicUsize::new(0),
    });
    let placeholder: Arc<dyn CatalogResearchQueue> =
        Arc::new(super::apalis_jobs::UnavailableCatalogResearchQueue);
    let service = build_service(&pool, stub.clone(), placeholder);
    let (queue, handles) = spawn_knowledge_catalog_runtime(&valkey_url, Arc::clone(&service), 3)
        .await
        .unwrap();
    queue.enqueue(user, subscription.id).await.unwrap();
    let mut indexed = 0_i64;
    for _ in 0..60 {
        indexed = repo
            .count_catalog_items(user, subscription.id)
            .await
            .unwrap();
        if indexed > 0 {
            break;
        }
        tokio::time::sleep(Duration::from_millis(250)).await;
    }
    handles.abort();
    assert_eq!(indexed, 2, "apalis worker indexed both stub courses");
    assert_eq!(stub.calls.load(Ordering::SeqCst), 1);
    let items = repo
        .list_catalog_items(user, subscription.id)
        .await
        .unwrap();
    let persuasion = items
        .iter()
        .find(|item| item.course_title == "Persuasion Fundamentals")
        .expect("persuasion course indexed");
    assert_eq!(
        persuasion.url.as_deref(),
        Some("https://almentor.net/course/persuasion")
    );
    assert!(persuasion.topics.contains(&"persuasion".to_owned()));

    let rerun = service
        .research_subscription_catalog(user, subscription.id)
        .await
        .unwrap();
    assert_eq!(rerun, 2);
    assert_eq!(
        repo.count_catalog_items(user, subscription.id)
            .await
            .unwrap(),
        2,
        "idempotent re-run keeps exactly one indexed copy per course"
    );
    assert!(matches!(
        service
            .research_subscription_catalog(user, Uuid::new_v4())
            .await,
        Err(KnowledgeError::NotFound("subscription"))
    ));
}

#[tokio::test]
async fn acquire_research_persists_tier_and_budget_in_postgres() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "knowledge-waterfall@example.com").await;
    let subscription = PgSubscriptionRepository::new(pool.clone())
        .create_subscription(
            user,
            &NewSubscription {
                primary_category_id: None,
                provider_url: None,
                provider_name: "almentor.net".to_owned(),
                cost: dec("299.0000"),
                currency: Currency::Egp,
                billing_cycle: BillingCycle::Monthly,
                next_renewal_date: Some(day(2026, 12, 21)),
            },
        )
        .await
        .unwrap();
    let subscriptions = PgSubscriptionRepository::new(pool.clone());
    subscriptions
        .replace_catalog_items(
            user,
            subscription.id,
            &[NewCatalogItem {
                course_title: "Executive Presence & Persuasion".to_owned(),
                url: Some("https://almentor.net/course/persuasion".to_owned()),
                topics: vec!["persuasion".to_owned()],
                goal_relevance_score: None,
                duration_min: None,
            }],
        )
        .await
        .unwrap();
    let stub = Arc::new(StubSearch {
        calls: AtomicUsize::new(0),
    });
    let service = build_service(
        &pool,
        stub.clone(),
        Arc::new(super::apalis_jobs::UnavailableCatalogResearchQueue),
    );
    let outcome = service
        .acquire_research(user, "learn persuasion")
        .await
        .unwrap();
    assert_eq!(outcome.tier_resolved, Some(Tier::ActiveSubscription));
    assert_eq!(outcome.subscription_hits.len(), 1);
    assert!(outcome.paid_option.is_none());
    assert_eq!(stub.calls.load(Ordering::SeqCst), 0);
    let saved = PgAcquisitionRepository::new(pool.clone())
        .list(user)
        .await
        .unwrap();
    assert_eq!(saved.len(), 1);
    assert_eq!(saved[0].tier_resolved, Some(Tier::ActiveSubscription));
    assert_eq!(
        PgAcquisitionRepository::new(pool.clone())
            .list(Uuid::new_v4())
            .await
            .unwrap()
            .len(),
        0
    );
}
