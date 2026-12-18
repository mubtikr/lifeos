//! Axum HTTP surface: health, auth and account routes with RFC 7807 envelopes (Doc 06 §2.2).

#![forbid(unsafe_code)]

pub mod account;
pub mod ai_orchestrator;
pub mod api_json;
pub mod assets;
pub mod auth;
pub mod calendar_supervisor;
pub mod connectors;
pub mod dashboard;
pub mod device;
pub mod finance;
pub mod health_habits;
pub mod identity;
pub mod knowledge;
pub mod mcp_hub;
pub mod memory;
pub mod openapi;
pub mod problem;
pub mod quick_captures;
pub mod sensory;
pub mod spiritual_relations;
pub mod time_focus;
pub mod today;
pub mod ws;

use std::sync::Arc;

use axum::{
    extract::State,
    http::{StatusCode, Uri},
    response::{IntoResponse, Response},
    routing::get,
    Json, Router,
};
use lifeos_application::account::AccountService;
use lifeos_application::ai_orchestrator::service::OrchestratorService;
use lifeos_application::assets::AssetsService;
use lifeos_application::auth::AuthService;
use lifeos_application::calendar_supervisor::CalendarSupervisorService;
use lifeos_application::connectors::calendar::CalendarService;
use lifeos_application::connectors::ConnectorService;
use lifeos_application::finance::service::FinanceService;
use lifeos_application::health_habits::{
    HabitService, HealthHabitsService, ReadinessService, RegimenService,
};
use lifeos_application::identity::IdentityService;
use lifeos_application::knowledge::KnowledgeService;
use lifeos_application::mcp_hub::McpHubService;
use lifeos_application::memory::service::MemoryService;
use lifeos_application::sensory::SensoryService;
use lifeos_application::spiritual_relations::SpiritualRelationsService;
use lifeos_application::time_focus::{LaserService, TelemetryService, TimeFocusService};
use lifeos_application::DependencyProbe;
use lifeos_domain::DependencyState;
use serde::Serialize;

pub use problem::ProblemDetails;

/// Shared runtime state: readiness probes plus the auth services.
#[derive(Clone, Default)]
pub struct AppState {
    database: Option<Arc<dyn DependencyProbe>>,
    valkey: Option<Arc<dyn DependencyProbe>>,
    account: Option<Arc<AccountService>>,
    assets: Option<Arc<AssetsService>>,
    ai_orchestrator: Option<Arc<OrchestratorService>>,
    auth: Option<Arc<AuthService>>,
    connectors: Option<Arc<ConnectorService>>,
    calendar: Option<Arc<CalendarService>>,
    calendar_supervisor: Option<Arc<CalendarSupervisorService>>,
    finance: Option<Arc<FinanceService>>,
    health_habits: Option<Arc<HealthHabitsService>>,
    habits: Option<Arc<HabitService>>,
    readiness: Option<Arc<ReadinessService>>,
    regimens: Option<Arc<RegimenService>>,
    identity: Option<Arc<IdentityService>>,
    knowledge: Option<Arc<KnowledgeService>>,
    mcp_hub: Option<Arc<McpHubService>>,
    memory: Option<Arc<MemoryService>>,
    sensory: Option<Arc<SensoryService>>,
    livekit: Option<Arc<lifeos_application::sensory::LiveKitConfig>>,
    spiritual_relations: Option<Arc<SpiritualRelationsService>>,
    time_focus: Option<Arc<TimeFocusService>>,
    telemetry: Option<Arc<TelemetryService>>,
    laser: Option<Arc<LaserService>>,
    hub: Arc<ws::WsHub>,
}

impl AppState {
    /// Builds state with the database and Valkey probes attached.
    #[must_use]
    pub fn new(database: Arc<dyn DependencyProbe>, valkey: Arc<dyn DependencyProbe>) -> Self {
        Self {
            database: Some(database),
            valkey: Some(valkey),
            account: None,
            assets: None,
            ai_orchestrator: None,
            auth: None,
            connectors: None,
            calendar: None,
            calendar_supervisor: None,
            finance: None,
            health_habits: None,
            habits: None,
            readiness: None,
            regimens: None,
            identity: None,
            knowledge: None,
            mcp_hub: None,
            memory: None,
            sensory: None,
            livekit: None,
            spiritual_relations: None,
            time_focus: None,
            telemetry: None,
            laser: None,
            hub: Arc::new(ws::WsHub::default()),
        }
    }

    /// Attaches the System 2 orchestrator service (TASK-404).
    #[must_use]
    pub fn with_ai_orchestrator(mut self, ai_orchestrator: Arc<OrchestratorService>) -> Self {
        self.ai_orchestrator = Some(ai_orchestrator);
        self
    }

