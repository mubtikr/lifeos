//! LifeOS backend entrypoint (Doc 06 §2): Axum server, graceful shutdown.

#![forbid(unsafe_code)]

use std::{net::SocketAddr, sync::Arc, time::Duration};

use lifeos_application::account::{AccountService, AccountStore};
use lifeos_application::assets::AssetsService;
use lifeos_application::auth::{
    AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter, TokenIssuer,
};
use lifeos_application::calendar_supervisor::{CalendarSupervisorPorts, CalendarSupervisorService};
use lifeos_application::connectors::calendar::{
    CalendarOAuth, CalendarPorts, CalendarProvider, CalendarRegistrationRepository, CalendarService,
};
use lifeos_application::connectors::{
    ConnectorClock, ConnectorPorts, ConnectorRateLimiter, ConnectorRegistrationRepository,
    ConnectorService, TokenVault,
};
use lifeos_application::finance::service::FinanceService;
use lifeos_application::health_habits::{
    HabitService, HealthHabitsService, ReadinessService, RegimenService,
};
use lifeos_application::identity::IdentityService;
use lifeos_application::knowledge::ports::{CatalogResearchQueue, SearchProvider};
use lifeos_application::knowledge::{KnowledgePorts, KnowledgeService};
use lifeos_application::mcp_hub::ports::{McpCredentialVault, ToolEmbedder, ToolIndexStore};
use lifeos_application::mcp_hub::{McpGoalScopedToolRouter, McpHubPorts, McpHubService};
use lifeos_application::memory::service::{MemoryPorts, MemoryService};
use lifeos_application::notifications::PushDispatcher;
use lifeos_application::sensory::ports::{
    RawAudioBuffer, SensoryClock, SensoryEventSink, SensoryStore,
};
use lifeos_application::sensory::{
    InMemoryRawAudioBuffer, LiveKitConfig, SensoryService, SystemSensoryClock,
};
use lifeos_application::spiritual_relations::SpiritualRelationsService;
use lifeos_application::time_focus::LaserSyncBroadcaster;
use lifeos_application::time_focus::{LaserService, TelemetryService, TimeFocusService};
use lifeos_infrastructure::account::PgAccountStore;
use lifeos_infrastructure::ai_orchestrator::{
    spawn_ai_orchestrator_runtime, LiteLlmClient, LiteLlmClientConfig, PgQuotaLedger,
    System2Settings,
};
use lifeos_infrastructure::assets::{
    CompositeMarketValuationProvider, PgAssetRepository, PgMaintenanceProposalSink,
};
use lifeos_infrastructure::auth::{
    Argon2Hasher, AuthSettings, Ed25519Issuer, EmailProvider, HttpEmailSender, LoggingEmailSender,
    PgAuthStore, RedisPairingStore, RedisRateLimiter,
};
use lifeos_infrastructure::calendar_supervisor::{
    CalendarSupervisorCalendarGateway, PgFocusCurveSource, PgSupervisorProposalRepository,
    PgSupervisorRulesRepository, SupervisorAwareToolRegistry, TracingSupervisorEventPublisher,
};
use lifeos_infrastructure::connectors::calendar::{
    GoogleCalendarConfig, GoogleCalendarDeps, GoogleCalendarProvider, GoogleOAuthConfig,
    HttpGoogleOAuth, PgCalendarConnectionRepository, PgCalendarOAuthStateStore,
    PgCalendarProposalRepository, PgCalendarRegistrationRepository,
};
use lifeos_infrastructure::connectors::vault::GOOGLE_CALENDAR_NAME_PREFIX;
use lifeos_infrastructure::connectors::{
    spawn_connector_sync_runtime, AesGcmVault, ClickUpAdapterFactory, ClickUpConfig,
    ClickUpWebhookCodec, ConnectorSettings, HttpClickUpDiscovery, HttpClickUpOAuth,
    InMemoryRateLimiter, PgConnectorRegistrationRepository, PgExternalTaskRepository, SystemClock,
    TracingConnectorEventPublisher, ValkeySyncCursorStore,
};
use lifeos_infrastructure::finance::{
    PgAccountRepository, PgBudgetRepository, PgCategoryRepository, PgRecurringScheduleRepository,
    PgShortcutEventRepository, PgTransactionRepository, TracingFinanceEventPublisher,
};
use lifeos_infrastructure::health_habits::{
    habit_scan_interval_from_env, regimen_scan_interval_from_env, spawn_habit_momentum_runtime,
    spawn_regimen_runtime, PgBiometricSampleRepository, PgDailyReadinessRepository,
    PgHabitLogRepository, PgHabitRepository, PgHealthConditionRepository, PgLabResultRepository,
    PgReadinessWindowRepository, PgRegimenComplianceRepository, PgRegimenLogRepository,
    PgRegimenRepository, TracingHealthEventPublisher,
};
use lifeos_infrastructure::identity::{PgIdentityStore, TracingIdentityEventPublisher};
use lifeos_infrastructure::knowledge::{
    build_search_provider, knowledge_audit_interval_from_env, spawn_knowledge_audit_runtime,
    spawn_knowledge_catalog_runtime, DeferredCatalogResearchQueue, HabitServiceHabitCreator,
    KnowledgeSettings, PgAcquisitionRepository, PgBudgetReader, PgFinanceLedgerReader,
    PgKnowledgeItemRepository, PgSeasonReader, PgSubscriptionRepository, PgUsageTelemetryReader,
    SearchRouter, TracingKnowledgeEventPublisher, UnavailablePrivateTaskCreator,
};
use lifeos_infrastructure::laya::{LayaClient, LayaClientConfig};
use lifeos_infrastructure::mcp_hub::{
    spawn_mcp_metric_poller, spawn_mcp_subscription_runtime, HttpOAuth21Client, LayaToolEmbedder,
    McpHubSettings, PgApprovalStore, PgGoalBindingStore, PgHabitVerifier, PgMcpCredentialVault,
    PgMcpEventPublisher, PgMcpServerStore, PgMetricStore, PgToolIndexStore, RmcpHttpTransport,
};
use lifeos_infrastructure::memory::{
    spawn_memory_consolidation_runtime, EmbedderClientConfig, EmbedderSettings, HttpEmbedder,
    MemorySettings, PgMemoryRepository, PgModuleSnapshotReader, PgRecentTurnsReader,
};
use lifeos_infrastructure::notifications::{A2PushDispatcher, LoggingPushDispatcher, PushConfig};
use lifeos_infrastructure::sensory::PgSensoryStore;
use lifeos_infrastructure::spiritual_relations::{
    spawn_spiritual_floor_runtime, spiritual_scan_interval_from_env, AesGcmNoteCipher,
    PgPrayerLogRepository, PgPrayerSettingsRepository, PgRelationshipInteractionRepository,
    PgRelationshipRepository, PgSleepSampleRepository, PgZakatProfileRepository,
    PgZakatSourceRepository, TracingSpiritualRelationsEventPublisher,
};
use lifeos_infrastructure::time_focus::{
    spawn_prayer_auto_pause_runtime, spawn_prayer_resume_runtime, PgTimeFocusStore,
    S3PhotoUploadSigner, SyncTimeFocusEventPublisher, TracingTimeFocusEventPublisher,
};
use lifeos_infrastructure::{PgProbe, ValkeyProbe};
use lifeos_interface::mcp_hub::ws_tunnel::{
    spawn_mac_manifest_listener, HubApprovalNotifier, HubMacStdioTunnel,
};
use lifeos_interface::sensory::HubSensoryEvents;
use lifeos_interface::time_focus::HubLaserSyncBroadcaster;
use lifeos_interface::ws::WsHub;
use lifeos_interface::{router, AppState};
use sqlx::postgres::PgPoolOptions;
use tokio::signal;
use tracing::info;

