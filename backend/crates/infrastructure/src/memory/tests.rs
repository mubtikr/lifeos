//! Testcontainers integration tests for the TASK-406 memory engine: the real
//! pgvector PostgreSQL repository, hybrid RRF retrieval (latency, supersession,
//! tenancy, weighting), Tier-3 chunk participation, pin/edit/delete,
//! Sleep-Time Consolidation, 14-day transcript compression and the apalis
//! nightly runtime.
#![allow(
    clippy::unwrap_used,
    clippy::expect_used,
    clippy::panic,
    clippy::too_many_lines
)]

use std::path::PathBuf;
use std::sync::Arc;
use std::time::{Duration, Instant};

use async_trait::async_trait;
use chrono::{Timelike, Utc};
use lifeos_application::memory::ports::{
    Embedder, FactScope, FactSearchQuery, MemoryRepository, EMBEDDING_DIM,
};
use lifeos_application::memory::service::{
    EditFactCommand, IngestFactCommand, MemoryPorts, MemoryService,
};
use lifeos_domain::memory::fact::SourceModality;
use lifeos_domain::memory::MemoryError;
use rust_decimal::Decimal;
use sqlx::postgres::PgPoolOptions;
use sqlx::PgPool;
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use uuid::Uuid;

use super::apalis_jobs::spawn_memory_consolidation_runtime;
use super::config::MemorySettings;
use super::embedder::{EmbedderClientConfig, HttpEmbedder};
use super::hybrid_search::vector_literal;
use super::reader::{PgModuleSnapshotReader, PgRecentTurnsReader};
use super::repo::PgMemoryRepository;

async fn start_pg() -> (ContainerAsync<GenericImage>, String) {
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
    (
        container,
        format!("postgres://lifeos:lifeos@127.0.0.1:{port}/lifeos"),
    )
}

async fn connect(url: &str) -> PgPool {
    for _ in 0..120 {
        if let Ok(pool) = PgPoolOptions::new().max_connections(6).connect(url).await {
            return pool;
        }
        tokio::time::sleep(Duration::from_millis(500)).await;
    }
    panic!("postgres never became ready");
}

async fn apply_up_migrations(pool: &PgPool) {
    let migrations = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations");
    let mut files: Vec<PathBuf> = std::fs::read_dir(migrations)
        .unwrap()
        .filter_map(|entry| entry.ok().map(|entry| entry.path()))
        .filter(|path| {
            path.file_name()
                .is_some_and(|name| name.to_string_lossy().ends_with(".up.sql"))
        })
        .collect();
    files.sort();
    for path in files {
        let sql = std::fs::read_to_string(&path).unwrap();
        if let Err(error) = sqlx::raw_sql(sqlx::AssertSqlSafe(sql)).execute(pool).await {
            panic!("migration {} failed: {error}", path.display());
        }
    }
}

async fn start_db() -> (ContainerAsync<GenericImage>, PgPool) {
    let (container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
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
        "INSERT INTO users (email, password_hash_argon2id, timezone) VALUES ($1, 'hash', 'Africa/Cairo') RETURNING id",
    )
    .bind(email)
    .fetch_one(pool)
    .await
    .unwrap()
}

/// Deterministic 1024-dim embedding derived from an integer seed.
fn seed_vector(seed: usize) -> Vec<f32> {
    let mut vector = vec![0.0_f32; EMBEDDING_DIM];
    for (dim, slot) in vector.iter_mut().enumerate() {
        let raw = (seed * 31 + dim * 17) % 97;
        *slot = f32::from(u8::try_from(raw).unwrap()) / 97.0 - 0.5;
    }
    vector
}

fn unit(index: usize) -> Vec<f32> {
    let mut vector = vec![0.0_f32; EMBEDDING_DIM];
    vector[index] = 1.0;
    vector
}

fn similar_to(index: usize, mix_index: usize, cos: f32) -> Vec<f32> {
    let mut vector = vec![0.0_f32; EMBEDDING_DIM];
    let sin = (1.0_f32 - cos * cos).sqrt();
    vector[index] = cos;
    vector[mix_index] = sin;
    vector
}

struct TestEmbedder;

#[async_trait]
impl Embedder for TestEmbedder {
    async fn embed(&self, texts: &[String]) -> Result<Vec<Vec<f32>>, MemoryError> {
        Ok(texts
            .iter()
            .map(|text| match text.as_str() {
                "candidate supersede" => unit(0),
                "candidate reinforce" => similar_to(1, 2, 0.88),
                "candidate noop" => similar_to(3, 4, 0.88),
                "candidate add" => unit(5),
                "candidate fresh newer" => unit(6),
                other => {
                    let sum: usize = other.bytes().map(usize::from).sum();
                    seed_vector(sum % 500 + 1)
                }
            })
            .collect())
    }
}

