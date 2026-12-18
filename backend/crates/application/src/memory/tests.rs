#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::collections::HashMap;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex};

use async_trait::async_trait;
use chrono::{DateTime, Duration, Utc};
use lifeos_domain::memory::fact::SourceModality;
use lifeos_domain::memory::rank::{memory_rank, rrf_score};
use lifeos_domain::memory::tokens::estimate_tokens;
use lifeos_domain::memory::{MemoryError, Provenance};
use rust_decimal::Decimal;
use uuid::Uuid;

use super::ports::{
    CoreBlock, EpisodeDraft, FactBrowseQuery, FactBrowseResult, FactCursor, FactEdit, FactFacets,
    FactHistory, FactHistoryItem, FactScope, FactSearchQuery, FactSort, FactStatsCounts,
    KnowledgeChunkHit, MemoryRepository, ModuleSnapshotReader, NewFactRecord, RankedFactHit,
    RecentTurnsReader, SimilarFact, StoredFact, EMBEDDING_DIM,
};
use super::service::{
    EditFactCommand, IngestFactCommand, MemoryPorts, MemoryService, SearchMemoryQuery,
};

fn ts(seconds: i64) -> DateTime<Utc> {
    DateTime::from_timestamp(seconds, 0).unwrap()
}

fn unit(index: usize) -> Vec<f32> {
    let mut v = vec![0.0_f32; EMBEDDING_DIM];
    v[index] = 1.0;
    v
}

/// Builds a unit vector with cosine similarity `cos` to `unit(index)`.
fn similar_to(index: usize, mix_index: usize, cos: f32) -> Vec<f32> {
    let mut v = vec![0.0_f32; EMBEDDING_DIM];
    let sin = (1.0_f32 - cos * cos).sqrt();
    v[index] = cos;
    v[mix_index] = sin;
    v
}

fn cosine(a: &[f32], b: &[f32]) -> f32 {
    let dot: f32 = a.iter().zip(b).map(|(x, y)| x * y).sum();
    let na: f32 = a.iter().map(|x| x * x).sum::<f32>().sqrt();
    let nb: f32 = b.iter().map(|x| x * x).sum::<f32>().sqrt();
    if na == 0.0 || nb == 0.0 {
        0.0
    } else {
        dot / (na * nb)
    }
}

struct FakeEmbedder {
    vectors: HashMap<String, Vec<f32>>,
    fail: AtomicBool,
}

impl FakeEmbedder {
    fn new() -> Self {
        Self {
            vectors: HashMap::new(),
            fail: AtomicBool::new(false),
        }
    }

    fn with(mut self, text: &str, vector: Vec<f32>) -> Self {
        self.vectors.insert(text.to_owned(), vector);
        self
    }
}

#[async_trait]
impl super::ports::Embedder for FakeEmbedder {
    async fn embed(&self, texts: &[String]) -> Result<Vec<Vec<f32>>, MemoryError> {
        if self.fail.load(Ordering::SeqCst) {
            return Err(MemoryError::Embedder("down".to_owned()));
        }
        Ok(texts
            .iter()
            .map(|text| {
                self.vectors.get(text).cloned().unwrap_or_else(|| {
                    let mut v = vec![0.0_f32; EMBEDDING_DIM];
                    v[7] = 1.0;
                    v
                })
            })
            .collect())
    }
}

#[derive(Default)]
struct FakeState {
    facts: Vec<StoredFact>,
    embeddings: HashMap<Uuid, Vec<f32>>,
    core: Option<CoreBlock>,
    episodes: Vec<EpisodeDraft>,
    edges: Vec<(Uuid, Uuid)>,
    transcript_days: Vec<EpisodeDraft>,
    inserted: Vec<Vec<f32>>,
}

struct FakeRepo {
    state: Mutex<FakeState>,
}

impl FakeRepo {
    fn new() -> Self {
        Self {
            state: Mutex::new(FakeState::default()),
        }
    }

    fn seed_fact(
        &self,
        user_id: Uuid,
        fact_text: &str,
        importance: Decimal,
        embedding: Vec<f32>,
        created_at: DateTime<Utc>,
    ) -> Uuid {
        let mut state = self.state.lock().unwrap();
        let id = Uuid::new_v4();
        state.facts.push(StoredFact {
            id,
            user_id,
            pillar_key: Some("deen".to_owned()),
            fact_text: fact_text.to_owned(),
            importance,
            valid_from: created_at,
            valid_until: None,
            superseded_by: None,
            provenance: Provenance {
                source_modality: SourceModality::Chat,
                source_device_id: None,
                participants: vec![],
                raw_media_purged_at: None,
            },
            created_at,
            updated_at: created_at,
            deleted_at: None,
            source_title: None,
            source_excerpt: None,
            source_device_name: None,
        });
        state.embeddings.insert(id, embedding);
        id
    }

    fn fact(&self, id: Uuid) -> StoredFact {
        self.state
            .lock()
            .unwrap()
            .facts
            .iter()
            .find(|fact| fact.id == id)
            .cloned()
            .unwrap()
    }

