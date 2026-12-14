//! TASK-010 realtime proof: the unpaired Mac opens the session-keyed pairing
//! WebSocket, the signed-in phone confirms, the Mac receives its token pair as
//! `pairing.completed` in under 2s, joins the account's user room, and remote
//! revocation kills its session and reaches it in realtime.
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
use futures_util::StreamExt;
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
const ATTESTATION: &str = "mac-attestation-secret-0123456789";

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

async fn pair_request(app: &Router, mac_name: &str) -> Value {
    let (status, started) = send(
        app,
        request(
            Method::POST,
            "/api/v1/devices/pair/request",
            Some(json!({
                "platform": "macos",
                "device_name": mac_name,
                "attestation_secret": ATTESTATION,
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "pair request: {started}");
    started
}

async fn connect_pair_ws(
    addr: std::net::SocketAddr,
    session_id: &str,
    secret: &str,
) -> Result<
    tokio_tungstenite::WebSocketStream<tokio_tungstenite::MaybeTlsStream<tokio::net::TcpStream>>,
    tokio_tungstenite::tungstenite::Error,
> {
    let mut request = format!("ws://{addr}/api/v1/ws/pair/{session_id}")
        .into_client_request()
        .unwrap();
    request
        .headers_mut()
        .insert("x-pairing-secret", secret.parse().unwrap());
    tokio_tungstenite::connect_async(request)
        .await
        .map(|(stream, _)| stream)
}

async fn connect_user_ws(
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

async fn read_json(
    socket: &mut tokio_tungstenite::WebSocketStream<
        tokio_tungstenite::MaybeTlsStream<tokio::net::TcpStream>,
    >,
    timeout: Duration,
) -> Value {
    let message = tokio::time::timeout(timeout, socket.next())
        .await
        .expect("envelope must arrive in time")
        .unwrap()
        .unwrap();
    match message {
        Message::Text(text) => serde_json::from_str(&text).unwrap(),
        other => panic!("expected a text envelope, got {other:?}"),
    }
}

#[tokio::test]
async fn phone_confirm_signs_the_mac_in_over_ws_and_revocation_reaches_it() {
    let h = fixture().await;
    let app = h.app.clone();

    let phone = register(&h.app, "pair-ws@example.com").await;
    let phone_token = phone["access_token"].as_str().unwrap().to_owned();

    let listener = tokio::net::TcpListener::bind(("127.0.0.1", 0))
        .await
        .unwrap();
    let addr = listener.local_addr().unwrap();
    let served = app.clone();
    tokio::spawn(async move {
        axum::serve(listener, served).await.unwrap();
    });

    let started = pair_request(&h.app, "MacBook Pro").await;
    let session_id = started["session_id"].as_str().unwrap().to_owned();
    let code = started["code"].as_str().unwrap().to_owned();

    // The socket must prove the attestation secret.
    let wrong = connect_pair_ws(addr, &session_id, "wrong-secret-0123456789abcdef").await;
    assert!(
        wrong.is_err(),
        "a wrong attestation secret must not connect"
    );

    let mut mac = connect_pair_ws(addr, &session_id, ATTESTATION)
        .await
        .unwrap();

    // Phone confirms (AC2/AC3): the token pair rides the open pairing channel.
    let confirmed_at = Instant::now();
    let (status, confirmed) = send(
        &h.app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/devices/pair/confirm")
            .header(header::AUTHORIZATION, format!("Bearer {phone_token}"))
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(
                json!({
                    "session_id": session_id,
                    "code": code,
                    "platform": "ios",
                    "device_name": "Hesham's iPhone",
                })
                .to_string(),
            ))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "confirm: {confirmed}");

    let envelope = read_json(&mut mac, Duration::from_millis(2000)).await;
    let elapsed = confirmed_at.elapsed();
    assert!(
        elapsed < Duration::from_millis(2000),
        "pairing.completed took {elapsed:?}"
    );
    assert_eq!(envelope["type"], "pairing.completed");
    let payload = &envelope["payload"];
    assert_eq!(payload["device_name"], "MacBook Pro");
    assert_eq!(payload["phone_device_name"], "Hesham's iPhone");
    assert_eq!(payload["device_id"], confirmed["device_id"]);
    assert_eq!(payload["token_type"], "Bearer");
    let mac_access = payload["access_token"].as_str().unwrap().to_owned();
    let mac_refresh = payload["refresh_token"].as_str().unwrap().to_owned();
    let mac_device = payload["device_id"].as_str().unwrap().to_owned();

    // The Mac is signed in: its refresh pair works.
    let (status, rotated) = send(
        &h.app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": mac_refresh})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "paired Mac can refresh: {rotated}");

    // Joined the live companion: a post-auth user-room socket receives
    // realtime revocation (Edit 1).
    let mut mac_room = connect_user_ws(addr, &mac_access).await;
    let (status, revoked) = send(
        &h.app,
        Request::builder()
            .method(Method::POST)
            .uri(format!("/api/v1/devices/{mac_device}/revoke"))
            .header(header::AUTHORIZATION, format!("Bearer {phone_token}"))
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "revoke: {revoked}");

    let revoked_envelope = read_json(&mut mac_room, Duration::from_millis(2000)).await;
    assert_eq!(revoked_envelope["type"], "device.revoked");
    assert_eq!(revoked_envelope["payload"]["device_id"], mac_device);

    // Server-side death: the Mac's rotated secret was revoked with its device.
    let rotated_refresh = rotated["refresh_token"].as_str().unwrap().to_owned();
    let (status, dead) = send(
        &h.app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": rotated_refresh})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "revoked session: {dead}");

    let _ = mac.close(None).await;
    let _ = mac_room.close(None).await;
}

#[tokio::test]
async fn confirm_before_socket_delivery_holds_tokens_for_late_attested_connect() {
    let h = fixture().await;
    let app = h.app.clone();
    let phone = register(&h.app, "pair-late@example.com").await;
    let phone_token = phone["access_token"].as_str().unwrap().to_owned();
    let started = pair_request(&h.app, "MacBook Pro").await;
    let session_id = started["session_id"].as_str().unwrap().to_owned();
    let code = started["code"].as_str().unwrap().to_owned();

    let listener = tokio::net::TcpListener::bind(("127.0.0.1", 0))
        .await
        .unwrap();
    let addr = listener.local_addr().unwrap();
    let served = app.clone();
    tokio::spawn(async move {
        axum::serve(listener, served).await.unwrap();
    });

    // Phone confirms before the Mac's pairing socket is subscribed.
    let (status, confirmed) = send(
        &h.app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/devices/pair/confirm")
            .header(header::AUTHORIZATION, format!("Bearer {phone_token}"))
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(
                json!({
                    "session_id": session_id,
                    "code": code,
                    "platform": "ios",
                    "device_name": "Hesham's iPhone",
                })
                .to_string(),
            ))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "confirm: {confirmed}");

    // A wrong attestation still cannot connect to the retained session.
    let wrong = connect_pair_ws(addr, &session_id, "wrong-secret-0123456789abcdef").await;
    assert!(wrong.is_err(), "wrong attestation must be rejected");

    // The late attested Mac collects the deferred token pair on subscribe.
    let mut mac = connect_pair_ws(addr, &session_id, ATTESTATION)
        .await
        .unwrap();
    let envelope = read_json(&mut mac, Duration::from_millis(2000)).await;
    assert_eq!(envelope["type"], "pairing.completed");
    assert_eq!(envelope["payload"]["device_name"], "MacBook Pro");
    assert_eq!(envelope["payload"]["device_id"], confirmed["device_id"]);
    let mac_refresh = envelope["payload"]["refresh_token"]
        .as_str()
        .unwrap()
        .to_owned();
    let (status, rotated) = send(
        &h.app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": mac_refresh})),
        ),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::OK,
        "late-delivered Mac can refresh: {rotated}"
    );
    let _ = mac.close(None).await;
}