fn service(pool: &PgPool, embedder: Arc<dyn Embedder>) -> MemoryService {
    MemoryService::new(MemoryPorts {
        repo: Arc::new(PgMemoryRepository::new(pool.clone())),
        embedder,
        snapshots: Arc::new(PgModuleSnapshotReader::new(pool.clone())),
        turns: Arc::new(PgRecentTurnsReader::new(pool.clone())),
    })
}

fn command(text: &str) -> IngestFactCommand {
    IngestFactCommand {
        pillar_key: Some("deen".to_owned()),
        fact_text: text.to_owned(),
        importance: Some(Decimal::new(6, 1)),
        source_modality: SourceModality::Chat,
        source_device_id: None,
        participants: vec![],
        raw_media_purged_at: None,
    }
}

async fn seed_fact_direct(
    pool: &PgPool,
    user_id: Uuid,
    text: &str,
    embedding: &[f32],
    importance: &str,
) -> Uuid {
    let literal = vector_literal(embedding);
    sqlx::query_scalar(
        "INSERT INTO memory_facts (user_id, pillar_key, fact_text, importance, embedding, source_modality) \
         VALUES ($1::uuid, 'deen', $2, $3::numeric(4,3), $4::vector, 'chat') RETURNING id",
    )
    .bind(user_id)
    .bind(text)
    .bind(importance)
    .bind(&literal)
    .fetch_one(pool)
    .await
    .unwrap()
}

/// Seeds 1,000 bilingual Arabic/English facts + one tailored hit.
async fn seed_bilingual_corpus(pool: &PgPool, user_id: Uuid) -> (Uuid, Vec<f32>) {
    let target_vector = seed_vector(7);
    let target_literal = vector_literal(&target_vector);
    let target_id: Uuid = sqlx::query_scalar(
        "INSERT INTO memory_facts (user_id, pillar_key, fact_text, importance, embedding, source_modality) \
         VALUES ($1::uuid, 'finance', 'zakat savings target is 20000 EGP this year — زكاة الفطر للعيد', 0.9, $2::vector, 'finance') RETURNING id",
    )
    .bind(user_id)
    .bind(&target_literal)
    .fetch_one(pool)
    .await
    .unwrap();
    let literals: Vec<String> = (0..1_000)
        .map(|hint| vector_literal(&seed_vector(hint + 20)))
        .collect();
    let texts: Vec<String> = (0..1_000_usize)
        .map(|hint| {
            if hint.is_multiple_of(2) {
                format!("الزكاة على المال المدخر fact number {hint}")
            } else {
                format!("morning deep work habit fact number {hint}")
            }
        })
        .collect();
    sqlx::query(
        "INSERT INTO memory_facts (user_id, pillar_key, fact_text, importance, embedding, source_modality) \
         SELECT $1::uuid, 'deen', t, 0.5, e::vector, 'chat' \
         FROM UNNEST($2::text[], $3::text[]) AS input(t, e)",
    )
    .bind(user_id)
    .bind(&texts)
    .bind(&literals)
    .execute(pool)
    .await
    .unwrap();
    (target_id, target_vector)
}

#[tokio::test]
async fn hybrid_rrf_returns_relevant_facts_bilingual() {
    let (_pg, pool) = start_db().await;
    let user = insert_user(&pool, "rrf@example.com").await;
    let (target_id, target_vector) = seed_bilingual_corpus(&pool, user).await;
    let repo = PgMemoryRepository::new(pool.clone());

    let semantic = repo
        .search_facts(&FactSearchQuery {
            user_id: user,
            query_text: Some("zakat savings EGP".to_owned()),
            query_embedding: Some(target_vector.clone()),
            scope: FactScope::Current,
            pillar_key: None,
            source_modality: None,
            limit: 10,
        })
        .await
        .unwrap();
    assert!(!semantic.is_empty());
    assert_eq!(
        semantic[0].fact.id, target_id,
        "the exact vector + lexical match must rank first"
    );
    assert!(semantic[0].memory_rank > Decimal::ZERO);

    // Arabic lexical path alone: the query vector is the negation of the
    // target embedding (the farthest possible point), so the target can only
    // surface through the Arabic tsvector GIN match on "زكاة الفطر".
    let farthest: Vec<f32> = target_vector.iter().map(|value| -value).collect();
    let lexical_arabic = repo
        .search_facts(&FactSearchQuery {
            user_id: user,
            query_text: Some("زكاة الفطر".to_owned()),
            query_embedding: Some(farthest),
            scope: FactScope::Current,
            pillar_key: None,
            source_modality: None,
            limit: 10,
        })
        .await
        .unwrap();
    assert!(
        lexical_arabic.iter().any(|hit| hit.fact.id == target_id),
        "Arabic lexical match must return the target zakat fact"
    );
    assert!(
        lexical_arabic
            .iter()
            .any(|hit| hit.fact.fact_text.contains("زكاة")),
        "Arabic lexical surface must include Arabic zakat facts"
    );
}