    fn supersede(&self, id: Uuid, superseded_by: Uuid) {
        let mut state = self.state.lock().unwrap();
        let now = Utc::now();
        if let Some(fact) = state.facts.iter_mut().find(|f| f.id == id) {
            fact.valid_until = Some(now);
            fact.superseded_by = Some(superseded_by);
        }
    }
}

fn matches_filters(fact: &StoredFact, query: &FactSearchQuery) -> bool {
    let scope_ok = match query.scope {
        FactScope::Current => fact.valid_until.is_none(),
        FactScope::Historical => fact.valid_until.is_some(),
    };
    let pillar_ok = query
        .pillar_key
        .as_deref()
        .is_none_or(|pillar| fact.pillar_key.as_deref() == Some(pillar));
    let modality_ok = query
        .source_modality
        .is_none_or(|modality| fact.provenance.source_modality == modality);
    fact.user_id == query.user_id
        && fact.deleted_at.is_none()
        && scope_ok
        && pillar_ok
        && modality_ok
}

#[async_trait]
impl MemoryRepository for FakeRepo {
    async fn insert_fact(&self, record: NewFactRecord) -> Result<StoredFact, MemoryError> {
        let mut state = self.state.lock().unwrap();
        let now = Utc::now();
        let id = Uuid::new_v4();
        let fact = StoredFact {
            id,
            user_id: record.user_id,
            pillar_key: record.pillar_key,
            fact_text: record.fact_text,
            importance: record.importance,
            valid_from: now,
            valid_until: None,
            superseded_by: None,
            provenance: Provenance {
                source_modality: record.source_modality,
                source_device_id: record.source_device_id,
                participants: record.participants,
                raw_media_purged_at: record.raw_media_purged_at,
            },
            created_at: now,
            updated_at: now,
            deleted_at: None,
            source_title: record.source_title,
            source_excerpt: record.source_excerpt,
            source_device_name: None,
        };
        state.embeddings.insert(id, record.embedding);
        state.facts.push(fact.clone());
        Ok(fact)
    }

    async fn get_fact(&self, user_id: Uuid, id: Uuid) -> Result<Option<StoredFact>, MemoryError> {
        Ok(self
            .state
            .lock()
            .unwrap()
            .facts
            .iter()
            .find(|fact| fact.id == id && fact.user_id == user_id && fact.deleted_at.is_none())
            .cloned())
    }

    async fn search_facts(
        &self,
        query: &FactSearchQuery,
    ) -> Result<Vec<RankedFactHit>, MemoryError> {
        let state = self.state.lock().unwrap();
        let now = Utc::now();
        let rrf = if query.query_text.is_some() {
            rrf_score(Some(1), Some(1))
        } else {
            Decimal::ZERO
        };
        let mut hits: Vec<RankedFactHit> = state
            .facts
            .iter()
            .filter(|fact| matches_filters(fact, query))
            .map(|fact| RankedFactHit {
                memory_rank: memory_rank(rrf, fact.importance, fact.created_at, now),
                fact: fact.clone(),
            })
            .collect();
        hits.sort_by(|a, b| {
            b.memory_rank
                .cmp(&a.memory_rank)
                .then_with(|| a.fact.id.cmp(&b.fact.id))
        });
        hits.truncate(usize::try_from(query.limit).unwrap_or(0));
        Ok(hits)
    }

    async fn search_chunks(
        &self,
        _query: &FactSearchQuery,
    ) -> Result<Vec<KnowledgeChunkHit>, MemoryError> {
        Ok(Vec::new())
    }

    async fn update_fact(
        &self,
        user_id: Uuid,
        id: Uuid,
        edit: &FactEdit,
    ) -> Result<Option<StoredFact>, MemoryError> {
        let mut state = self.state.lock().unwrap();
        let now = Utc::now();
        let Some(fact) = state
            .facts
            .iter_mut()
            .find(|fact| fact.id == id && fact.user_id == user_id)
        else {
            return Ok(None);
        };
        if let Some(text) = &edit.fact_text {
            fact.fact_text = text.clone();
        }
        if edit.set_pillar {
            fact.pillar_key = edit.pillar_key.clone();
        }
        if let Some(importance) = edit.importance {
            fact.importance = importance;
        }
        fact.updated_at = now;
        Ok(Some(fact.clone()))
    }

    async fn delete_fact(&self, user_id: Uuid, id: Uuid) -> Result<bool, MemoryError> {
        let mut state = self.state.lock().unwrap();
        let before = state.facts.len();
        state
            .facts
            .retain(|fact| !(fact.id == id && fact.user_id == user_id));
        Ok(state.facts.len() < before)
    }

    async fn soft_delete_fact(&self, user_id: Uuid, id: Uuid) -> Result<bool, MemoryError> {
        let mut state = self.state.lock().unwrap();
        let Some(fact) = state
            .facts
            .iter_mut()
            .find(|fact| fact.id == id && fact.user_id == user_id && fact.deleted_at.is_none())
        else {
            return Ok(false);
        };
        fact.deleted_at = Some(Utc::now());
        fact.updated_at = Utc::now();
        Ok(true)
    }