/// Local compose defaults (docker-compose.yml host ports).
const DEFAULT_DATABASE_URL: &str = "postgres://lifeos:lifeos@127.0.0.1:5432/lifeos";
/// Local compose default (Valkey is published on 6380 to avoid host 6379).
const DEFAULT_VALKEY_URL: &str = "redis://127.0.0.1:6380";

/// Embedded migrations: the distroless runtime image carries no shell or
/// psql, so schema bootstrap must happen in-process (idempotent — sqlx tracks
/// applied migrations in `_sqlx_migrations`). Spawned, not awaited: startup
/// must never block on PostgreSQL (the `/health/live` cold-start contract) —
/// the task retries with backoff until the database answers. `/health/ready`
/// keeps probing raw connectivity, so a failed migration surfaces as query
/// errors in the API, not as a readiness flap.
fn spawn_startup_migrations(pool: sqlx::PgPool) {
    tokio::spawn(async move {
        for attempt in 1u32..=30 {
            match sqlx::migrate!("./migrations").run(&pool).await {
                Ok(()) => {
                    info!("database migrations applied");
                    return;
                }
                Err(error) => {
                    tracing::warn!(
                        error = %error,
                        attempt,
                        "migration attempt failed — retrying with backoff"
                    );
                }
            }
            tokio::time::sleep(Duration::from_secs(3 * u64::from(attempt.min(10)))).await;
        }
        tracing::error!(
            "migrations did not apply after 30 attempts — schema queries will fail until they do"
        );
    });
}