#[tokio::test]
async fn current_scope_excludes_superseded_historical_returns_them() {
    let (_pg, pool) = start_db().await;
    let user = insert_user(&pool, "bitemporal@example.com").await;
    let repo = PgMemoryRepository::new(pool.clone());
    let old_id = seed_fact_direct(&pool, user, "old salary is 10000 EGP", &unit(0), "0.5").await;
    let new_id = seed_fact_direct(&pool, user, "new salary is 15000 EGP", &unit(0), "0.7").await;
    repo.supersede_fact(user, old_id, new_id).await.unwrap();

    let current = repo
        .search_facts(&FactSearchQuery {
            user_id: user,
            query_text: Some("salary".to_owned()),
            query_embedding: Some(unit(0)),
            scope: FactScope::Current,
            pillar_key: None,
            source_modality: None,
            limit: 10,
        })
        .await
        .unwrap();
    assert!(current.iter().all(|hit| hit.fact.id != old_id));
    assert!(current.iter().any(|hit| hit.fact.id == new_id));

    let historical = repo
        .search_facts(&FactSearchQuery {
            user_id: user,
            query_text: Some("salary".to_owned()),
            query_embedding: Some(unit(0)),
            scope: FactScope::Historical,
            pillar_key: None,
            source_modality: None,
            limit: 10,
        })
        .await
        .unwrap();
    assert!(historical.iter().any(|hit| hit.fact.id == old_id));
    let old_hit = historical.iter().find(|hit| hit.fact.id == old_id).unwrap();
    assert!(old_hit.fact.valid_until.is_some());
    assert_eq!(old_hit.fact.superseded_by, Some(new_id));
    assert!(historical.iter().all(|hit| hit.fact.id != new_id));

    // list path (no query) obeys the same scope rule
    let current_list = repo
        .search_facts(&FactSearchQuery {
            user_id: user,
            query_text: None,
            query_embedding: None,
            scope: FactScope::Current,
            pillar_key: None,
            source_modality: None,
            limit: 10,
        })
        .await
        .unwrap();
    assert!(current_list.iter().all(|hit| hit.fact.id != old_id));
    let historical_list = repo
        .search_facts(&FactSearchQuery {
            user_id: user,
            query_text: None,
            query_embedding: None,
            scope: FactScope::Historical,
            pillar_key: None,
            source_modality: None,
            limit: 10,
        })
        .await
        .unwrap();
    assert_eq!(historical_list.len(), 1);
    assert_eq!(historical_list[0].fact.id, old_id);
}

#[tokio::test]
async fn hybrid_rrf_p99_under_50ms() {
    let (_pg, pool) = start_db().await;
    let user = insert_user(&pool, "latency@example.com").await;
    let (_, target_vector) = seed_bilingual_corpus(&pool, user).await;
    let repo = PgMemoryRepository::new(pool.clone());
    let query = FactSearchQuery {
        user_id: user,
        query_text: Some("zakat savings EGP".to_owned()),
        query_embedding: Some(target_vector),
        scope: FactScope::Current,
        pillar_key: None,
        source_modality: None,
        limit: 20,
    };
    // Warm-up.
    repo.search_facts(&query).await.unwrap();
    // p99 over 100 samples per trial; up to 3 trials absorb shared-runner
    // scheduling stalls while still failing if the query itself exceeds 50ms.
    let mut best_p99 = f64::MAX;
    let mut trials: Vec<f64> = Vec::new();
    for _ in 0..3 {
        let mut durations_ms: Vec<f64> = Vec::with_capacity(100);
        for _ in 0..100 {
            let started = Instant::now();
            let hits = repo.search_facts(&query).await.unwrap();
            durations_ms.push(started.elapsed().as_secs_f64() * 1_000.0);
            assert!(!hits.is_empty());
        }
        durations_ms.sort_by(|a, b| a.partial_cmp(b).unwrap());
        let p99_index = ((durations_ms.len() as f64 * 0.99).ceil() as usize) - 1;
        let p99 = durations_ms[p99_index];
        trials.push(p99);
        if p99 < best_p99 {
            best_p99 = p99;
        }
        if best_p99 < 50.0 {
            break;
        }
    }
    assert!(
        best_p99 < 50.0,
        "hybrid RRF p99 latency {best_p99:.2}ms must stay under 50ms (per-trial p99: {trials:?})"
    );
}