    async fn restore_fact(
        &self,
        user_id: Uuid,
        id: Uuid,
    ) -> Result<Option<StoredFact>, MemoryError> {
        let mut state = self.state.lock().unwrap();
        let Some(fact) = state
            .facts
            .iter_mut()
            .find(|fact| fact.id == id && fact.user_id == user_id && fact.deleted_at.is_some())
        else {
            return Ok(None);
        };
        fact.deleted_at = None;
        fact.updated_at = Utc::now();
        Ok(Some(fact.clone()))
    }

    async fn browse_facts(&self, query: &FactBrowseQuery) -> Result<FactBrowseResult, MemoryError> {
        let state = self.state.lock().unwrap();
        let now = Utc::now();
        let hybrid = query.query_text.is_some();
        let rrf = if hybrid {
            rrf_score(Some(1), Some(1))
        } else {
            Decimal::ZERO
        };
        let mut all: Vec<RankedFactHit> = state
            .facts
            .iter()
            .filter(|fact| {
                if fact.user_id != query.user_id || fact.deleted_at.is_some() {
                    return false;
                }
                let scope_ok = match query.scope {
                    FactScope::Current => fact.valid_until.is_none(),
                    FactScope::Historical => fact.valid_until.is_some(),
                };
                let pillar_ok = query
                    .pillar_key
                    .as_deref()
                    .is_none_or(|pillar| fact.pillar_key.as_deref() == Some(pillar));
                let modality_ok = query
                    .source_modality
                    .is_none_or(|modality| fact.provenance.source_modality == modality);
                scope_ok && pillar_ok && modality_ok
            })
            .map(|fact| RankedFactHit {
                memory_rank: memory_rank(rrf, fact.importance, fact.created_at, now),
                fact: fact.clone(),
            })
            .collect();
        let total = i64::try_from(all.len()).unwrap_or(i64::MAX);
        let mut facets = FactFacets::default();
        for fact in state
            .facts
            .iter()
            .filter(|fact| fact.user_id == query.user_id && fact.deleted_at.is_none())
        {
            let scope_ok = match query.scope {
                FactScope::Current => fact.valid_until.is_none(),
                FactScope::Historical => fact.valid_until.is_some(),
            };
            if !scope_ok {
                continue;
            }
            if let Some(pillar) = &fact.pillar_key {
                *facets.pillars.entry(pillar.clone()).or_insert(0) += 1;
            }
            *facets
                .modalities
                .entry(fact.provenance.source_modality.as_str().to_owned())
                .or_insert(0) += 1;
        }
        if hybrid {
            all.sort_by(|a, b| {
                b.memory_rank
                    .cmp(&a.memory_rank)
                    .then_with(|| a.fact.id.cmp(&b.fact.id))
            });
        } else {
            match query.sort {
                FactSort::Recent => all.sort_by(|a, b| {
                    b.fact
                        .created_at
                        .cmp(&a.fact.created_at)
                        .then_with(|| a.fact.id.cmp(&b.fact.id))
                }),
                FactSort::Oldest => all.sort_by(|a, b| {
                    a.fact
                        .created_at
                        .cmp(&b.fact.created_at)
                        .then_with(|| a.fact.id.cmp(&b.fact.id))
                }),
                FactSort::Importance => all.sort_by(|a, b| {
                    b.fact
                        .importance
                        .cmp(&a.fact.importance)
                        .then_with(|| b.fact.created_at.cmp(&a.fact.created_at))
                        .then_with(|| a.fact.id.cmp(&b.fact.id))
                }),
            }
        }
        if let Some(cursor) = &query.cursor {
            all.retain(|hit| match cursor {
                FactCursor::Rank { memory_rank, id } => {
                    hit.memory_rank < *memory_rank
                        || (hit.memory_rank == *memory_rank && hit.fact.id > *id)
                }
                FactCursor::Recent { created_at, id } => {
                    hit.fact.created_at < *created_at
                        || (hit.fact.created_at == *created_at && hit.fact.id > *id)
                }
                FactCursor::Oldest { created_at, id } => {
                    hit.fact.created_at > *created_at
                        || (hit.fact.created_at == *created_at && hit.fact.id > *id)
                }
                FactCursor::Importance {
                    importance,
                    created_at,
                    id,
                } => {
                    hit.fact.importance < *importance
                        || (hit.fact.importance == *importance
                            && (hit.fact.created_at < *created_at
                                || (hit.fact.created_at == *created_at && hit.fact.id > *id)))
                }
            });
        }
        let limit = usize::try_from(query.limit).unwrap_or(0);
        let has_more = all.len() > limit;
        all.truncate(limit);
        Ok(FactBrowseResult {
            hits: all,
            total,
            facets,
            has_more,
        })
    }

