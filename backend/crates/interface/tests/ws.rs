//! TASK-003 AC2 proof: two WebSocket clients under one `user_id` relay a
//! laser.sync envelope in under 200ms while a different `user_id` receives none.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{
    path::PathBuf,
    sync::Arc,
    time::{Duration, Instant},
};

use async_trait::async_trait;
use axum::{
    body::Body,
    http::{header, Method, Request, StatusCode},
    Router,
};
use futures_util::{SinkExt, StreamExt};
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_infrastructure::auth::{
    Argon2Hasher, Ed25519Issuer, PgAuthStore, RedisPairingStore, RedisRateLimiter,
};
use lifeos_interface::{router, AppState};
use serde_json::{json, Value};
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use tokio_tungstenite::tungstenite::client::IntoClientRequest;
use tokio_tungstenite::tungstenite::Message;
use tower::ServiceExt;

const PASSWORD: &str = "correct horse battery";

struct NoEmail;

#[async_trait]
impl EmailSender for NoEmail {
    async fn send_reset_code(&self, _email: &str, _code: &str) -> Result<(), AuthError> {
        Ok(())
    }
}

struct Fixture {
    app: Router,
    _pg: ContainerAsync<GenericImage>,
    _valkey: ContainerAsync<GenericImage>,
}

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

async fn connect_pg(url: &str) -> PgPool {
    for _ in 0..120 {
        if let Ok(pool) = PgPoolOptions::new().max_connections(4).connect(url).await {
            return pool;
        }
        tokio::time::sleep(Duration::from_millis(500)).await;
    }
    panic!("postgres never became ready");
}

async fn fixture() -> Fixture {
    let (pg, url) = start_pg().await;
    let pool = connect_pg(&url).await;
    let dir = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations");
    let mut files: Vec<PathBuf> = std::fs::read_dir(dir)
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
        if let Err(error) = sqlx::raw_sql(sqlx::AssertSqlSafe(sql)).execute(&pool).await {
            panic!("migration {} failed: {error}", path.display());
        }
    }
    let (valkey, valkey_url) = start_valkey().await;
    let redis = redis::Client::open(valkey_url).unwrap();
    let store: Arc<dyn AuthStore> = Arc::new(PgAuthStore::new(pool));
    let hasher: Arc<dyn CredentialsHasher> = Arc::new(Argon2Hasher::new("test-pepper"));
    let tokens: Arc<dyn TokenIssuer> = Arc::new(Ed25519Issuer::new([9u8; 32], "lifeos", 900));
    let limiter: Arc<dyn RateLimiter> = Arc::new(RedisRateLimiter::new(redis.clone()));
    let pairing: Arc<dyn PairingStore> = Arc::new(RedisPairingStore::new(redis));
    let service = AuthService::new(
        store,
        hasher,
        tokens,
        30 * 24 * 60 * 60,
        Arc::new(NoEmail),
        limiter,
        pairing,
    )
    .unwrap();
    Fixture {
        app: router(AppState::default().with_auth(Arc::new(service))),
        _pg: pg,
        _valkey: valkey,
    }
}

fn request(method: Method, uri: &str, body: Option<Value>) -> Request<Body> {
    let builder = Request::builder().method(method).uri(uri);
    match body {
        Some(body) => builder
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(body.to_string()))
            .unwrap(),
        None => builder.body(Body::empty()).unwrap(),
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
        serde_json::from_slice(&bytes).expect("non-empty bodies are JSON")
    };
    (status, body)
}

async fn register(app: &Router, email: &str) -> Value {
    let (status, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/register",
            Some(json!({"email": email, "password": PASSWORD})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "register: {body}");
    body
}

async fn login(app: &Router, email: &str) -> Value {
    let (status, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/login",
            Some(json!({"email": email, "password": PASSWORD})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "login: {body}");
    body
}

async fn connect_ws(
    addr: std::net::SocketAddr,
    token: &str,
) -> tokio_tungstenite::WebSocketStream<tokio_tungstenite::MaybeTlsStream<tokio::net::TcpStream>> {
    let mut request = format!("ws://{addr}/api/v1/ws")
        .into_client_request()
        .unwrap();
    request
        .headers_mut()
        .insert("authorization", format!("Bearer {token}").parse().unwrap());
    let (stream, _) = tokio_tungstenite::connect_async(request).await.unwrap();
    stream
}

#[tokio::test]
async fn ws_room_broadcast_is_user_scoped_and_under_200ms() {
    let h = fixture().await;
    let app = h.app.clone();

    // Same user, two sessions (iPhone + Mac); a second user for isolation.
    let first = register(&h.app, "ws-one@example.com").await;
    let second = login(&h.app, "ws-one@example.com").await;
    let foreign = register(&h.app, "ws-other@example.com").await;
    let peer_token = first["access_token"].as_str().unwrap().to_owned();
    let sender_token = second["access_token"].as_str().unwrap().to_owned();
    let foreign_token = foreign["access_token"].as_str().unwrap().to_owned();

    let listener = tokio::net::TcpListener::bind(("127.0.0.1", 0))
        .await
        .unwrap();
    let addr = listener.local_addr().unwrap();
    tokio::spawn(async move {
        axum::serve(listener, app).await.unwrap();
    });

    let mut peer = connect_ws(addr, &peer_token).await;
    let mut sender = connect_ws(addr, &sender_token).await;
    let mut other = connect_ws(addr, &foreign_token).await;

    // "one broadcasts a laser.sync event" — over the socket, inside its room.
    let started = Instant::now();
    sender
        .send(Message::Text(
            json!({"type": "laser.sync", "payload": {"remaining_secs": 42}})
                .to_string()
                .into(),
        ))
        .await
        .unwrap();

    let received = tokio::time::timeout(Duration::from_millis(200), peer.next())
        .await
        .expect("peer must receive the envelope within 200ms")
        .unwrap()
        .unwrap();
    let elapsed = started.elapsed();
    assert!(elapsed < Duration::from_millis(200), "took {elapsed:?}");
    let text = match received {
        Message::Text(text) => text.to_string(),
        other => panic!("expected a text envelope, got {other:?}"),
    };
    let envelope: serde_json::Value = serde_json::from_str(&text).unwrap();
    assert_eq!(envelope["type"], "laser.sync");
    assert_eq!(envelope["payload"]["remaining_secs"], 42);

    // A different user_id receives nothing.
    let foreign_message = tokio::time::timeout(Duration::from_millis(300), other.next()).await;
    assert!(
        foreign_message.is_err(),
        "a different user must not receive the envelope"
    );

    let _ = peer.close(None).await;
    let _ = sender.close(None).await;
    let _ = other.close(None).await;
}