#[tokio::test]
async fn importance_and_recency_reorder_results() {
    let (_pg, pool) = start_db().await;
    let user = insert_user(&pool, "weights@example.com").await;
    let repo = PgMemoryRepository::new(pool.clone());
    let low = seed_fact_direct(&pool, user, "shared fact text", &unit(0), "0.200").await;
    let high = seed_fact_direct(&pool, user, "shared fact text", &unit(0), "0.900").await;

    let hits = repo
        .search_facts(&FactSearchQuery {
            user_id: user,
            query_text: Some("shared".to_owned()),
            query_embedding: Some(unit(0)),
            scope: FactScope::Current,
            pillar_key: None,
            source_modality: None,
            limit: 10,
        })
        .await
        .unwrap();
    assert_eq!(hits[0].fact.id, high, "higher importance must win");
    assert_eq!(hits[1].fact.id, low);

    // Equal importance: the fresher row wins the recency decay factor.
    sqlx::query("UPDATE memory_facts SET created_at = NOW() - INTERVAL '90 days' WHERE id = $1")
        .bind(low)
        .execute(&pool)
        .await
        .unwrap();
    sqlx::query("UPDATE memory_facts SET created_at = NOW() - INTERVAL '90 days' WHERE id = $1")
        .bind(high)
        .execute(&pool)
        .await
        .unwrap();
    let fresh = seed_fact_direct(&pool, user, "fresh same text", &unit(1), "0.500").await;
    let stale = seed_fact_direct(&pool, user, "fresh same text", &unit(1), "0.500").await;
    sqlx::query("UPDATE memory_facts SET created_at = NOW() - INTERVAL '90 days' WHERE id = $1")
        .bind(stale)
        .execute(&pool)
        .await
        .unwrap();
    let hits = repo
        .search_facts(&FactSearchQuery {
            user_id: user,
            query_text: Some("fresh".to_owned()),
            query_embedding: Some(unit(1)),
            scope: FactScope::Current,
            pillar_key: None,
            source_modality: None,
            limit: 10,
        })
        .await
        .unwrap();
    let fresh_rank = hits
        .iter()
        .find(|hit| hit.fact.id == fresh)
        .unwrap()
        .memory_rank;
    let stale_rank = hits
        .iter()
        .find(|hit| hit.fact.id == stale)
        .unwrap()
        .memory_rank;
    assert!(
        fresh_rank > stale_rank,
        "fresher fact must rank above stale one"
    );
}

#[tokio::test]
async fn rrf_never_leaks_other_users_facts() {
    let (_pg, pool) = start_db().await;
    let user_a = insert_user(&pool, "a@example.com").await;
    let user_b = insert_user(&pool, "b@example.com").await;
    let a_id = seed_fact_direct(&pool, user_a, "my private fact", &unit(0), "0.5").await;
    let b_id = seed_fact_direct(&pool, user_b, "my private fact", &unit(0), "0.5").await;
    let repo = PgMemoryRepository::new(pool.clone());
    let hits = repo
        .search_facts(&FactSearchQuery {
            user_id: user_a,
            query_text: Some("private".to_owned()),
            query_embedding: Some(unit(0)),
            scope: FactScope::Current,
            pillar_key: None,
            source_modality: None,
            limit: 100,
        })
        .await
        .unwrap();
    assert!(hits.iter().any(|hit| hit.fact.id == a_id));
    assert!(hits.iter().all(|hit| hit.fact.id != b_id));
    assert!(repo.get_fact(user_a, b_id).await.unwrap().is_none());
    assert!(!repo.delete_fact(user_a, b_id).await.unwrap());
}

async fn insert_knowledge_chunk(
    pool: &PgPool,
    user_id: Uuid,
    content: &str,
    embedding: &[f32],
) -> Uuid {
    let item: Uuid = sqlx::query_scalar(
        "INSERT INTO knowledge_items (user_id, item_type, title) VALUES ($1::uuid, 'book', 'Atomic Habits') RETURNING id",
    )
    .bind(user_id)
    .fetch_one(pool)
    .await
    .unwrap();
    let literal = vector_literal(embedding);
    sqlx::query_scalar(
        "INSERT INTO knowledge_chunks (user_id, knowledge_item_id, content, embedding) \
         VALUES ($1::uuid, $2::uuid, $3, $4::vector) RETURNING id",
    )
    .bind(user_id)
    .bind(item)
    .bind(content)
    .bind(&literal)
    .fetch_one(pool)
    .await
    .unwrap()
}