    async fn fact_history(
        &self,
        user_id: Uuid,
        id: Uuid,
    ) -> Result<Option<FactHistory>, MemoryError> {
        let state = self.state.lock().unwrap();
        let Some(target) = state
            .facts
            .iter()
            .find(|fact| fact.id == id && fact.user_id == user_id && fact.deleted_at.is_none())
        else {
            return Ok(None);
        };
        let mut ids: Vec<Uuid> = Vec::new();
        let mut current = Some(target.id);
        let mut guard = 0;
        while let Some(fact_id) = current {
            guard += 1;
            if guard > 64 || ids.contains(&fact_id) {
                break;
            }
            let Some(fact) = state.facts.iter().find(|fact| fact.id == fact_id) else {
                break;
            };
            ids.push(fact_id);
            current = state
                .facts
                .iter()
                .find(|candidate| candidate.superseded_by == Some(fact.id))
                .map(|candidate| candidate.id);
        }
        ids.reverse();
        let chain = ids
            .iter()
            .filter_map(|fact_id| state.facts.iter().find(|fact| fact.id == *fact_id))
            .map(|fact| FactHistoryItem {
                id: fact.id,
                fact_text: fact.fact_text.clone(),
                valid_from: fact.valid_from,
                valid_until: fact.valid_until,
                relation: if fact.valid_until.is_none() {
                    "current".to_owned()
                } else {
                    "superseded".to_owned()
                },
            })
            .collect();
        Ok(Some(FactHistory {
            chain,
            supersedes: state
                .facts
                .iter()
                .find(|candidate| candidate.superseded_by == Some(target.id))
                .map(|candidate| candidate.id),
            superseded_by: target.superseded_by,
        }))
    }

    async fn fact_stats(&self, user_id: Uuid) -> Result<FactStatsCounts, MemoryError> {
        let state = self.state.lock().unwrap();
        let mut stats = FactStatsCounts::default();
        for fact in state
            .facts
            .iter()
            .filter(|fact| fact.user_id == user_id && fact.deleted_at.is_none())
        {
            stats.total_facts += 1;
            if fact.valid_until.is_none() {
                stats.current_count += 1;
            } else {
                stats.historical_count += 1;
            }
            if let Some(pillar) = &fact.pillar_key {
                *stats.pillar_counts.entry(pillar.clone()).or_insert(0) += 1;
            }
            *stats
                .modality_counts
                .entry(fact.provenance.source_modality.as_str().to_owned())
                .or_insert(0) += 1;
            stats.last_updated_at = Some(
                stats
                    .last_updated_at
                    .map_or(fact.updated_at, |prev| prev.max(fact.updated_at)),
            );
        }
        Ok(stats)
    }

    async fn latest_core_block(&self, user_id: Uuid) -> Result<Option<CoreBlock>, MemoryError> {
        let _ = user_id;
        Ok(self.state.lock().unwrap().core.clone())
    }

    async fn save_core_block(
        &self,
        user_id: Uuid,
        content_md: &str,
        token_count: i32,
    ) -> Result<CoreBlock, MemoryError> {
        let _ = user_id;
        let block = CoreBlock {
            content_md: content_md.to_owned(),
            token_count,
            updated_at: Utc::now(),
        };
        self.state.lock().unwrap().core = Some(block.clone());
        Ok(block)
    }

    async fn top_similar(
        &self,
        user_id: Uuid,
        fact_id: Uuid,
        limit: i64,
    ) -> Result<Vec<SimilarFact>, MemoryError> {
        let state = self.state.lock().unwrap();
        let Some(target) = state.embeddings.get(&fact_id) else {
            return Ok(Vec::new());
        };
        let Some(target_fact) = state.facts.iter().find(|fact| fact.id == fact_id) else {
            return Ok(Vec::new());
        };
        let target_order = (target_fact.created_at, target_fact.id);
        let mut scored: Vec<SimilarFact> = state
            .facts
            .iter()
            .filter(|fact| fact.user_id == user_id && fact.id != fact_id && fact.is_current())
            .filter(|fact| (fact.created_at, fact.id) < target_order)
            .filter_map(|fact| {
                state.embeddings.get(&fact.id).map(|embedding| {
                    let sim = cosine(target, embedding);
                    let similarity = Decimal::from_f64_retain(f64::from(sim))
                        .unwrap_or(Decimal::ZERO)
                        .round_dp(6);
                    SimilarFact {
                        fact: fact.clone(),
                        similarity,
                    }
                })
            })
            .collect();
        scored.sort_by(|a, b| {
            b.similarity
                .cmp(&a.similarity)
                .then_with(|| a.fact.id.cmp(&b.fact.id))
        });
        scored.truncate(usize::try_from(limit).unwrap_or(0));
        Ok(scored)
    }

    async fn supersede_fact(
        &self,
        user_id: Uuid,
        old_id: Uuid,
        new_id: Uuid,
    ) -> Result<(), MemoryError> {
        let _ = user_id;
        self.supersede(old_id, new_id);
        self.state.lock().unwrap().edges.push((new_id, old_id));
        Ok(())
    }