#[tokio::main]
#[allow(clippy::too_many_lines)] // one linear bootstrap sequence
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    tracing_subscriber::fmt()
        .json()
        .with_env_filter(tracing_subscriber::EnvFilter::from_default_env())
        .init();
    lifeos_infrastructure::dependency_diagnostics::spawn_startup_diagnostics();

    // Clean-checkout AC1: `docker compose up -d` then `cargo run` must work
    // with no extra env. Production overrides both via deploy/lifeos.env.example.
    let database_url =
        std::env::var("DATABASE_URL").unwrap_or_else(|_| DEFAULT_DATABASE_URL.to_owned());
    let valkey_url = std::env::var("VALKEY_URL").unwrap_or_else(|_| DEFAULT_VALKEY_URL.to_owned());
    let port = port_from_env()?;

    // Lazy connect: the process must start (and answer /health/live) even
    // when PostgreSQL is still booting; /health/ready reports dependency state.
    let pool = PgPoolOptions::new()
        .max_connections(10)
        .acquire_timeout(Duration::from_secs(5))
        .connect_lazy(&database_url)?;
    spawn_startup_migrations(pool.clone());
    let redis_client = redis::Client::open(valkey_url.clone())?;
    let auth = build_auth_service(pool.clone(), AuthSettings::from_env()?, &redis_client)?;
    let account_store: Arc<dyn AccountStore> = Arc::new(PgAccountStore::new(pool.clone()));
    let account_auth_store: Arc<dyn AuthStore> = Arc::new(PgAuthStore::new(pool.clone()));
    let account = Arc::new(AccountService::new(account_store, account_auth_store));
    let connector_settings = ConnectorSettings::from_env()?;
    let vault_key = connector_settings.vault_key;
    let (connectors, connector_registrations) =
        build_connector_service(pool.clone(), &redis_client, &connector_settings);
    let (calendar, calendar_provider) = build_calendar_service(pool.clone(), &connector_settings);
    let calendar = Arc::new(calendar);
    let calendar_supervisor = Arc::new(build_calendar_supervisor_service(
        &pool,
        Arc::clone(&calendar),
        calendar_provider,
    ));
    let finance = build_finance_service(pool.clone());
    let assets = build_assets_service(pool.clone());
    let health_habits = build_health_habits_service(pool.clone());
    let habits = Arc::new(build_habit_service(pool.clone()));
    spawn_habit_momentum_runtime(Arc::clone(&habits), habit_scan_interval_from_env());
    let knowledge = build_knowledge(&pool, &habits, &valkey_url).await?;
    let memory = start_memory(&pool, &valkey_url).await?;
    let hub = Arc::new(WsHub::default());
    let mcp = build_mcp_hub(&pool, &valkey_url, vault_key, &hub).await?;
    let ai_orchestrator = start_ai_orchestrator(&pool, &valkey_url, mcp.registry.clone()).await?;
    start_laya_calibration(&pool, &valkey_url).await?;
    let regimens = Arc::new(build_regimen_service(pool.clone()));
    spawn_regimen_runtime(Arc::clone(&regimens), regimen_scan_interval_from_env());
    let identity = build_identity_service(pool.clone());
    let spiritual_relations = Arc::new(build_spiritual_relations_service(
        &pool,
        &connector_settings,
    ));
    spawn_spiritual_floor_runtime(
        Arc::clone(&spiritual_relations),
        spiritual_scan_interval_from_env(),
    );
    let time_focus_store = Arc::new(PgTimeFocusStore::new(pool.clone()));
    let time_focus = build_time_focus_service(time_focus_store.clone());
    let telemetry = Arc::new(TelemetryService::new(time_focus_store.clone()));
    let laser_events: Arc<dyn lifeos_application::time_focus::TimeFocusEventPublisher> = Arc::new(
        build_laser_sync_publisher(Arc::clone(&hub), Arc::clone(&time_focus_store)),
    );
    spawn_prayer_auto_pause_runtime(Arc::clone(&time_focus_store), Arc::clone(&laser_events));
    spawn_prayer_resume_runtime(Arc::clone(&time_focus_store), Arc::clone(&laser_events));
    let laser = Arc::new(build_laser_service(time_focus_store.clone(), laser_events));
    let sensory = Arc::new(build_sensory_service(pool.clone(), Arc::clone(&hub)));
    if let Err(error) = spawn_connector_sync_runtime(
        connector_settings,
        &valkey_url,
        Arc::clone(&connectors),
        connector_registrations,
    )
    .await
    {
        tracing::warn!(
            %error,
            "connector sync runtime unavailable; background delta sync disabled"
        );
    }
    let readiness = Arc::new(build_readiness_service(pool.clone()));
    let state = AppState::new(
        Arc::new(PgProbe::new(pool)),
        Arc::new(ValkeyProbe::new(redis_client)),
    )
    .with_hub(hub)
    .with_account(account)
    .with_auth(Arc::new(auth))
    .with_connectors(connectors)
    .with_calendar(Arc::clone(&calendar))
    .with_calendar_supervisor(calendar_supervisor)
    .with_finance(Arc::new(finance))
    .with_assets(Arc::new(assets))
    .with_health_habits(Arc::new(health_habits))
    .with_habits(habits)
    .with_readiness(readiness)
    .with_regimens(regimens)
    .with_identity(Arc::new(identity))
    .with_knowledge(knowledge)
    .with_mcp_hub(Arc::clone(&mcp.service))
    .with_memory(memory)
    .with_spiritual_relations(spiritual_relations)
    .with_time_focus(Arc::new(time_focus))
    .with_telemetry(telemetry)
    .with_laser(laser)
    .with_sensory(sensory);
    let state = match LiveKitConfig::from_env() {
        Some(config) => state.with_livekit(Arc::new(config)),
        None => state,
    };
    let state = match ai_orchestrator {
        Some(service) => state.with_ai_orchestrator(service),
        None => state,
    };

    let listener = tokio::net::TcpListener::bind(SocketAddr::from(([0, 0, 0, 0], port))).await?;
    info!(port, "lifeos backend listening");
    axum::serve(listener, router(state))
        .with_graceful_shutdown(shutdown_signal())
        .await?;
    Ok(())
}

/// Builds the auth use-case service from resolved [`AuthSettings`].
///
/// Production requires `LIFEOS_JWT_SECRET` + `ARGON2_PEPPER`; development
/// falls back to an ephemeral key and the documented development pepper.
fn build_auth_service(
    pool: sqlx::PgPool,
    settings: AuthSettings,
    redis_client: &redis::Client,
) -> Result<AuthService, lifeos_application::auth::AuthError> {
    let store: Arc<dyn AuthStore> = Arc::new(PgAuthStore::new(pool));
    let hasher: Arc<dyn CredentialsHasher> = Arc::new(Argon2Hasher::new(settings.pepper));
    let tokens: Arc<dyn TokenIssuer> = Arc::new(Ed25519Issuer::new(
        settings.seed,
        settings.issuer,
        settings.access_ttl_secs,
    ));
    let limiter: Arc<dyn RateLimiter> = Arc::new(RedisRateLimiter::new(redis_client.clone()));
    let pairing: Arc<dyn PairingStore> = Arc::new(RedisPairingStore::new(redis_client.clone()));
    AuthService::new(
        store,
        hasher,
        tokens,
        settings.refresh_ttl_secs,
        email_sender()?,
        limiter,
        pairing,
    )
}