#[tokio::test]
async fn knowledge_chunks_participate_with_fact_bonus() {
    let (_pg, pool) = start_db().await;
    let user = insert_user(&pool, "chunks@example.com").await;
    let fact_text = "zakat is due on savings above nisab";
    let chunk_text = "zakat is due on savings above nisab — chapter three";
    seed_fact_direct(&pool, user, fact_text, &unit(0), "0.5").await;
    insert_knowledge_chunk(&pool, user, chunk_text, &unit(0)).await;
    let repo = PgMemoryRepository::new(pool.clone());
    let query = FactSearchQuery {
        user_id: user,
        query_text: Some("zakat savings nisab".to_owned()),
        query_embedding: Some(unit(0)),
        scope: FactScope::Current,
        pillar_key: None,
        source_modality: None,
        limit: 10,
    };
    let chunks = repo.search_chunks(&query).await.unwrap();
    assert_eq!(chunks.len(), 1);
    assert!(chunks[0].memory_rank > Decimal::ZERO);

    // The assembler merges facts + chunks: the equally-similar persona fact
    // (with the +1.0 Tier-2 fact bonus) outranks the book chunk.
    let service = service(&pool, Arc::new(TestEmbedder));
    let context = service
        .assemble_context(user, Some("zakat savings nisab"), Utc::now())
        .await
        .unwrap();
    let lines: Vec<&str> = context.facts.lines().collect();
    let fact_index = lines
        .iter()
        .position(|line| line.starts_with("- [deen]"))
        .unwrap();
    let chunk_index = lines
        .iter()
        .position(|line| line.starts_with("- [knowledge]"))
        .unwrap();
    assert!(
        fact_index < chunk_index,
        "persona fact must rank above the equally similar chunk: {lines:?}"
    );
}

#[tokio::test]
async fn pin_appends_to_core_block_and_enforces_800() {
    let (_pg, pool) = start_db().await;
    let user = insert_user(&pool, "pin@example.com").await;
    let whose = insert_user(&pool, "other@example.com").await;
    let service = service(&pool, Arc::new(TestEmbedder));
    let fact = service
        .ingest_fact(user, command("Loves Fajr deep work"))
        .await
        .unwrap();
    let pinned = service.pin_fact(user, fact.fact.id).await.unwrap();
    assert!(pinned.pinned_in_core);
    let other_view = service.get_fact(whose, fact.fact.id).await.unwrap();
    assert!(other_view.is_none(), "tenancy on pin/get");
    assert!(matches!(
        service.pin_fact(whose, fact.fact.id).await,
        Err(MemoryError::NotFound(_))
    ));

    let core = service.core_block(user).await.unwrap().unwrap();
    assert!(core
        .content_md
        .contains(&format!("[fact:{}]", fact.fact.id)));
    assert!(core.token_count > 0);
    // idempotent
    service.pin_fact(user, fact.fact.id).await.unwrap();
    let core = service.core_block(user).await.unwrap().unwrap();
    assert_eq!(
        core.content_md
            .matches(&format!("[fact:{}]", fact.fact.id))
            .count(),
        1
    );

    let unpinned = service.unpin_fact(user, fact.fact.id).await.unwrap();
    assert!(!unpinned.pinned_in_core);
    let core = service.core_block(user).await.unwrap().unwrap();
    assert!(core.content_md.trim().is_empty());

    // 800-token core budget: a fact too large is rejected
    let huge = "big memory fact ".repeat(220);
    let big = service.ingest_fact(user, command(&huge)).await.unwrap();
    assert!(matches!(
        service.pin_fact(user, big.fact.id).await,
        Err(MemoryError::CoreBudgetExceeded(_))
    ));
}