    async fn reinforce_fact(
        &self,
        user_id: Uuid,
        id: Uuid,
        importance: Decimal,
    ) -> Result<(), MemoryError> {
        let mut state = self.state.lock().unwrap();
        if let Some(fact) = state
            .facts
            .iter_mut()
            .find(|fact| fact.id == id && fact.user_id == user_id)
        {
            fact.importance = importance;
        }
        Ok(())
    }

    async fn recent_fact_ids(
        &self,
        user_id: Uuid,
        since: DateTime<Utc>,
    ) -> Result<Vec<Uuid>, MemoryError> {
        let state = self.state.lock().unwrap();
        let mut ids: Vec<(DateTime<Utc>, Uuid)> = state
            .facts
            .iter()
            .filter(|fact| fact.user_id == user_id && fact.created_at >= since)
            .map(|fact| (fact.created_at, fact.id))
            .collect();
        ids.sort();
        Ok(ids.into_iter().map(|(_, id)| id).collect())
    }

    async fn users_with_recent_facts(
        &self,
        since: DateTime<Utc>,
    ) -> Result<Vec<Uuid>, MemoryError> {
        let state = self.state.lock().unwrap();
        let mut users: Vec<Uuid> = state
            .facts
            .iter()
            .filter(|fact| fact.created_at >= since)
            .map(|fact| fact.user_id)
            .collect();
        users.sort();
        users.dedup();
        Ok(users)
    }

    async fn transcript_days_before(
        &self,
        user_id: Uuid,
        cutoff: DateTime<Utc>,
    ) -> Result<Vec<EpisodeDraft>, MemoryError> {
        let _ = user_id;
        let state = self.state.lock().unwrap();
        Ok(state
            .transcript_days
            .iter()
            .filter(|draft| draft.period_start < cutoff)
            .cloned()
            .collect())
    }

    async fn insert_episode(
        &self,
        user_id: Uuid,
        draft: &EpisodeDraft,
        embedding: Option<Vec<f32>>,
    ) -> Result<(), MemoryError> {
        let _ = user_id;
        let mut state = self.state.lock().unwrap();
        state.episodes.push(draft.clone());
        state
            .transcript_days
            .retain(|existing| existing.period_start != draft.period_start);
        if let Some(vector) = embedding {
            state.inserted.push(vector);
        }
        Ok(())
    }
}

struct FakeSnapshots;

#[async_trait]
impl ModuleSnapshotReader for FakeSnapshots {
    async fn module_snapshot(&self, _user_id: Uuid) -> Result<String, MemoryError> {
        Ok("Active season: Build\nPillars: deen=ok".to_owned())
    }
}

struct FakeTurns;

#[async_trait]
impl RecentTurnsReader for FakeTurns {
    async fn recent_turns(
        &self,
        _user_id: Uuid,
        _limit: usize,
    ) -> Result<Vec<String>, MemoryError> {
        Ok(vec!["first turn".to_owned(), "second turn".to_owned()])
    }
}

fn service(embedder: Arc<FakeEmbedder>, repo: Arc<FakeRepo>) -> MemoryService {
    MemoryService::new(MemoryPorts {
        repo,
        embedder,
        snapshots: Arc::new(FakeSnapshots),
        turns: Arc::new(FakeTurns),
    })
}

fn command(text: &str) -> IngestFactCommand {
    IngestFactCommand {
        pillar_key: Some("deen".to_owned()),
        fact_text: text.to_owned(),
        importance: Some(Decimal::new(6, 1)),
        source_modality: SourceModality::Chat,
        source_device_id: None,
        participants: vec![" Ali ".to_owned(), "Ali".to_owned()],
        raw_media_purged_at: None,
        source_title: None,
        source_excerpt: None,
    }
}

#[tokio::test]
async fn ingest_validates_and_embeds() {
    let embedder = Arc::new(FakeEmbedder::new());
    let repo = Arc::new(FakeRepo::new());
    let service = service(Arc::clone(&embedder), Arc::clone(&repo));
    let user = Uuid::new_v4();
    let view = service
        .ingest_fact(user, command("Prefers morning work"))
        .await
        .unwrap();
    assert_eq!(view.fact.fact_text, "Prefers morning work");
    assert_eq!(view.fact.provenance.participants, vec!["Ali".to_owned()]);
    assert!(!view.pinned_in_core);

    let mut empty = command("   ");
    empty.fact_text = "  ".to_owned();
    assert!(matches!(
        service.ingest_fact(user, empty).await,
        Err(MemoryError::InvalidFact(_))
    ));
    let mut bad_importance = command("ok");
    bad_importance.importance = Some(Decimal::new(15, 1));
    assert!(matches!(
        service.ingest_fact(user, bad_importance).await,
        Err(MemoryError::InvalidImportance(_))
    ));
    embedder.fail.store(true, Ordering::SeqCst);
    assert!(matches!(
        service.ingest_fact(user, command("another")).await,
        Err(MemoryError::Embedder(_))
    ));
}