/// Builds the TASK-205A connector SDK service: encrypted vault, SQLx repos,
/// per-workspace ClickUp adapters, the Valkey cursor store, and the
/// `task.synced` publisher, plus the registration repository for the apalis
/// sync scheduler.
fn build_connector_service(
    pool: sqlx::PgPool,
    redis_client: &redis::Client,
    settings: &ConnectorSettings,
) -> (
    Arc<ConnectorService>,
    Arc<dyn ConnectorRegistrationRepository>,
) {
    let vault: Arc<dyn TokenVault> = Arc::new(AesGcmVault::new(pool.clone(), settings.vault_key));
    let registrations: Arc<dyn ConnectorRegistrationRepository> =
        Arc::new(PgConnectorRegistrationRepository::new(pool.clone()));
    let clock: Arc<dyn ConnectorClock> = Arc::new(SystemClock);
    let limiter: Arc<dyn ConnectorRateLimiter> =
        Arc::new(InMemoryRateLimiter::per_minute(settings.rate_limit_per_min));
    let clickup_config = ClickUpConfig::new(settings.clickup_base_url.clone());
    let adapters = ClickUpAdapterFactory::new(
        Arc::clone(&vault),
        limiter,
        Arc::clone(&clock),
        clickup_config.clone(),
    );
    let discovery = HttpClickUpDiscovery::new(&clickup_config);
    let oauth = HttpClickUpOAuth::new(
        clickup_config,
        settings.clickup_client_id.clone(),
        settings.clickup_client_secret.clone(),
        settings.clickup_oauth_authorize_url.clone(),
    );
    let service = Arc::new(ConnectorService::new(ConnectorPorts {
        registrations: Arc::clone(&registrations),
        vault,
        tasks: Arc::new(PgExternalTaskRepository::new(pool)),
        adapters: Arc::new(adapters),
        events: Arc::new(TracingConnectorEventPublisher),
        cursors: Arc::new(ValkeySyncCursorStore::new(redis_client.clone())),
        webhooks: Arc::new(ClickUpWebhookCodec),
        clock,
        discovery: Some(Arc::new(discovery)),
        oauth: Some(Arc::new(oauth)),
    }));
    (service, registrations)
}

/// Builds the TASK-205B two-way calendar service: Google OAuth2 client,
/// provider adapter (freebusy/events), the Google-scoped AES-256-GCM vault,
/// the `mcp_servers` registration repository and the `calendar_proposals`
/// repository. Missing `GOOGLE_OAUTH_CLIENT_ID/SECRET` only disables the
/// connect flow (authorize-url returns 400); status/busy stay available.
/// Reads an environment variable, treating missing or blank values as unset.
///
/// Coolify forwards every compose-referenced variable as an empty string when
/// it has no configured value, so blank must behave like absent.
fn env_non_empty(name: &str) -> Option<String> {
    std::env::var(name)
        .ok()
        .map(|value| value.trim().to_owned())
        .filter(|value| !value.is_empty())
}

/// Resolves the listening port (`PORT` env var, default 8080).
fn port_from_env() -> Result<u16, Box<dyn std::error::Error>> {
    match env_non_empty("PORT") {
        Some(value) => Ok(value.parse()?),
        None => Ok(8080),
    }
}

/// Builds the Laser Mode service with the shared time-focus sync store.
fn build_sensory_service(pool: sqlx::PgPool, hub: Arc<WsHub>) -> SensoryService {
    let store: Arc<dyn SensoryStore> = Arc::new(PgSensoryStore::new(pool));
    let audio: Arc<dyn RawAudioBuffer> = Arc::new(InMemoryRawAudioBuffer::new());
    let clock: Arc<dyn SensoryClock> = Arc::new(SystemSensoryClock);
    let events: Arc<dyn SensoryEventSink> = Arc::new(HubSensoryEvents::new(hub));
    SensoryService::new(store, audio, clock, events)
}

fn build_laser_service(
    store: Arc<PgTimeFocusStore>,
    events: Arc<dyn lifeos_application::time_focus::TimeFocusEventPublisher>,
) -> LaserService {
    LaserService::new(store.clone(), store.clone(), events).with_sync_store(store)
}

/// Builds the TASK-501 AI Calendar Supervisor over the shared calendar
/// gateway, identity/readiness/telemetry adapters and the event seam.
fn build_calendar_supervisor_service(
    pool: &sqlx::PgPool,
    calendar: Arc<CalendarService>,
    provider: Arc<dyn CalendarProvider>,
) -> CalendarSupervisorService {
    CalendarSupervisorService::new(CalendarSupervisorPorts {
        proposals: Arc::new(PgSupervisorProposalRepository::new(pool.clone())),
        calendar: Arc::new(CalendarSupervisorCalendarGateway::new(provider, calendar)),
        profile: Arc::new(PgIdentityStore::new(pool.clone())),
        readiness: Arc::new(PgDailyReadinessRepository::new(pool.clone())),
        sleep_windows: Arc::new(PgReadinessWindowRepository::new(pool.clone())),
        focus_curve: Arc::new(PgFocusCurveSource::new(pool.clone())),
        rules: Arc::new(PgSupervisorRulesRepository::new(pool.clone())),
        events: Arc::new(TracingSupervisorEventPublisher),
        clock: Arc::new(SystemClock),
    })
}

fn build_calendar_service(
    pool: sqlx::PgPool,
    settings: &ConnectorSettings,
) -> (CalendarService, Arc<dyn CalendarProvider>) {
    let clock: Arc<dyn ConnectorClock> = Arc::new(SystemClock);
    let oauth: Arc<dyn CalendarOAuth> = Arc::new(HttpGoogleOAuth::new(
        GoogleOAuthConfig::from_env(),
        Arc::clone(&clock),
    ));
    let registrations: Arc<dyn CalendarRegistrationRepository> =
        Arc::new(PgCalendarRegistrationRepository::new(pool.clone()));
    let vault: Arc<dyn TokenVault> = Arc::new(
        AesGcmVault::new(pool.clone(), settings.vault_key)
            .with_name_prefix(GOOGLE_CALENDAR_NAME_PREFIX),
    );
    let provider: Arc<dyn CalendarProvider> = Arc::new(GoogleCalendarProvider::new(
        GoogleCalendarConfig::from_env(),
        GoogleCalendarDeps {
            vault: Arc::clone(&vault),
            registrations: Arc::clone(&registrations),
            oauth: Arc::clone(&oauth),
            clock: Arc::clone(&clock),
        },
    ));
    let service = CalendarService::new(CalendarPorts {
        provider: Arc::clone(&provider),
        oauth,
        registrations,
        oauth_states: Arc::new(PgCalendarOAuthStateStore::new(pool.clone())),
        connections: Arc::new(PgCalendarConnectionRepository::new(pool.clone())),
        proposals: Arc::new(PgCalendarProposalRepository::new(pool)),
        vault,
        clock,
    });
    (service, provider)
}