    /// Returns the System 2 orchestrator service when configured.
    #[must_use]
    pub fn ai_orchestrator(&self) -> Option<&OrchestratorService> {
        self.ai_orchestrator.as_deref()
    }

    /// Attaches the T-API-01 account/settings/quick-capture/today service.
    #[must_use]
    pub fn with_account(mut self, account: Arc<AccountService>) -> Self {
        self.account = Some(account);
        self
    }

    /// Returns the T-API-01 account service when configured.
    #[must_use]
    pub fn account(&self) -> Option<&AccountService> {
        self.account.as_deref()
    }

    /// Attaches the tangible asset registry service (TASK-503A).
    #[must_use]
    pub fn with_assets(mut self, assets: Arc<AssetsService>) -> Self {
        self.assets = Some(assets);
        self
    }

    /// Returns the tangible asset registry service when configured.
    #[must_use]
    pub fn assets(&self) -> Option<&AssetsService> {
        self.assets.as_deref()
    }

    /// Shared handle to the System 2 service (for streaming responses that
    /// must outlive the handler future).
    #[must_use]
    pub fn ai_orchestrator_arc(&self) -> Option<Arc<OrchestratorService>> {
        self.ai_orchestrator.clone()
    }

    /// Attaches the auth services (register/login/refresh/logout/delete).
    #[must_use]
    pub fn with_auth(mut self, auth: Arc<AuthService>) -> Self {
        self.auth = Some(auth);
        self
    }

    /// Attaches the connector SDK services (TASK-205A).
    #[must_use]
    pub fn with_connectors(mut self, connectors: Arc<ConnectorService>) -> Self {
        self.connectors = Some(connectors);
        self
    }

    /// Attaches the two-way calendar sync service (TASK-205B).
    #[must_use]
    pub fn with_calendar(mut self, calendar: Arc<CalendarService>) -> Self {
        self.calendar = Some(calendar);
        self
    }

    /// Attaches the AI Calendar Supervisor service (TASK-501).
    #[must_use]
    pub fn with_calendar_supervisor(
        mut self,
        calendar_supervisor: Arc<CalendarSupervisorService>,
    ) -> Self {
        self.calendar_supervisor = Some(calendar_supervisor);
        self
    }

    /// Attaches the finance use-case services (TASK-203A).
    #[must_use]
    pub fn with_finance(mut self, finance: Arc<FinanceService>) -> Self {
        self.finance = Some(finance);
        self
    }

    /// Attaches the health/biometrics use-case services (TASK-301).
    #[must_use]
    pub fn with_health_habits(mut self, health_habits: Arc<HealthHabitsService>) -> Self {
        self.health_habits = Some(health_habits);
        self
    }

    /// Attaches the Gradual Habit Engine use-case service (TASK-303A).
    #[must_use]
    pub fn with_habits(mut self, habits: Arc<HabitService>) -> Self {
        self.habits = Some(habits);
        self
    }

    /// Attaches the Daily Energy Readiness service (T-API-03).
    #[must_use]
    pub fn with_readiness(mut self, readiness: Arc<ReadinessService>) -> Self {
        self.readiness = Some(readiness);
        self
    }

    /// Attaches the smart medication/supplement/lab protocol service (TASK-304A).
    #[must_use]
    pub fn with_regimens(mut self, regimens: Arc<RegimenService>) -> Self {
        self.regimens = Some(regimens);
        self
    }

    /// Attaches the Module 1 identity use-case services (TASK-101).
    #[must_use]
    pub fn with_identity(mut self, identity: Arc<IdentityService>) -> Self {
        self.identity = Some(identity);
        self
    }

    /// Attaches the Module 5 knowledge use-case service (TASK-402A).
    #[must_use]
    pub fn with_knowledge(mut self, knowledge: Arc<KnowledgeService>) -> Self {
        self.knowledge = Some(knowledge);
        self
    }

    /// Attaches the Universal MCP Client Hub service (TASK-504A).
    #[must_use]
    pub fn with_mcp_hub(mut self, mcp_hub: Arc<McpHubService>) -> Self {
        self.mcp_hub = Some(mcp_hub);
        self
    }

    /// Returns the Universal MCP Client Hub service when configured.
    #[must_use]
    pub fn mcp_hub(&self) -> Option<&McpHubService> {
        self.mcp_hub.as_deref()
    }