#[tokio::test]
async fn embedding_dimension_is_validated() {
    let embedder = Arc::new(FakeEmbedder::new().with("short vector", vec![1.0, 2.0, 3.0]));
    let repo = Arc::new(FakeRepo::new());
    let service = service(embedder, repo);
    assert!(matches!(
        service
            .ingest_fact(Uuid::new_v4(), command("short vector"))
            .await,
        Err(MemoryError::Embedder(_))
    ));
}

#[tokio::test]
async fn search_defaults_to_current_scope_and_forwards_filters() {
    let embedder = Arc::new(FakeEmbedder::new());
    let repo = Arc::new(FakeRepo::new());
    let service = service(Arc::clone(&embedder), Arc::clone(&repo));
    let user = Uuid::new_v4();
    let now = Utc::now();
    let old_id = repo.seed_fact(
        user,
        "old truth",
        Decimal::new(5, 1),
        unit(0),
        now - Duration::days(2),
    );
    let new_id = repo.seed_fact(
        user,
        "new truth",
        Decimal::new(7, 1),
        unit(0),
        now - Duration::days(1),
    );
    repo.seed_fact(
        Uuid::new_v4(),
        "other user's fact",
        Decimal::new(5, 1),
        unit(0),
        now,
    );
    repo.supersede(old_id, new_id);

    let current = service
        .search(user, &SearchMemoryQuery::default())
        .await
        .unwrap();
    assert_eq!(current.len(), 1);
    assert_eq!(current[0].fact.fact_text, "new truth");

    let historical = service
        .search(
            user,
            &SearchMemoryQuery {
                scope: Some(FactScope::Historical),
                ..SearchMemoryQuery::default()
            },
        )
        .await
        .unwrap();
    assert_eq!(historical.len(), 1);
    assert_eq!(historical[0].fact.fact_text, "old truth");
    assert_eq!(historical[0].fact.superseded_by, Some(new_id));

    let filtered = service
        .search(
            user,
            &SearchMemoryQuery {
                query: Some("morning".to_owned()),
                pillar_key: Some("deen".to_owned()),
                source_modality: Some(SourceModality::Chat),
                limit: Some(5),
                ..SearchMemoryQuery::default()
            },
        )
        .await
        .unwrap();
    assert_eq!(filtered.len(), 1);
    let other_pillar = service
        .search(
            user,
            &SearchMemoryQuery {
                pillar_key: Some("finance".to_owned()),
                ..SearchMemoryQuery::default()
            },
        )
        .await
        .unwrap();
    assert!(other_pillar.is_empty());
}

#[tokio::test]
async fn pin_and_unpin_manage_core_block_and_budget() {
    let embedder = Arc::new(FakeEmbedder::new());
    let repo = Arc::new(FakeRepo::new());
    let service = service(embedder, repo);
    let user = Uuid::new_v4();
    let first = service
        .ingest_fact(user, command("Loves Fajr deep work"))
        .await
        .unwrap();
    let pinned = service.pin_fact(user, first.fact.id).await.unwrap();
    assert!(pinned.pinned_in_core);
    // idempotent re-pin
    let again = service.pin_fact(user, first.fact.id).await.unwrap();
    assert!(again.pinned_in_core);
    let core = service.core_block(user).await.unwrap().unwrap();
    assert!(core
        .content_md
        .contains(&format!("[fact:{}]", first.fact.id)));
    assert_eq!(
        core.content_md
            .matches(&format!("[fact:{}]", first.fact.id))
            .count(),
        1
    );

    let unpinned = service.unpin_fact(user, first.fact.id).await.unwrap();
    assert!(!unpinned.pinned_in_core);
    let core = service.core_block(user).await.unwrap().unwrap();
    assert!(core.content_md.trim().is_empty());

    // a fact too large for the 800-token core block is rejected
    let huge = "word ".repeat(700);
    let big = service.ingest_fact(user, command(&huge)).await.unwrap();
    assert!(matches!(
        service.pin_fact(user, big.fact.id).await,
        Err(MemoryError::CoreBudgetExceeded { .. })
    ));
}