/// Builds the TASK-503A tangible asset registry service with SQLx persistence,
/// calendar proposal sink and the env-configured Bright Data/Apify provider.
fn build_assets_service(pool: sqlx::PgPool) -> AssetsService {
    let provider = CompositeMarketValuationProvider::from_env();
    if !provider.is_configured() {
        tracing::info!(
            "market valuation provider not configured; set APIFY_TOKEN or BRIGHTDATA_MCP_URL"
        );
    }
    AssetsService::new(
        Arc::new(PgAssetRepository::new(pool.clone())),
        Arc::new(provider),
        Arc::new(PgMaintenanceProposalSink::new(pool)),
    )
}

/// Builds the TASK-203A finance service: SQLx repos, tracing event publisher
/// and the optional local Laya multilingual fallback.
fn build_finance_service(pool: sqlx::PgPool) -> FinanceService {
    let service = FinanceService::new(
        Arc::new(PgAccountRepository::new(pool.clone())),
        Arc::new(PgTransactionRepository::new(pool.clone())),
        Arc::new(PgRecurringScheduleRepository::new(pool.clone())),
        Arc::new(PgBudgetRepository::new(pool.clone())),
        Arc::new(PgCategoryRepository::new(pool.clone())),
        Arc::new(PgShortcutEventRepository::new(pool)),
        Arc::new(TracingFinanceEventPublisher),
    );
    let Some(base_url) = env_non_empty("LAYA_SERVICE_URL") else {
        tracing::info!("LAYA_SERVICE_URL not set; finance parser runs regex-only");
        return service;
    };
    let api_key = env_non_empty("LAYA_API_KEY").unwrap_or_default();
    let config = LayaClientConfig {
        base_url,
        api_key,
        timeout: lifeos_infrastructure::laya::client::LAYA_TIMEOUT,
        breaker: lifeos_infrastructure::laya::circuit_breaker::BreakerConfig::default(),
    };
    match LayaClient::new(config) {
        Ok(client) => service.with_laya(Arc::new(client)),
        Err(error) => {
            tracing::warn!(%error, "Laya client unavailable; regex-only finance parsing");
            service
        }
    }
}

/// Builds the TASK-301 health service: SQLx biometric/condition repositories
/// with the tracing `biometric.synced` publisher.
fn build_health_habits_service(pool: sqlx::PgPool) -> HealthHabitsService {
    HealthHabitsService::new(
        Arc::new(PgBiometricSampleRepository::new(pool.clone())),
        Arc::new(PgHealthConditionRepository::new(pool)),
        Arc::new(TracingHealthEventPublisher),
    )
}

/// Builds the Daily Energy Readiness service over the shared pool (T-API-03).
fn build_readiness_service(pool: sqlx::PgPool) -> ReadinessService {
    ReadinessService::new(
        Arc::new(PgReadinessWindowRepository::new(pool.clone())),
        Arc::new(PgRegimenComplianceRepository::new(pool.clone())),
        Arc::new(PgDailyReadinessRepository::new(pool)),
        Arc::new(TracingHealthEventPublisher),
    )
}

/// Builds the TASK-304A medication/supplement/lab protocol service: SQLx
/// regimen, regimen-log and lab-result repositories with the tracing
/// `regimen.*` publisher.
fn build_regimen_service(pool: sqlx::PgPool) -> RegimenService {
    RegimenService::new(
        Arc::new(PgRegimenRepository::new(pool.clone())),
        Arc::new(PgRegimenLogRepository::new(pool.clone())),
        Arc::new(PgLabResultRepository::new(pool)),
        Arc::new(TracingHealthEventPublisher),
    )
}

/// Builds the TASK-402A Module 5 service, attaches the apalis catalog
/// research worker (warn-and-continue when Valkey is unavailable) and spawns
/// the daily unused-renewal audit runtime.
async fn build_knowledge(
    pool: &sqlx::PgPool,
    habits: &Arc<HabitService>,
    valkey_url: &str,
) -> Result<Arc<KnowledgeService>, Box<dyn std::error::Error>> {
    let settings = KnowledgeSettings::from_env()?;
    let deferred_queue = Arc::new(DeferredCatalogResearchQueue::default());
    let knowledge_queue: Arc<dyn CatalogResearchQueue> = deferred_queue.clone();
    let knowledge = Arc::new(build_knowledge_service(
        pool.clone(),
        Arc::clone(habits),
        &settings,
        knowledge_queue,
    ));
    match spawn_knowledge_catalog_runtime(
        valkey_url,
        Arc::clone(&knowledge),
        settings.catalog_retry_attempts,
    )
    .await
    {
        Ok((queue, _handles)) => deferred_queue.attach(queue),
        Err(error) => {
            tracing::warn!(
                %error,
                "knowledge catalog research runtime unavailable; research stays manual"
            );
        }
    }
    spawn_knowledge_audit_runtime(Arc::clone(&knowledge), knowledge_audit_interval_from_env());
    Ok(knowledge)
}

