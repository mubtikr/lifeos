//! Axum HTTP surface: health routes and RFC 7807 envelopes (Doc 06 §2.2).

#![forbid(unsafe_code)]

pub mod problem;

use std::sync::Arc;

use axum::{
    extract::State,
    http::{StatusCode, Uri},
    response::{IntoResponse, Response},
    routing::get,
    Json, Router,
};
use lifeos_application::DependencyProbe;
use lifeos_domain::DependencyState;
use serde::Serialize;

pub use problem::ProblemDetails;

/// Shared router state: both readiness probes.
#[derive(Clone, Default)]
pub struct AppState {
    database: Option<Arc<dyn DependencyProbe>>,
    valkey: Option<Arc<dyn DependencyProbe>>,
}

impl AppState {
    /// Builds state with the database and Valkey probes attached.
    #[must_use]
    pub fn new(database: Arc<dyn DependencyProbe>, valkey: Arc<dyn DependencyProbe>) -> Self {
        Self {
            database: Some(database),
            valkey: Some(valkey),
        }
    }
}

#[derive(Serialize)]
struct HealthBody {
    database: &'static str,
    valkey: &'static str,
}

/// Builds the application router.
pub fn router(state: AppState) -> Router {
    Router::new()
        .route("/health/live", get(live))
        .route("/health/ready", get(ready))
        .layer(tower_http::trace::TraceLayer::new_for_http())
        .with_state(state)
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