#[tokio::test]
async fn delete_and_edit_pinned_fact_keep_core_block_clean() {
    let embedder = Arc::new(FakeEmbedder::new());
    let repo = Arc::new(FakeRepo::new());
    let service = service(embedder, repo);
    let user = Uuid::new_v4();
    let fact = service
        .ingest_fact(user, command("Pinned truth text"))
        .await
        .unwrap();
    service.pin_fact(user, fact.fact.id).await.unwrap();
    let core = service.core_block(user).await.unwrap().unwrap();
    assert!(core.content_md.contains("Pinned truth text"));

    let edited = service
        .edit_fact(
            user,
            fact.fact.id,
            &EditFactCommand {
                fact_text: Some("Updated pinned truth".to_owned()),
                ..EditFactCommand::default()
            },
        )
        .await
        .unwrap()
        .unwrap();
    assert!(edited.pinned_in_core);
    let core = service.core_block(user).await.unwrap().unwrap();
    assert!(core.content_md.contains("Updated pinned truth"));
    assert!(!core.content_md.contains("Pinned truth text"));
    assert_eq!(
        core.token_count,
        i32::try_from(estimate_tokens(&core.content_md)).unwrap()
    );

    assert!(service.delete_fact(user, fact.fact.id).await.unwrap());
    let core = service.core_block(user).await.unwrap().unwrap();
    assert!(core.content_md.trim().is_empty());
    assert!(!core.content_md.contains("Updated pinned truth"));
    assert!(matches!(
        service.unpin_fact(user, fact.fact.id).await,
        Err(MemoryError::NotFound(_))
    ));

    let second = service
        .ingest_fact(user, command("Another pinned fact"))
        .await
        .unwrap();
    service.pin_fact(user, second.fact.id).await.unwrap();
    let huge = "expanded text ".repeat(240);
    let error = service
        .edit_fact(
            user,
            second.fact.id,
            &EditFactCommand {
                fact_text: Some(huge),
                ..EditFactCommand::default()
            },
        )
        .await;
    assert!(matches!(error, Err(MemoryError::CoreBudgetExceeded { .. })));
    let stored = service
        .get_fact(user, second.fact.id)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(stored.fact.fact_text, "Another pinned fact");
    let core = service.core_block(user).await.unwrap().unwrap();
    assert!(core.content_md.contains("Another pinned fact"));
}

#[tokio::test]
async fn pinned_multiline_fact_is_collapsed_and_cleaned() {
    let embedder = Arc::new(FakeEmbedder::new());
    let repo = Arc::new(FakeRepo::new());
    let service = service(embedder, repo);
    let user = Uuid::new_v4();
    let fact = service
        .ingest_fact(user, command("first line\nsecond line"))
        .await
        .unwrap();
    service.pin_fact(user, fact.fact.id).await.unwrap();
    let core = service.core_block(user).await.unwrap().unwrap();
    assert_eq!(core.content_md.lines().count(), 1);
    assert!(core.content_md.contains("first line second line"));
    assert!(!core.content_md.contains("\nsecond line"));

    service
        .edit_fact(
            user,
            fact.fact.id,
            &EditFactCommand {
                fact_text: Some("edited first\nedited second".to_owned()),
                ..EditFactCommand::default()
            },
        )
        .await
        .unwrap()
        .unwrap();
    let core = service.core_block(user).await.unwrap().unwrap();
    assert_eq!(core.content_md.lines().count(), 1);
    assert!(core.content_md.contains("edited first edited second"));
    assert!(!core.content_md.contains("first line"));

    assert!(service.delete_fact(user, fact.fact.id).await.unwrap());
    let core = service.core_block(user).await.unwrap().unwrap();
    assert!(core.content_md.trim().is_empty());
}

#[tokio::test]
async fn pinned_fact_is_removed_from_core_when_superseded() {
    let embedder = Arc::new(FakeEmbedder::new().with("newer duplicate truth", unit(0)));
    let repo = Arc::new(FakeRepo::new());
    let service = service(embedder, repo.clone());
    let user = Uuid::new_v4();
    let old = repo.seed_fact(
        user,
        "old pinned truth",
        Decimal::new(5, 1),
        unit(0),
        Utc::now() - Duration::days(20),
    );
    let pinned = service.pin_fact(user, old).await.unwrap();
    assert!(pinned.pinned_in_core);
    let core = service.core_block(user).await.unwrap().unwrap();
    assert!(core.content_md.contains("old pinned truth"));

    service
        .ingest_fact(user, command("newer duplicate truth"))
        .await
        .unwrap();
    let report = service.consolidate_once(user, Utc::now()).await.unwrap();
    assert_eq!(report.superseded, 1, "{report:?}");
    let row = repo.fact(old);
    assert!(row.valid_until.is_some());
    let core = service.core_block(user).await.unwrap().unwrap();
    assert!(!core.content_md.contains("old pinned truth"));
    assert!(!core.content_md.contains(&format!("[fact:{old}]")));
}

#[tokio::test]
async fn edit_and_delete_fact() {
    let embedder = Arc::new(FakeEmbedder::new());
    let repo = Arc::new(FakeRepo::new());
    let service = service(embedder, repo);
    let user = Uuid::new_v4();
    let fact = service.ingest_fact(user, command("initial")).await.unwrap();
    let edited = service
        .edit_fact(
            user,
            fact.fact.id,
            &EditFactCommand {
                fact_text: Some("edited truth".to_owned()),
                pillar_key: Some("finance".to_owned()),
                set_pillar: true,
                importance: Some(Decimal::new(9, 1)),
            },
        )
        .await
        .unwrap()
        .unwrap();
    assert_eq!(edited.fact.fact_text, "edited truth");
    assert_eq!(edited.fact.pillar_key.as_deref(), Some("finance"));
    assert_eq!(edited.fact.importance, Decimal::new(9, 1));
    assert!(service
        .edit_fact(Uuid::new_v4(), fact.fact.id, &EditFactCommand::default())
        .await
        .unwrap()
        .is_none());
    assert!(service.delete_fact(user, fact.fact.id).await.unwrap());
    assert!(!service.delete_fact(user, fact.fact.id).await.unwrap());
    assert!(service
        .get_fact(user, fact.fact.id)
        .await
        .unwrap()
        .is_none());
}