/// Builds the TASK-402A Module 5 knowledge service: SQLx repos, telemetry /
/// budget / ledger / season readers, the Brave->SearXNG search chain, the
/// trace-only event publisher and the habit creator (the ClickUp task
/// exporter is the typed capability-unavailable adapter).
fn build_knowledge_service(
    pool: sqlx::PgPool,
    habits: Arc<HabitService>,
    settings: &KnowledgeSettings,
    research_queue: Arc<dyn CatalogResearchQueue>,
) -> KnowledgeService {
    let items = Arc::new(PgKnowledgeItemRepository::new(pool.clone()));
    let search: Arc<dyn SearchProvider> = match build_search_provider(settings) {
        Ok(provider) => provider,
        Err(error) => {
            tracing::warn!(%error, "knowledge search provider unavailable; Tier 3/4 disabled");
            Arc::new(SearchRouter::new(None, None))
        }
    };
    KnowledgeService::new(KnowledgePorts {
        items: items.clone(),
        experiments: items,
        subscriptions: Arc::new(PgSubscriptionRepository::new(pool.clone())),
        acquisitions: Arc::new(PgAcquisitionRepository::new(pool.clone())),
        seasons: Arc::new(PgSeasonReader::new(pool.clone())),
        ledger: Arc::new(PgFinanceLedgerReader::new(pool.clone())),
        telemetry: Arc::new(PgUsageTelemetryReader::new(pool.clone())),
        budgets: Arc::new(PgBudgetReader::new(pool.clone())),
        habits: Arc::new(HabitServiceHabitCreator::new(habits, pool)),
        tasks: Arc::new(UnavailablePrivateTaskCreator),
        search,
        events: Arc::new(TracingKnowledgeEventPublisher),
        research_queue,
    })
}

/// Builds the TASK-303A Gradual Habit Engine service: SQLx habit and
/// habit-log repositories with the tracing `habit.missed_consecutive` publisher.
fn build_habit_service(pool: sqlx::PgPool) -> HabitService {
    HabitService::new(
        Arc::new(PgHabitRepository::new(pool.clone())),
        Arc::new(PgHabitLogRepository::new(pool)),
        Arc::new(TracingHealthEventPublisher),
    )
}

/// Resend/Brevo when a key is configured, otherwise the logging dev sender.
fn email_sender() -> Result<Arc<dyn EmailSender>, lifeos_application::auth::AuthError> {
    let from = env_non_empty("EMAIL_FROM").unwrap_or_else(|| "no-reply@lifeos.app".to_owned());
    if let Some(key) = env_non_empty("RESEND_API_KEY") {
        return Ok(Arc::new(HttpEmailSender::new(
            EmailProvider::Resend,
            key,
            from,
        )?));
    }
    if let Some(key) = env_non_empty("BREVO_API_KEY") {
        return Ok(Arc::new(HttpEmailSender::new(
            EmailProvider::Brevo,
            key,
            from,
        )?));
    }
    if std::env::var("LIFEOS_ENV")
        .is_ok_and(|env| matches!(env.as_str(), "production" | "prod" | "staging"))
    {
        // Redeeming a reset code from logs would let anyone reset any account.
        return Err(lifeos_application::auth::AuthError::InvalidRequest(
            "RESEND_API_KEY or BREVO_API_KEY is required in production".to_owned(),
        ));
    }
    tracing::warn!("no RESEND_API_KEY/BREVO_API_KEY; using the development email sender");
    Ok(Arc::new(LoggingEmailSender))
}

/// Resolves on Ctrl+C or SIGTERM so in-flight requests drain cleanly.
async fn shutdown_signal() {
    let ctrl_c = async {
        let _ = signal::ctrl_c().await;
    };
    #[cfg(unix)]
    let terminate = async {
        if let Ok(mut stream) = signal::unix::signal(signal::unix::SignalKind::terminate()) {
            stream.recv().await;
        }
    };
    #[cfg(not(unix))]
    let terminate = std::future::pending::<()>();
    tokio::select! {
        () = ctrl_c => {},
        () = terminate => {},
    }
}

/// Builds the Module 2 time/focus service (TASK-103A) over the shared pool.
///
/// Photo uploads stay unavailable (503) until the `S3_*` keys are configured;
/// every other endpoint works without object storage.
fn build_time_focus_service(store: Arc<PgTimeFocusStore>) -> TimeFocusService {
    let service = TimeFocusService::new(store, Arc::new(TracingTimeFocusEventPublisher));
    match S3PhotoUploadSigner::from_env() {
        Ok(Some(signer)) => service.with_photo_signer(Arc::new(signer)),
        Ok(None) => {
            tracing::info!("S3_ENDPOINT not set; Memory Strip photo uploads are unavailable");
            service
        }
        Err(error) => {
            tracing::warn!(%error, "invalid S3 configuration; photo uploads are unavailable");
            service
        }
    }
}

/// Builds the TASK-107 cross-device Laser sync publisher: WS hub broadcast
/// plus APNs silent push (a2 when configured, logging fallback otherwise).
fn build_laser_sync_publisher(
    hub: Arc<WsHub>,
    store: Arc<PgTimeFocusStore>,
) -> SyncTimeFocusEventPublisher {
    let broadcaster: Arc<dyn LaserSyncBroadcaster> = Arc::new(HubLaserSyncBroadcaster::new(hub));
    let pushes: Arc<dyn PushDispatcher> = match PushConfig::from_env() {
        Ok(Some(config)) => match A2PushDispatcher::from_config(&config) {
            Ok(dispatcher) => Arc::new(dispatcher),
            Err(error) => {
                tracing::warn!(%error, "APNs setup failed; laser.sync pushes are logged only");
                Arc::new(LoggingPushDispatcher)
            }
        },
        Ok(None) => {
            tracing::info!("APNS_* not set; laser.sync silent pushes are logged only");
            Arc::new(LoggingPushDispatcher)
        }
        Err(error) => {
            tracing::warn!(%error, "invalid APNs config; laser.sync pushes are logged only");
            Arc::new(LoggingPushDispatcher)
        }
    };
    SyncTimeFocusEventPublisher::new(broadcaster, pushes, store)
}