#[tokio::test]
async fn edit_updates_text_tsv_only_not_validity() {
    let (_pg, pool) = start_db().await;
    let user = insert_user(&pool, "edit@example.com").await;
    let service = service(&pool, Arc::new(TestEmbedder));
    let fact = service
        .ingest_fact(user, command("initial memory text"))
        .await
        .unwrap();
    let edited = service
        .edit_fact(
            user,
            fact.fact.id,
            &EditFactCommand {
                fact_text: Some("edited memory text".to_owned()),
                pillar_key: Some("finance".to_owned()),
                set_pillar: true,
                importance: Some(Decimal::new(9, 1)),
            },
        )
        .await
        .unwrap()
        .unwrap();
    assert_eq!(edited.fact.fact_text, "edited memory text");
    assert_eq!(edited.fact.pillar_key.as_deref(), Some("finance"));
    assert_eq!(edited.fact.importance, Decimal::new(9, 1));
    assert!(edited.fact.valid_until.is_none());
    assert!(edited.fact.superseded_by.is_none());

    // generated tsv follows the new text (tenant-scoped)
    let tsv_hit: bool = sqlx::query_scalar(
        "SELECT tsv @@ websearch_to_tsquery('simple', 'edited') FROM memory_facts \
         WHERE user_id = $1::uuid AND id = $2::uuid",
    )
    .bind(user)
    .bind(fact.fact.id)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert!(tsv_hit);
    let old_hit: bool = sqlx::query_scalar(
        "SELECT tsv @@ websearch_to_tsquery('simple', 'initial') FROM memory_facts \
         WHERE user_id = $1::uuid AND id = $2::uuid",
    )
    .bind(user)
    .bind(fact.fact.id)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert!(!old_hit);
}

#[tokio::test]
async fn delete_removes_row_edges_cascade() {
    let (_pg, pool) = start_db().await;
    let user = insert_user(&pool, "delete@example.com").await;
    let service = service(&pool, Arc::new(TestEmbedder));
    let repo = PgMemoryRepository::new(pool.clone());
    let old_id = seed_fact_direct(&pool, user, "old truth", &unit(0), "0.5").await;
    let new_id = seed_fact_direct(&pool, user, "new truth", &unit(0), "0.7").await;
    repo.supersede_fact(user, old_id, new_id).await.unwrap();
    let edges_before: i64 =
        sqlx::query_scalar("SELECT COUNT(*) FROM memory_edges WHERE user_id = $1::uuid")
            .bind(user)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(edges_before, 1);

    assert!(service.delete_fact(user, new_id).await.unwrap());
    assert!(!service.delete_fact(user, new_id).await.unwrap());
    let edges_after: i64 =
        sqlx::query_scalar("SELECT COUNT(*) FROM memory_edges WHERE user_id = $1::uuid")
            .bind(user)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(edges_after, 0, "edges cascade on fact delete");
    let old = repo.get_fact(user, old_id).await.unwrap().unwrap();
    assert!(
        old.superseded_by.is_none(),
        "superseded_by FK nulls on delete"
    );
}

#[tokio::test]
async fn consolidation_supersedes_and_reinforces_end_to_end() {
    let (_pg, pool) = start_db().await;
    let user = insert_user(&pool, "consolidate@example.com").await;
    let service = service(&pool, Arc::new(TestEmbedder));
    let repo = PgMemoryRepository::new(pool.clone());
    // Existing truths older than the 7-day candidate window.
    let existing_a = seed_fact_direct(&pool, user, "existing a", &unit(0), "0.500").await;
    let existing_c = seed_fact_direct(&pool, user, "existing c", &unit(1), "0.400").await;
    let existing_e = seed_fact_direct(&pool, user, "existing e", &unit(3), "0.800").await;
    service.pin_fact(user, existing_a).await.unwrap();
    sqlx::query(
        "UPDATE memory_facts SET created_at = NOW() - INTERVAL '20 days' WHERE user_id = $1::uuid",
    )
    .bind(user)
    .execute(&pool)
    .await
    .unwrap();
    for text in [
        "candidate supersede",
        "candidate reinforce",
        "candidate noop",
        "candidate add",
    ] {
        service.ingest_fact(user, command(text)).await.unwrap();
    }
    let now = Utc::now();
    let report = service.consolidate_once(user, now).await.unwrap();
    assert_eq!(report.superseded, 1, "{report:?}");
    assert_eq!(report.reinforced, 1, "{report:?}");
    assert_eq!(report.noop, 1, "{report:?}");
    assert_eq!(report.added, 1, "{report:?}");

    let a = repo.get_fact(user, existing_a).await.unwrap().unwrap();
    assert!(a.valid_until.is_some());
    assert!(a.superseded_by.is_some());
    let c = repo.get_fact(user, existing_c).await.unwrap().unwrap();
    assert_eq!(c.importance, Decimal::new(45, 2));
    let e = repo.get_fact(user, existing_e).await.unwrap().unwrap();
    assert_eq!(e.importance, Decimal::new(8, 1));
    let core = service.core_block(user).await.unwrap().unwrap();
    assert!(
        !core.content_md.contains("existing a"),
        "superseded fact must leave the Tier-1 core block: {}",
        core.content_md
    );
    let edges: i64 = sqlx::query_scalar("SELECT COUNT(*) FROM memory_edges WHERE user_id = $1::uuid AND relation_type = 'supersedes'")
        .bind(user)
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(edges, 1);
}