#[tokio::test]
async fn assemble_context_respects_budgets_and_merges_tiers() {
    let embedder = Arc::new(FakeEmbedder::new());
    let repo = Arc::new(FakeRepo::new());
    let service = service(embedder, repo);
    let user = Uuid::new_v4();
    let now = Utc::now();
    for i in 0..120 {
        let text = format!("fact {i} {}", "detail ".repeat(20));
        service.ingest_fact(user, command(&text)).await.unwrap();
    }
    let pinned = service
        .ingest_fact(user, command("Pinned persona line"))
        .await
        .unwrap();
    service.pin_fact(user, pinned.fact.id).await.unwrap();
    let context = service
        .assemble_context(user, Some("fact"), now)
        .await
        .unwrap();
    assert!(context.total_tokens <= 5_500);
    assert!(context.core.contains("Pinned persona line"));
    assert!(context.module_snapshot.contains("Active season: Build"));
    assert!(context.recent_turns.contains("first turn"));
    assert!(context.fact_tokens <= 2_000);
    let rendered = context.render();
    assert!(rendered.contains("## Core Persona Block"));
}

#[tokio::test]
async fn consolidate_two_fresh_near_duplicates_supersedes_older_with_newer() {
    let embedder = Arc::new(FakeEmbedder::new());
    let repo = Arc::new(FakeRepo::new());
    let service = service(embedder, repo.clone());
    let user = Uuid::new_v4();
    let now = ts(1_700_000_000);
    let older = repo.seed_fact(
        user,
        "shared fresh truth",
        Decimal::new(5, 1),
        unit(9),
        now - Duration::hours(1),
    );
    let newer = repo.seed_fact(
        user,
        "shared fresh truth updated",
        Decimal::new(6, 1),
        unit(9),
        now - Duration::minutes(1),
    );
    let report = service.consolidate_once(user, now).await.unwrap();
    assert_eq!(report.superseded, 1, "{report:?}");
    let old_fact = repo.fact(older);
    assert!(
        old_fact.valid_until.is_some(),
        "older duplicate is superseded"
    );
    assert_eq!(old_fact.superseded_by, Some(newer));
    let new_fact = repo.fact(newer);
    assert!(new_fact.is_current(), "newer truth must stay current");
    assert!(new_fact.superseded_by.is_none());
}

#[tokio::test]
async fn consolidate_executes_all_four_arms_and_compresses_transcripts() {
    let embedder = Arc::new(
        FakeEmbedder::new()
            .with("candidate supersede", unit(0))
            .with("candidate reinforce", similar_to(1, 2, 0.88))
            .with("candidate noop", similar_to(3, 4, 0.88))
            .with("candidate add", unit(5)),
    );
    let repo = Arc::new(FakeRepo::new());
    let service = service(Arc::clone(&embedder), Arc::clone(&repo));
    let user = Uuid::new_v4();
    let now = ts(1_700_000_000);
    let old = now - Duration::days(20);
    let existing_a = repo.seed_fact(user, "existing a", Decimal::new(5, 1), unit(0), old);
    let existing_c = repo.seed_fact(user, "existing c", Decimal::new(4, 1), unit(1), old);
    let existing_e = repo.seed_fact(user, "existing e", Decimal::new(8, 1), unit(3), old);

    // Candidates are older than `now` so recent_fact_ids (since now - 7d) does
    // not select seeded facts, but candidates themselves use Utc::now() from
    // the fake insert; pass `now = Utc::now()` for the pass.
    let pass_now = Utc::now();
    for text in [
        "candidate supersede",
        "candidate reinforce",
        "candidate noop",
        "candidate add",
    ] {
        let fact = service.ingest_fact(user, command(text)).await.unwrap();
        let _ = fact;
    }
    {
        let mut state = repo.state.lock().unwrap();
        state.transcript_days.push(EpisodeDraft {
            period_start: pass_now - Duration::days(20),
            period_end: pass_now - Duration::days(19),
            summary_text: "Meeting summary day one".to_owned(),
            transcript_count: 2,
        });
    }
    let report = service.consolidate_once(user, pass_now).await.unwrap();
    assert_eq!(report.superseded, 1);
    assert_eq!(report.reinforced, 1);
    assert_eq!(report.noop, 1);
    assert_eq!(report.added, 1);
    assert_eq!(report.episodes_created, 1);

    let a = repo.fact(existing_a);
    assert!(a.valid_until.is_some());
    assert!(a.superseded_by.is_some());
    let c = repo.fact(existing_c);
    assert_eq!(c.importance, Decimal::new(45, 2));
    let e = repo.fact(existing_e);
    assert_eq!(e.importance, Decimal::new(8, 1));

    // second pass is idempotent for compression
    let second = service.consolidate_once(user, pass_now).await.unwrap();
    assert_eq!(second.episodes_created, 0);
    let users = service.users_for_consolidation(pass_now).await.unwrap();
    assert_eq!(users, vec![user]);
}
