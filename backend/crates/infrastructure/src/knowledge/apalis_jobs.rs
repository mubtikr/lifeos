//! apalis Subscription Catalog Research worker (Doc 06 §2.1-6, Doc 03
//! §5.2-7): whenever a subscription is registered or detected, one job is
//! enqueued and an apalis worker (Redis/Valkey-backed with retries) runs the
//! catalog research and indexes included courses.

use std::sync::Arc;

use apalis::prelude::*;
use apalis_redis::RedisStorage;
use async_trait::async_trait;
use lifeos_application::knowledge::ports::CatalogResearchQueue;
use lifeos_application::knowledge::KnowledgeService;
use lifeos_domain::knowledge::KnowledgeError;
use serde::{Deserialize, Serialize};
use uuid::Uuid;

/// One catalog-research job for a single subscription.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SubscriptionCatalogResearchJob {
    /// Owner account id.
    pub user_id: Uuid,
    /// Subscription id.
    pub subscription_id: Uuid,
}

async fn handle_catalog_research(
    job: SubscriptionCatalogResearchJob,
    service: Data<Arc<KnowledgeService>>,
) -> Result<(), BoxDynError> {
    service
        .research_subscription_catalog(job.user_id, job.subscription_id)
        .await
        .map(|_| ())
        .map_err(|error| -> BoxDynError { Box::new(error) })
}

type CatalogStorage = RedisStorage<SubscriptionCatalogResearchJob>;

/// Valkey-backed queue adapter implementing the application port.
pub struct ApalisCatalogResearchQueue {
    storage: CatalogStorage,
}

impl ApalisCatalogResearchQueue {
    /// Wraps a connected storage handle.
    #[must_use]
    pub const fn new(storage: CatalogStorage) -> Self {
        Self { storage }
    }
}

#[async_trait]
impl CatalogResearchQueue for ApalisCatalogResearchQueue {
    async fn enqueue(&self, user_id: Uuid, subscription_id: Uuid) -> Result<(), KnowledgeError> {
        let mut storage = self.storage.clone();
        storage
            .push(SubscriptionCatalogResearchJob {
                user_id,
                subscription_id,
            })
            .await
            .map_err(KnowledgeError::store)
    }
}

/// The apalis worker handle.
pub struct CatalogRuntimeHandles {
    /// Worker processing catalog research jobs.
    pub worker: tokio::task::JoinHandle<()>,
}

impl CatalogRuntimeHandles {
    /// Stops the worker (used by tests and graceful shutdown).
    pub fn abort(&self) {
        self.worker.abort();
    }
}

/// Connects to Valkey, starts the catalog-research worker and returns both
/// the queue port for the service and the worker handle for shutdown/tests.
pub async fn spawn_knowledge_catalog_runtime(
    valkey_url: &str,
    service: Arc<KnowledgeService>,
    retry_attempts: u32,
) -> Result<(Arc<dyn CatalogResearchQueue>, CatalogRuntimeHandles), KnowledgeError> {
    let connection = apalis_redis::connect(valkey_url)
        .await
        .map_err(KnowledgeError::store)?;
    let redis_config = apalis_redis::Config::default()
        .queue("knowledge-catalog-research")
        .heartbeat_interval(std::time::Duration::from_secs(1));
    let storage: CatalogStorage = RedisStorage::new(connection).with_config(redis_config);
    let queue = Arc::new(ApalisCatalogResearchQueue::new(storage.clone()));
    let worker_service = service;
    let worker = tokio::spawn(async move {
        let worker = WorkerBuilder::new("knowledge-catalog-research")
            .backend(storage)
            .data(worker_service)
            .retry(RetryPolicy::retries(
                usize::try_from(retry_attempts).unwrap_or(usize::MAX),
            ))
            .build(handle_catalog_research);
        if let Err(error) = worker.run().await {
            tracing::error!(%error, "knowledge catalog research apalis worker stopped");
        }
    });
    Ok((queue, CatalogRuntimeHandles { worker }))
}

/// No-op queue used when Valkey-backed workers are unavailable at startup.
#[derive(Debug, Clone, Copy, Default)]
pub struct UnavailableCatalogResearchQueue;

#[async_trait]
impl CatalogResearchQueue for UnavailableCatalogResearchQueue {
    async fn enqueue(&self, _user_id: Uuid, _subscription_id: Uuid) -> Result<(), KnowledgeError> {
        Err(KnowledgeError::SearchUnavailable(
            "catalog research queue is not configured".to_owned(),
        ))
    }
}

/// Queue whose backing storage is attached after the apalis worker starts
/// (the worker needs the service, and the service holds the queue port).
pub struct DeferredCatalogResearchQueue {
    inner: std::sync::RwLock<Option<Arc<dyn CatalogResearchQueue>>>,
}

impl Default for DeferredCatalogResearchQueue {
    fn default() -> Self {
        Self {
            inner: std::sync::RwLock::new(None),
        }
    }
}

impl DeferredCatalogResearchQueue {
    /// Attaches the real queue once the Valkey worker is running.
    pub fn attach(&self, queue: Arc<dyn CatalogResearchQueue>) {
        let mut guard = self
            .inner
            .write()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        *guard = Some(queue);
    }
}

#[async_trait]
impl CatalogResearchQueue for DeferredCatalogResearchQueue {
    async fn enqueue(&self, user_id: Uuid, subscription_id: Uuid) -> Result<(), KnowledgeError> {
        let queue = {
            let guard = self
                .inner
                .read()
                .unwrap_or_else(std::sync::PoisonError::into_inner);
            guard.clone()
        };
        let Some(queue) = queue else {
            return Err(KnowledgeError::SearchUnavailable(
                "catalog research queue is not attached".to_owned(),
            ));
        };
        queue.enqueue(user_id, subscription_id).await
    }
}
