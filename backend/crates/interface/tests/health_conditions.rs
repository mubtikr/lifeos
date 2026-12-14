//! TASK-301 acceptance proof AC2 plus the conditions CRUD and tenancy edges:
//! an active knee injury yields structured `no_high_impact_running` rules for
//! System 2 (Doc 03 §3.2-5).
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{path::PathBuf, sync::Arc, time::Duration};

use async_trait::async_trait;
use axum::{
    body::Body,
    http::{header, Method, Request, StatusCode},
    Router,
};
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::health_habits::ports::{HealthEvent, HealthEventPublisher};
use lifeos_application::health_habits::HealthHabitsService;
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::health_habits::{
    PgBiometricSampleRepository, PgHealthConditionRepository,
};
use lifeos_interface::{router, AppState};
use serde_json::{json, Value};
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use tower::ServiceExt;
use uuid::Uuid;

const PASSWORD: &str = "correct horse battery";
const TEST_SEED: [u8; 32] = [9u8; 32];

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
        if let Ok(pool) = PgPoolOptions::new().max_connections(4).connect(url).await {
            return pool;
        }
        tokio::time::sleep(Duration::from_millis(500)).await;
    }
    panic!("postgres never became ready");
}

async fn apply_up_migrations(pool: &PgPool) {
    let mut files: Vec<PathBuf> =
        std::fs::read_dir(PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations"))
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

fn auth_service(pool: &PgPool) -> Arc<AuthService> {
    let store: Arc<dyn AuthStore> = Arc::new(PgAuthStore::new(pool.clone()));
    let hasher: Arc<dyn CredentialsHasher> = Arc::new(Argon2Hasher::new("test-pepper"));
    let tokens: Arc<dyn TokenIssuer> = Arc::new(Ed25519Issuer::new(TEST_SEED, "lifeos", 900));
    Arc::new(
        AuthService::new(
            store,
            hasher,
            tokens,
            30 * 24 * 60 * 60,
            Arc::new(NoEmail),
            Arc::new(AllowAll),
            Arc::new(NoPairing),
        )
        .unwrap(),
    )
}

struct NoopPublisher;

#[async_trait]
impl HealthEventPublisher for NoopPublisher {
    async fn publish(&self, _user_id: Uuid, _event: HealthEvent) {}
}

fn app(pool: &PgPool) -> Router {
    let health = HealthHabitsService::new(
        Arc::new(PgBiometricSampleRepository::new(pool.clone())),
        Arc::new(PgHealthConditionRepository::new(pool.clone())),
        Arc::new(NoopPublisher),
    );
    router(
        AppState::default()
            .with_auth(auth_service(pool))
            .with_health_habits(Arc::new(health)),
    )
}

struct NoEmail;

#[async_trait]
impl EmailSender for NoEmail {
    async fn send_reset_code(&self, _email: &str, _code: &str) -> Result<(), AuthError> {
        Ok(())
    }
}

struct AllowAll;

#[async_trait]
impl RateLimiter for AllowAll {
    async fn allow(&self, _key: &str, _max: u32, _window_secs: u64) -> Result<bool, AuthError> {
        Ok(true)
    }
}

struct NoPairing;

#[async_trait]
impl PairingStore for NoPairing {
    async fn put_session(
        &self,
        _session: &lifeos_application::auth::PairingSession,
        _code_hash: &str,
        _ttl_secs: u64,
    ) -> Result<bool, AuthError> {
        Ok(true)
    }

    async fn find_session(
        &self,
        _session_id: uuid::Uuid,
    ) -> Result<Option<lifeos_application::auth::PairingSession>, AuthError> {
        Ok(None)
    }

    async fn take_code(&self, _code_hash: &str) -> Result<Option<uuid::Uuid>, AuthError> {
        Ok(None)
    }

    async fn delete_session(&self, _session_id: uuid::Uuid) -> Result<(), AuthError> {
        Ok(())
    }
}

async fn send(app: &Router, request: Request<Body>) -> (StatusCode, Value) {
    let response = app.clone().oneshot(request).await.unwrap();
    let status = response.status();
    let bytes = axum::body::to_bytes(response.into_body(), usize::MAX)
        .await
        .unwrap();
    let body = if bytes.is_empty() {
        Value::Null
    } else {
        serde_json::from_slice(&bytes).expect("every non-empty response body must be JSON")
    };
    (status, body)
}

async fn register(app: &Router, email: &str) -> String {
    let (status, body) = send(
        app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/auth/register")
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(
                json!({"email": email, "password": PASSWORD, "display_name": "Test"}).to_string(),
            ))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "register: {body}");
    body["access_token"].as_str().unwrap().to_owned()
}

fn json_request(method: Method, uri: &str, token: &str, body: Option<Value>) -> Request<Body> {
    let builder = Request::builder()
        .method(method)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .header(header::CONTENT_TYPE, "application/json");
    match body {
        Some(body) => builder.body(Body::from(body.to_string())).unwrap(),
        None => builder.body(Body::empty()).unwrap(),
    }
}

async fn create_knee_condition(app: &Router, token: &str) -> Value {
    let (status, body) = send(
        app,
        json_request(
            Method::POST,
            "/api/v1/health/conditions",
            token,
            Some(json!({
                "condition_name": "Patellofemoral knee syndrome",
                "category": "musculoskeletal",
                "severity": "active",
                "safety_constraints": ["no_high_impact_running"],
                "active": true
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "create condition: {body}");
    body
}

/// AC2: an active knee-injury record yields the structured contraindication
/// System 2 ranks suggestions against.
#[tokio::test]
async fn active_knee_injury_returns_structured_contraindications() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "knee@lifeos.local").await;

    let condition = create_knee_condition(&app, &token).await;
    assert_eq!(condition["condition_name"], "Patellofemoral knee syndrome");
    assert_eq!(condition["safety_constraints"][0], "no_high_impact_running");

    let (status, body) = send(
        &app,
        json_request(
            Method::GET,
            "/api/v1/health/conditions/contraindications",
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{body}");
    let rules = body
        .as_array()
        .expect("contraindications must be a JSON array");
    assert_eq!(rules.len(), 1);
    assert_eq!(rules[0]["key"], "no_high_impact_running");
    assert_eq!(rules[0]["condition_name"], "Patellofemoral knee syndrome");

    // Deactivating the injury clears the System 2 rule surface.
    let id = condition["id"].as_str().unwrap();
    let (status, body) = send(
        &app,
        json_request(
            Method::PATCH,
            &format!("/api/v1/health/conditions/{id}"),
            &token,
            Some(json!({"active": false})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{body}");
    assert_eq!(body["active"], false);

    let (status, body) = send(
        &app,
        json_request(
            Method::GET,
            "/api/v1/health/conditions/contraindications",
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert!(body.as_array().unwrap().is_empty(), "{body}");
}

#[tokio::test]
async fn conditions_crud_roundtrip_and_tenancy() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let owner = register(&app, "owner@lifeos.local").await;
    let other = register(&app, "other@lifeos.local").await;

    let condition = create_knee_condition(&app, &owner).await;
    let id = condition["id"].as_str().unwrap().to_owned();

    // List and read.
    let (status, body) = send(
        &app,
        json_request(Method::GET, "/api/v1/health/conditions", &owner, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(body.as_array().unwrap().len(), 1);

    let (status, body) = send(
        &app,
        json_request(
            Method::GET,
            &format!("/api/v1/health/conditions/{id}"),
            &owner,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{body}");
    assert_eq!(body["id"], id);

    // Partial update changes only what was sent.
    let (status, body) = send(
        &app,
        json_request(
            Method::PATCH,
            &format!("/api/v1/health/conditions/{id}"),
            &owner,
            Some(json!({"severity": "recovering", "safety_constraints": [
                "no_high_impact_running", "no_deep_squat_load"
            ]})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{body}");
    assert_eq!(body["severity"], "recovering");
    assert_eq!(body["condition_name"], "Patellofemoral knee syndrome");
    assert_eq!(body["safety_constraints"].as_array().unwrap().len(), 2);

    // Tenancy: the other user sees and can mutate nothing.
    let (status, body) = send(
        &app,
        json_request(Method::GET, "/api/v1/health/conditions", &other, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert!(body.as_array().unwrap().is_empty(), "{body}");

    let (status, body) = send(
        &app,
        json_request(
            Method::GET,
            &format!("/api/v1/health/conditions/{id}"),
            &other,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{body}");
    assert_eq!(body["code"], "not_found");

    let (status, body) = send(
        &app,
        json_request(
            Method::DELETE,
            &format!("/api/v1/health/conditions/{id}"),
            &other,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "cross-tenant delete: {body}");

    // Owner deletes it; a replay is a tenancy-safe 404.
    let (status, _) = send(
        &app,
        json_request(
            Method::DELETE,
            &format!("/api/v1/health/conditions/{id}"),
            &owner,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let (status, body) = send(
        &app,
        json_request(
            Method::DELETE,
            &format!("/api/v1/health/conditions/{id}"),
            &owner,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{body}");
}

#[tokio::test]
async fn create_condition_rejects_blank_rules_and_names() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "blank@lifeos.local").await;

    let (status, body) = send(
        &app,
        json_request(
            Method::POST,
            "/api/v1/health/conditions",
            &token,
            Some(json!({"condition_name": "   ", "safety_constraints": []})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(body["code"], "invalid_request");

    let (status, body) = send(
        &app,
        json_request(
            Method::POST,
            "/api/v1/health/conditions",
            &token,
            Some(json!({"condition_name": "Asthma", "safety_constraints": ["  "]})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(body["code"], "invalid_request");
}