async fn insert_old_meeting_transcript(pool: &PgPool, user: Uuid) {
    let device: Uuid = sqlx::query_scalar(
        "INSERT INTO sensory_devices (user_id, device_name, modality, status) \
         VALUES ($1::uuid, 'Phone mic', 'room_mic', 'active') RETURNING id",
    )
    .bind(user)
    .fetch_one(pool)
    .await
    .unwrap();
    let session: Uuid = sqlx::query_scalar(
        "INSERT INTO ambient_sessions (user_id, device_id, started_at, ended_at) \
         VALUES ($1::uuid, $2::uuid, NOW() - INTERVAL '20 days', NOW() - INTERVAL '20 days' + INTERVAL '1 hour') RETURNING id",
    )
    .bind(user)
    .bind(device)
    .fetch_one(pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO meeting_transcripts (user_id, session_id, summary_json, participants, created_at) \
         VALUES ($1::uuid, $2::uuid, '{\"summary\": \"Discussed the Q1 launch plan\"}'::jsonb, ARRAY['Ali','Mona'], NOW() - INTERVAL '20 days')",
    )
    .bind(user)
    .bind(session)
    .execute(pool)
    .await
    .unwrap();
}

#[tokio::test]
async fn consolidation_older_fresh_duplicate_is_superseded_by_newer() {
    let (_pg, pool) = start_db().await;
    let user = insert_user(&pool, "freshdup@example.com").await;
    let service = service(&pool, Arc::new(TestEmbedder));
    let repo = PgMemoryRepository::new(pool.clone());
    let older_id = seed_fact_direct(&pool, user, "fresh duplicate older", &unit(6), "0.500").await;
    tokio::time::sleep(Duration::from_millis(50)).await;
    let newer = service
        .ingest_fact(user, command("candidate fresh newer"))
        .await
        .unwrap();
    let report = service.consolidate_once(user, Utc::now()).await.unwrap();
    assert_eq!(report.superseded, 1, "{report:?}");
    let older = repo.get_fact(user, older_id).await.unwrap().unwrap();
    assert!(older.valid_until.is_some());
    assert_eq!(older.superseded_by, Some(newer.fact.id));
    let newer_row = repo.get_fact(user, newer.fact.id).await.unwrap().unwrap();
    assert!(newer_row.is_current());
    assert!(newer_row.superseded_by.is_none());
}

#[tokio::test]
async fn transcript_compression_creates_episode_once() {
    let (_pg, pool) = start_db().await;
    let user = insert_user(&pool, "episodes@example.com").await;
    insert_old_meeting_transcript(&pool, user).await;
    let service = service(&pool, Arc::new(TestEmbedder));
    let now = Utc::now();
    let first = service.consolidate_once(user, now).await.unwrap();
    assert_eq!(first.episodes_created, 1);
    let count: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM memory_episodes WHERE user_id = $1::uuid AND source_modality = 'room_mic' AND embedding IS NOT NULL",
    )
    .bind(user)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(count, 1);
    let (summary,): (String,) =
        sqlx::query_as("SELECT summary_text FROM memory_episodes WHERE user_id = $1::uuid LIMIT 1")
            .bind(user)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert!(summary.contains("Q1 launch plan"));

    let second = service.consolidate_once(user, now).await.unwrap();
    assert_eq!(second.episodes_created, 0, "compression is idempotent");
}

#[tokio::test]
async fn apalis_nightly_consolidation_runtime_processes_users() {
    let (_pg, pool) = start_db().await;
    let (_vk, valkey_url) = start_valkey().await;
    let user = insert_user(&pool, "apalis@example.com").await;
    let repo = PgMemoryRepository::new(pool.clone());
    let existing = seed_fact_direct(&pool, user, "existing a", &unit(0), "0.500").await;
    sqlx::query("UPDATE memory_facts SET created_at = NOW() - INTERVAL '20 days' WHERE id = $1")
        .bind(existing)
        .execute(&pool)
        .await
        .unwrap();
    let service = Arc::new(service(&pool, Arc::new(TestEmbedder)));
    service
        .ingest_fact(user, command("candidate supersede"))
        .await
        .unwrap();
    let settings = MemorySettings {
        consolidation_hour: Utc::now().hour(),
        tick_interval: Duration::from_millis(200),
        retry_attempts: 2,
        queue_name: format!("memory-consolidation-test-{}", Uuid::new_v4()),
    };
    let handles = spawn_memory_consolidation_runtime(settings, &valkey_url, Arc::clone(&service))
        .await
        .unwrap();
    let mut superseded = false;
    for _ in 0..100 {
        let fact = repo.get_fact(user, existing).await.unwrap().unwrap();
        if fact.valid_until.is_some() {
            superseded = true;
            break;
        }
        tokio::time::sleep(Duration::from_millis(150)).await;
    }
    handles.abort();
    assert!(
        superseded,
        "scheduler + apalis worker must consolidate the user"
    );
}