/// Builds the TASK-401 Module 6 spiritual/relations service: SQLx repos, the
/// AES-256-GCM care-note cipher (same `vault_key` master key), the finance/
/// sleep read ports and the tracing `relationship.floor_dipped` publisher.
fn build_spiritual_relations_service(
    pool: &sqlx::PgPool,
    settings: &ConnectorSettings,
) -> SpiritualRelationsService {
    SpiritualRelationsService::new(
        Arc::new(PgPrayerLogRepository::new(pool.clone())),
        Arc::new(PgRelationshipRepository::new(pool.clone())),
        Arc::new(PgRelationshipInteractionRepository::new(pool.clone())),
        Arc::new(AesGcmNoteCipher::new(settings.vault_key)),
        Arc::new(PgZakatSourceRepository::new(pool.clone())),
        Arc::new(PgSleepSampleRepository::new(pool.clone())),
        Arc::new(TracingSpiritualRelationsEventPublisher),
    )
    .with_prayer_settings(Arc::new(PgPrayerSettingsRepository::new(pool.clone())))
    .with_zakat_profile(Arc::new(PgZakatProfileRepository::new(pool.clone())))
}

/// Builds the Module 1 identity service (TASK-101) over the shared pool.
fn build_identity_service(pool: sqlx::PgPool) -> IdentityService {
    IdentityService::new(
        Arc::new(PgIdentityStore::new(pool)),
        Arc::new(TracingIdentityEventPublisher),
    )
}

/// Builds the 3-tier memory service over the local embedding worker and PostgreSQL.
fn build_memory(
    pool: &sqlx::PgPool,
) -> Result<Arc<MemoryService>, lifeos_application::memory::MemoryError> {
    let settings = EmbedderSettings::from_env();
    let embedder = HttpEmbedder::new(EmbedderClientConfig {
        base_url: settings.base_url,
        api_key: settings.api_key,
        timeout: settings.timeout,
        breaker: settings.breaker,
    })?;
    Ok(Arc::new(MemoryService::new(MemoryPorts {
        repo: Arc::new(PgMemoryRepository::new(pool.clone())),
        embedder: Arc::new(embedder),
        snapshots: Arc::new(PgModuleSnapshotReader::new(pool.clone())),
        turns: Arc::new(PgRecentTurnsReader::new(pool.clone())),
    })))
}

/// Builds the System 2 orchestrator (LiteLLM ZDR gateway, Pg quota ledger,
/// MCP-cache tool registry) and spawns the off-peak weekly review runtime.
/// A missing `LITELLM_MASTER_KEY` only disables the gateway with a warning.
async fn start_ai_orchestrator(
    pool: &sqlx::PgPool,
    valkey_url: &str,
    mcp_registry: Arc<dyn lifeos_application::ai_orchestrator::ports::ToolRegistry>,
) -> Result<
    Option<Arc<lifeos_application::ai_orchestrator::OrchestratorService>>,
    Box<dyn std::error::Error>,
> {
    use lifeos_application::ai_orchestrator::ports::System2Gateway;
    use lifeos_application::ai_orchestrator::{OrchestratorPorts, OrchestratorService};

    let settings = System2Settings::from_env()?;
    let Some(master_key) = settings.litellm_master_key.clone() else {
        tracing::warn!("LITELLM_MASTER_KEY is not set; System 2 routes stay unavailable (503)");
        return Ok(None);
    };
    let config = LiteLlmClientConfig {
        base_url: settings.litellm_base_url.clone(),
        master_key,
        timeout: settings.timeout,
        breaker: lifeos_infrastructure::laya::circuit_breaker::BreakerConfig::default(),
    };
    let gateway: Arc<dyn System2Gateway> = Arc::new(LiteLlmClient::new(config)?);
    let ledger = Arc::new(PgQuotaLedger::new(pool.clone(), settings.caps));
    // TASK-504A: the Dynamic Goal-Scoped MCP Tool Router replaces the plain
    // SQL registry, wrapped by the TASK-501 supervisor tool decorator so
    // calendar-supervisor tools stay injected.
    let registry = Arc::new(SupervisorAwareToolRegistry::new(mcp_registry));
    let service = Arc::new(
        OrchestratorService::new(OrchestratorPorts {
            gateway,
            ledger,
            registry,
        })
        .with_coach_repository(Arc::new(
            lifeos_infrastructure::ai_orchestrator::PgCoachRepository::new(pool.clone()),
        ))
        .with_context_reader(Arc::new(
            lifeos_infrastructure::ai_orchestrator::PgCoachContextReader::new(pool.clone()),
        ))
        .with_card_enricher(Arc::new(
            lifeos_infrastructure::ai_orchestrator::PgCoachCardEnricher::new(pool.clone()),
        )),
    );
    if let Err(error) =
        spawn_ai_orchestrator_runtime(settings, valkey_url, Arc::clone(&service), pool.clone())
            .await
    {
        tracing::warn!(
            %error,
            "AI orchestrator runtime unavailable; off-peak weekly reviews disabled"
        );
    }
    Ok(Some(service))
}

/// Builds the TASK-504A Universal MCP Client Hub: encrypted credential vault,
/// rmcp Streamable HTTP transport, macOS stdio WS tunnel, SQLx repos, the
/// Valkey Streams event publisher and the dynamic goal-scoped tool router.
/// Spawns the metric poller, the opt-in subscription runtime and the mac
/// manifest listener (each warn-and-continue when Valkey is unavailable).
struct McpRuntime {
    service: Arc<McpHubService>,
    registry: Arc<dyn lifeos_application::ai_orchestrator::ports::ToolRegistry>,
}