    /// Attaches the Ambient Sensory Bus service (TASK-505A).
    #[must_use]
    pub fn with_sensory(mut self, sensory: Arc<SensoryService>) -> Self {
        self.sensory = Some(sensory);
        self
    }

    /// Returns the Ambient Sensory Bus service when configured.
    #[must_use]
    pub fn sensory(&self) -> Option<&SensoryService> {
        self.sensory.as_deref()
    }

    /// Shared handle for the WebSocket ingest task.
    #[must_use]
    pub fn sensory_arc(&self) -> Option<Arc<SensoryService>> {
        self.sensory.clone()
    }

    /// Attaches the self-hosted LiveKit token issuer (TASK-505A).
    #[must_use]
    pub fn with_livekit(
        mut self,
        livekit: Arc<lifeos_application::sensory::LiveKitConfig>,
    ) -> Self {
        self.livekit = Some(livekit);
        self
    }

    /// Returns the LiveKit configuration when enabled.
    #[must_use]
    pub fn livekit(&self) -> Option<&lifeos_application::sensory::LiveKitConfig> {
        self.livekit.as_deref()
    }

    /// Attaches the 3-tier AI memory engine service (TASK-406).
    #[must_use]
    pub fn with_memory(mut self, memory: Arc<MemoryService>) -> Self {
        self.memory = Some(memory);
        self
    }

    /// Attaches the Module 6 spiritual/relations use-case service (TASK-401).
    #[must_use]
    pub fn with_spiritual_relations(
        mut self,
        spiritual_relations: Arc<SpiritualRelationsService>,
    ) -> Self {
        self.spiritual_relations = Some(spiritual_relations);
        self
    }

    /// Attaches the Module 2 time/focus use-case services (TASK-103A).
    #[must_use]
    pub fn with_time_focus(mut self, time_focus: Arc<TimeFocusService>) -> Self {
        self.time_focus = Some(time_focus);
        self
    }

    /// Attaches the passive-telemetry service (TASK-106).
    #[must_use]
    pub fn with_telemetry(mut self, telemetry: Arc<TelemetryService>) -> Self {
        self.telemetry = Some(telemetry);
        self
    }

    /// Attaches the Laser Mode service (TASK-106).
    #[must_use]
    pub fn with_laser(mut self, laser: Arc<LaserService>) -> Self {
        self.laser = Some(laser);
        self
    }

    /// Reuses a shared WebSocket room hub so the laser sync publisher and the
    /// `/api/v1/ws` handler fan out through the same registry (TASK-107).
    #[must_use]
    pub fn with_hub(mut self, hub: Arc<ws::WsHub>) -> Self {
        self.hub = hub;
        self
    }

    /// Returns the auth services when this instance is configured for them.
    #[must_use]
    pub fn auth(&self) -> Option<&AuthService> {
        self.auth.as_deref()
    }

    /// Returns the connector SDK services when configured.
    #[must_use]
    pub fn connectors(&self) -> Option<&ConnectorService> {
        self.connectors.as_deref()
    }

    /// Returns the calendar sync service when configured.
    #[must_use]
    pub fn calendar(&self) -> Option<&CalendarService> {
        self.calendar.as_deref()
    }

    /// Returns the AI Calendar Supervisor service when configured.
    #[must_use]
    pub fn calendar_supervisor(&self) -> Option<&CalendarSupervisorService> {
        self.calendar_supervisor.as_deref()
    }

    /// Returns the finance services when this instance is configured for them.
    #[must_use]
    pub fn finance(&self) -> Option<&FinanceService> {
        self.finance.as_deref()
    }

    /// Returns the health/biometrics services when configured.
    #[must_use]
    pub fn health_habits(&self) -> Option<&HealthHabitsService> {
        self.health_habits.as_deref()
    }

    /// Returns the Gradual Habit Engine service when configured.
    #[must_use]
    pub fn habits(&self) -> Option<&HabitService> {
        self.habits.as_deref()
    }

    /// Returns the Daily Energy Readiness service when configured.
    #[must_use]
    pub fn readiness(&self) -> Option<&ReadinessService> {
        self.readiness.as_deref()
    }

    /// Returns the medication/supplement/lab protocol service when configured.
    #[must_use]
    pub fn regimens(&self) -> Option<&RegimenService> {
        self.regimens.as_deref()
    }

    /// Returns the Module 1 identity services when configured.
    #[must_use]
    pub fn identity(&self) -> Option<&IdentityService> {
        self.identity.as_deref()
    }

    /// Returns the Module 5 knowledge service when configured.
    #[must_use]
    pub fn knowledge(&self) -> Option<&KnowledgeService> {
        self.knowledge.as_deref()
    }