#[tokio::test]
async fn apalis_nightly_runtime_enqueues_each_user_once_per_night() {
    let (_pg, pool) = start_db().await;
    let (_vk, valkey_url) = start_valkey().await;
    let user = insert_user(&pool, "once@example.com").await;
    let repo = PgMemoryRepository::new(pool.clone());
    let existing = seed_fact_direct(&pool, user, "existing reinforce", &unit(1), "0.400").await;
    sqlx::query("UPDATE memory_facts SET created_at = NOW() - INTERVAL '20 days' WHERE id = $1")
        .bind(existing)
        .execute(&pool)
        .await
        .unwrap();
    let service = Arc::new(service(&pool, Arc::new(TestEmbedder)));
    service
        .ingest_fact(user, command("candidate reinforce"))
        .await
        .unwrap();
    let settings = MemorySettings {
        consolidation_hour: Utc::now().hour(),
        tick_interval: Duration::from_millis(150),
        retry_attempts: 2,
        queue_name: format!("memory-consolidation-once-{}", Uuid::new_v4()),
    };
    let handles = spawn_memory_consolidation_runtime(settings, &valkey_url, Arc::clone(&service))
        .await
        .unwrap();
    let mut reinforced = false;
    for _ in 0..120 {
        let fact = repo.get_fact(user, existing).await.unwrap().unwrap();
        if fact.importance == Decimal::new(45, 2) {
            reinforced = true;
            break;
        }
        tokio::time::sleep(Duration::from_millis(100)).await;
    }
    assert!(
        reinforced,
        "first nightly pass must reinforce the existing fact"
    );
    tokio::time::sleep(Duration::from_millis(1_200)).await;
    let after = repo.get_fact(user, existing).await.unwrap().unwrap();
    handles.abort();
    assert_eq!(
        after.importance,
        Decimal::new(45, 2),
        "scheduler must enqueue each user once per night"
    );
}

#[tokio::test]
async fn http_embedder_contract_against_stub_server() {
    use axum::{routing::post, Json, Router};

    let app = Router::new().route(
        "/v1/embed",
        post(|Json(body): Json<serde_json::Value>| async move {
            let inputs = body["inputs"].as_array().cloned().unwrap_or_default();
            let mut vectors: Vec<Vec<f32>> = Vec::new();
            for input in inputs {
                let text = input.as_str().unwrap_or("");
                vectors.push(seed_vector(text.len() + 1));
            }
            Json(serde_json::json!({ "embeddings": vectors, "dim": EMBEDDING_DIM }))
        }),
    );
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let addr = listener.local_addr().unwrap();
    let server = tokio::spawn(async move {
        let _ = axum::serve(listener, app).await;
    });

    let embedder = HttpEmbedder::new(EmbedderClientConfig {
        base_url: format!("http://{addr}"),
        api_key: "test-key".to_owned(),
        timeout: Duration::from_secs(2),
        breaker: crate::laya::circuit_breaker::BreakerConfig::default(),
    })
    .unwrap();
    let vectors = embedder
        .embed(&["hello".to_owned(), "زكاة".to_owned()])
        .await
        .unwrap();
    assert_eq!(vectors.len(), 2);
    assert_eq!(vectors[0].len(), EMBEDDING_DIM);
    assert_ne!(vectors[0], vectors[1]);
    server.abort();

    // unreachable worker maps to MemoryError::Embedder (never a panic)
    let broken = HttpEmbedder::new(EmbedderClientConfig {
        base_url: "http://127.0.0.1:1".to_owned(),
        api_key: "test-key".to_owned(),
        timeout: Duration::from_millis(300),
        breaker: crate::laya::circuit_breaker::BreakerConfig::default(),
    })
    .unwrap();
    let error = broken.embed(&["x".to_owned()]).await.unwrap_err();
    assert!(matches!(error, MemoryError::Embedder(_)));
}