async fn build_mcp_hub(
    pool: &sqlx::PgPool,
    valkey_url: &str,
    vault_key: [u8; 32],
    hub: &Arc<WsHub>,
) -> Result<McpRuntime, Box<dyn std::error::Error>> {
    let settings = McpHubSettings::from_env();
    let vault: Arc<dyn McpCredentialVault> =
        Arc::new(PgMcpCredentialVault::new(pool.clone(), vault_key));
    let embed_settings = EmbedderSettings::from_env();
    let embedder = Arc::new(HttpEmbedder::new(EmbedderClientConfig {
        base_url: embed_settings.base_url,
        api_key: embed_settings.api_key,
        timeout: embed_settings.timeout,
        breaker: embed_settings.breaker,
    })?);
    let tool_embedder: Arc<dyn ToolEmbedder> = Arc::new(LayaToolEmbedder::new(embedder));
    let rmcp_transport = Arc::new(RmcpHttpTransport::new(settings.clone(), Arc::clone(&vault)));
    let http_transport: Arc<dyn lifeos_application::mcp_hub::ports::McpTransport> =
        Arc::clone(&rmcp_transport) as Arc<dyn lifeos_application::mcp_hub::ports::McpTransport>;
    let tool_index: Arc<dyn ToolIndexStore> = Arc::new(PgToolIndexStore::new(pool.clone()));
    let registry: Arc<dyn lifeos_application::ai_orchestrator::ports::ToolRegistry> =
        Arc::new(McpGoalScopedToolRouter::new(
            Arc::clone(&tool_index),
            Arc::clone(&tool_embedder),
            settings.embed_top_k,
        ));
    let servers = Arc::new(PgMcpServerStore::new(pool.clone()));
    let mac_tunnel = Arc::new(HubMacStdioTunnel::new(Arc::clone(hub)));
    let service = Arc::new(McpHubService::new(McpHubPorts {
        servers: Arc::clone(&servers)
            as Arc<dyn lifeos_application::mcp_hub::ports::McpServerStore>,
        credentials: Arc::clone(&vault),
        http: Arc::clone(&http_transport),
        mac: mac_tunnel,
        embedder: Arc::clone(&tool_embedder),
        tools: tool_index,
        bindings: Arc::new(PgGoalBindingStore::new(pool.clone())),
        metrics: Arc::new(PgMetricStore::new(pool.clone())),
        approvals: Arc::new(PgApprovalStore::new(pool.clone())),
        events: Arc::new(PgMcpEventPublisher::new(
            valkey_url,
            lifeos_infrastructure::notifications::config::DEFAULT_STREAM_KEY,
        )),
        notifier: Arc::new(HubApprovalNotifier::new(Arc::clone(hub))),
        habits: Arc::new(PgHabitVerifier::new(pool.clone())),
        oauth: Arc::new(HttpOAuth21Client),
        config: settings.hub_config(),
    }));
    spawn_mac_manifest_listener(hub, Arc::clone(&service));
    if let Err(error) =
        spawn_mcp_metric_poller(settings.clone(), valkey_url, Arc::clone(&service)).await
    {
        tracing::warn!(
            %error,
            "MCP metric poller unavailable; scheduled goal polling disabled"
        );
    }
    let _subscription_manager = spawn_mcp_subscription_runtime(
        settings,
        Arc::clone(&service),
        servers,
        rmcp_transport,
        vault,
    );
    Ok(McpRuntime { service, registry })
}

/// Builds the weekly Laya CPU calibration runtime (TASK-405 AC1) and spawns
/// its apalis scheduler/worker. A missing `LAYA_SERVICE_URL` only disables the
/// weekly fine-tuning pass with a warning; the rest of the backend is
/// unaffected.
async fn start_laya_calibration(
    pool: &sqlx::PgPool,
    valkey_url: &str,
) -> Result<(), Box<dyn std::error::Error>> {
    use lifeos_application::laya::calibration::WeeklyCalibrationService;
    use lifeos_infrastructure::laya::{
        spawn_laya_calibration_runtime, LayaCalibrationSettings, PgCalibrationSampleStore,
    };

    let Some(base_url) = env_non_empty("LAYA_SERVICE_URL") else {
        tracing::info!("LAYA_SERVICE_URL not set; weekly Laya calibration disabled");
        return Ok(());
    };
    let api_key = env_non_empty("LAYA_API_KEY").unwrap_or_default();
    let config = LayaClientConfig {
        base_url,
        api_key,
        timeout: lifeos_infrastructure::laya::client::LAYA_TIMEOUT,
        breaker: lifeos_infrastructure::laya::circuit_breaker::BreakerConfig::default(),
    };
    let trainer = match LayaClient::new(config) {
        Ok(client) => client,
        Err(error) => {
            tracing::warn!(%error, "Laya client unavailable; weekly Laya calibration disabled");
            return Ok(());
        }
    };
    let service = Arc::new(WeeklyCalibrationService::new(
        PgCalibrationSampleStore::new(pool.clone()),
        trainer,
    ));
    let settings = LayaCalibrationSettings::from_env();
    if let Err(error) = spawn_laya_calibration_runtime(settings, valkey_url, service).await {
        tracing::warn!(
            %error,
            "Laya calibration runtime unavailable; weekly fine-tuning disabled"
        );
    }
    Ok(())
}

/// Builds the memory engine and spawns its nightly off-peak consolidation
/// runtime; a missing Valkey only disables the background pass with a warning.
async fn start_memory(
    pool: &sqlx::PgPool,
    valkey_url: &str,
) -> Result<Arc<MemoryService>, Box<dyn std::error::Error>> {
    let memory = build_memory(pool)?;
    if let Err(error) = spawn_memory_consolidation_runtime(
        MemorySettings::from_env()?,
        valkey_url,
        Arc::clone(&memory),
    )
    .await
    {
        tracing::warn!(
            %error,
            "memory consolidation runtime unavailable; nightly consolidation disabled"
        );
    }
    Ok(memory)
}