    /// Returns the AI memory engine service when configured.
    #[must_use]
    pub fn memory(&self) -> Option<&MemoryService> {
        self.memory.as_deref()
    }

    /// Returns the Module 6 spiritual/relations service when configured.
    #[must_use]
    pub fn spiritual_relations(&self) -> Option<&SpiritualRelationsService> {
        self.spiritual_relations.as_deref()
    }

    /// Returns the Module 2 time/focus services when configured.
    #[must_use]
    pub fn time_focus(&self) -> Option<&TimeFocusService> {
        self.time_focus.as_deref()
    }

    /// Returns the passive-telemetry service when configured.
    #[must_use]
    pub fn telemetry(&self) -> Option<&TelemetryService> {
        self.telemetry.as_deref()
    }

    /// Returns the Laser Mode service when configured.
    #[must_use]
    pub fn laser(&self) -> Option<&LaserService> {
        self.laser.as_deref()
    }

    /// Returns the WebSocket room hub.
    #[must_use]
    pub fn hub(&self) -> &ws::WsHub {
        &self.hub
    }

    /// Shares the hub with an upgraded socket task.
    #[must_use]
    pub fn hub_arc(&self) -> Arc<ws::WsHub> {
        Arc::clone(&self.hub)
    }
}

#[derive(Serialize)]
struct HealthBody {
    database: &'static str,
    valkey: &'static str,
}

/// Builds the application router.
pub fn router(state: AppState) -> Router {
    let api = auth::auth_routes()
        .merge(ai_orchestrator::ai_routes())
        .merge(assets::routes::asset_routes())
        .merge(calendar_supervisor::supervisor_routes())
        .merge(account::routes())
        .merge(today::routes())
        .merge(quick_captures::routes())
        .merge(connectors::connectors_routes())
        .merge(connectors::calendar::calendar_routes())
        .merge(dashboard::dashboard_routes())
        .merge(device::routes())
        .merge(finance::finance_routes())
        .merge(health_habits::health_habits_routes())
        .merge(identity::identity_routes())
        .merge(knowledge::knowledge_routes())
        .merge(mcp_hub::routes::mcp_routes())
        .merge(memory::memory_routes())
        .merge(sensory::routes::sensory_routes())
        .merge(spiritual_relations::spiritual_relations_routes())
        .merge(time_focus::time_focus_routes())
        .merge(time_focus::telemetry_routes())
        .merge(time_focus::laser_routes())
        .merge(ws::routes());
    Router::new()
        .route("/api/v1/openapi.json", get(openapi_document))
        .route("/health/live", get(live))
        .route("/health/ready", get(ready))
        .nest("/api/v1", api)
        .fallback(not_found)
        .method_not_allowed_fallback(method_not_allowed)
        .layer(tower_http::trace::TraceLayer::new_for_http())
        .with_state(state)
}

/// Serves the OpenAPI 3.1 contract (Doc 07 §3.1).
async fn openapi_document() -> Json<utoipa::openapi::OpenApi> {
    Json(openapi::ApiDoc::document())
}

/// Unknown path: RFC 7807 instead of an empty 404 body.
async fn not_found(uri: Uri) -> Response {
    ProblemDetails::new(
        StatusCode::NOT_FOUND,
        "Not Found",
        "no such endpoint",
        uri.path().to_owned(),
        "not_found",
    )
    .into_response()
}

/// Wrong method on a known path: RFC 7807 instead of an empty 405 body.
async fn method_not_allowed(uri: Uri) -> Response {
    ProblemDetails::new(
        StatusCode::METHOD_NOT_ALLOWED,
        "Method Not Allowed",
        "the method is not allowed for this endpoint",
        uri.path().to_owned(),
        "method_not_allowed",
    )
    .into_response()
}

/// Liveness: the process is up; no dependency is touched.
async fn live() -> StatusCode {
    StatusCode::OK
}

/// Readiness: 200 only when PostgreSQL and Valkey both answer.
async fn ready(State(state): State<AppState>, uri: Uri) -> Response {
    let (database, valkey) = match (&state.database, &state.valkey) {
        (Some(database), Some(valkey)) => tokio::join!(database.check(), valkey.check()),
        _ => (DependencyState::Unavailable, DependencyState::Unavailable),
    };
    if database == DependencyState::Ready && valkey == DependencyState::Ready {
        return Json(HealthBody {
            database: database.as_str(),
            valkey: valkey.as_str(),
        })
        .into_response();
    }
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "A required dependency did not answer the readiness probe",
        uri.path().to_owned(),
        "dependency_unavailable",
    )
    .into_response()
}
