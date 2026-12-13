//! TASK-003 PR-A acceptance proofs: auth roundtrip, refresh rotation (AC1),
//! cascading account deletion with 401-after-delete (AC3), and the RFC 7807
//! guarantees of the HTTP edge.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

mod common;

use axum::{
    body::Body,
    http::{header, Method, Request, StatusCode},
};
use common::{
    assert_unauthorized_problem, bearer, count, harness_with_ttl, login, register, request, send,
    Harness,
};
use lifeos_application::auth::TokenIssuer;
use lifeos_infrastructure::auth::Ed25519Issuer;
use lifeos_interface::{router, AppState};
use serde_json::json;

#[tokio::test]
async fn register_login_logout_roundtrip() {
    let h = harness_with_ttl(900).await;
    let app = &h.app;

    let registered = register(app, "roundtrip@example.com").await;
    assert_eq!(registered["token_type"], "Bearer");
    assert_eq!(registered["expires_in"], 900);
    assert!(registered["access_token"]
        .as_str()
        .is_some_and(|t| !t.is_empty()));

    let (status, headers, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/login",
            Some(json!({"email": "roundtrip@example.com", "password": "wrong-password"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert!(headers.contains_key(header::WWW_AUTHENTICATE));
    assert_eq!(body["code"], "invalid_credentials");
    assert_eq!(body["instance"], "/api/v1/auth/login");

    let logged_in = login(app, "roundtrip@example.com").await;
    assert_eq!(logged_in["token_type"], "Bearer");
    assert_eq!(logged_in["expires_in"], 900);
    let refresh = logged_in["refresh_token"].as_str().unwrap().to_owned();

    for _ in 0..2 {
        let (status, _, _) = send(
            app,
            request(
                Method::POST,
                "/api/v1/auth/logout",
                Some(json!({"refresh_token": refresh})),
            ),
        )
        .await;
        assert_eq!(status, StatusCode::NO_CONTENT, "logout must be idempotent");
    }

    let (status, _, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": refresh})),
        ),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::UNAUTHORIZED,
        "logout must revoke: {body}"
    );
}

#[tokio::test]
async fn refresh_rotates_and_reuse_revokes_family() {
    let h = harness_with_ttl(900).await;
    let app = &h.app;

    register(app, "rotate@example.com").await;
    // AC1's literal sequence: "logging in and refreshing".
    let first = login(app, "rotate@example.com").await["refresh_token"]
        .as_str()
        .unwrap()
        .to_owned();

    let (status, _, rotated) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": first})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "first refresh: {rotated}");
    assert_eq!(rotated["token_type"], "Bearer");
    assert_eq!(rotated["expires_in"], 900);
    let second = rotated["refresh_token"].as_str().unwrap().to_owned();
    assert_ne!(first, second, "rotation must issue a new secret");

    let revoked = count_revoked(&h).await;
    assert_eq!(revoked, 1, "the rotated token row must be revoked");

    let (status, headers, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": first})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "replay must fail: {body}");
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], "token_reuse");

    let (status, _, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": second})),
        ),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::UNAUTHORIZED,
        "reuse must revoke the whole family, including the newest token: {body}"
    );
}

async fn count_revoked(h: &Harness) -> i64 {
    sqlx::query_scalar("SELECT COUNT(*) FROM refresh_tokens WHERE revoked_at IS NOT NULL")
        .fetch_one(&h.pool)
        .await
        .unwrap()
}

#[tokio::test]
async fn delete_account_purges_every_user_table_and_jwt_calls_return_401() {
    let h = harness_with_ttl(900).await;
    let app = &h.app;

    let registered = register(app, "delete@example.com").await;
    let access = registered["access_token"].as_str().unwrap().to_owned();
    let refresh = registered["refresh_token"].as_str().unwrap().to_owned();
    let user_id: uuid::Uuid = sqlx::query_scalar("SELECT id FROM users WHERE email = $1")
        .bind("delete@example.com")
        .fetch_one(&h.pool)
        .await
        .unwrap();

    sqlx::query("INSERT INTO devices (user_id, platform, apns_token) VALUES ($1, 'ios', 'token')")
        .bind(user_id)
        .execute(&h.pool)
        .await
        .unwrap();
    sqlx::query("INSERT INTO life_pillars (user_id, pillar_key) VALUES ($1, 'health')")
        .bind(user_id)
        .execute(&h.pool)
        .await
        .unwrap();

    let user_tables: Vec<String> = sqlx::query_scalar(
        "SELECT table_name::text FROM information_schema.columns \
         WHERE table_schema = 'public' AND column_name = 'user_id' ORDER BY table_name",
    )
    .fetch_all(&h.pool)
    .await
    .unwrap();
    assert!(
        user_tables.len() >= 53,
        "expected every module table to carry user_id, got {}",
        user_tables.len()
    );
    for table in ["users", "devices", "refresh_tokens", "life_pillars"] {
        assert!(count(&h.pool, table).await >= 1, "{table} should be seeded");
    }

    let (status, _, _) = send(app, bearer(Method::DELETE, "/api/v1/account", &access)).await;
    assert_eq!(status, StatusCode::NO_CONTENT);

    for table in &user_tables {
        assert_eq!(
            count(&h.pool, table).await,
            0,
            "{table} was not purged by the account deletion"
        );
    }

    let (status, headers, body) =
        send(app, bearer(Method::DELETE, "/api/v1/account", &access)).await;
    assert_unauthorized_problem(status, &headers);
    assert_eq!(body["code"], "invalid_token");
    assert_eq!(body["status"], 401);

    let (status, headers, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": refresh})),
        ),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::UNAUTHORIZED,
        "refresh after delete: {body}"
    );
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
}

#[tokio::test]
async fn edge_rejections_are_rfc7807_and_extractor_rejects_bad_tokens() {
    let h = harness_with_ttl(900).await;
    let app = &h.app;
    let _ = register(app, "edge@example.com").await;

    // Malformed JSON must not fall back to axum's plain-text 400.
    let malformed = Request::builder()
        .method(Method::POST)
        .uri("/api/v1/auth/login")
        .header(header::CONTENT_TYPE, "application/json")
        .body(Body::from("{not json"))
        .unwrap();
    let (status, headers, body) = send(app, malformed).await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], "invalid_request");

    // 404 and 405 carry problem documents too.
    let (status, headers, _) = send(app, request(Method::GET, "/api/v1/nope", None)).await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    let (status, headers, _) = send(app, request(Method::GET, "/api/v1/auth/login", None)).await;
    assert_eq!(status, StatusCode::METHOD_NOT_ALLOWED);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );

    // Missing / wrong-scheme / garbage / foreign-seed tokens.
    let (status, headers, _) = send(app, request(Method::DELETE, "/api/v1/account", None)).await;
    assert_unauthorized_problem(status, &headers);
    let basic = Request::builder()
        .method(Method::DELETE)
        .uri("/api/v1/account")
        .header(header::AUTHORIZATION, "Basic dXNlcjpwYXNz")
        .body(Body::empty())
        .unwrap();
    let (status, _, _) = send(app, basic).await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    let (status, _, _) = send(app, bearer(Method::DELETE, "/api/v1/account", "not-a-jwt")).await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);

    let foreign = Ed25519Issuer::new([1u8; 32], "lifeos", 900);
    let (foreign_token, _) = foreign.issue_access(uuid::Uuid::new_v4()).unwrap();
    let (status, headers, body) = send(
        app,
        bearer(Method::DELETE, "/api/v1/account", &foreign_token),
    )
    .await;
    assert_unauthorized_problem(status, &headers);
    assert_eq!(body["code"], "invalid_token");

    // Expired access token: distinct code so the client knows to refresh.
    let expired = harness_with_ttl(0).await;
    let expired_token = register(&expired.app, "expired@example.com").await["access_token"]
        .as_str()
        .unwrap()
        .to_owned();
    let (status, headers, body) = send(
        &expired.app,
        bearer(Method::DELETE, "/api/v1/account", &expired_token),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], "token_expired");

    // Unconfigured instance: 503 problem, not an empty body.
    let bare = router(AppState::default());
    let (status, headers, body) =
        send(&bare, request(Method::DELETE, "/api/v1/account", None)).await;
    assert_eq!(status, StatusCode::SERVICE_UNAVAILABLE);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], "auth_unavailable");
}

#[tokio::test]
async fn register_rejects_invalid_credentials() {
    let h = harness_with_ttl(900).await;
    let app = &h.app;

    let (status, _, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/register",
            Some(json!({"email": "not-an-email", "password": "correct horse battery"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(body["code"], "invalid_request");

    let (status, _, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/register",
            Some(json!({"email": "short@example.com", "password": "short"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(body["code"], "invalid_request");

    register(app, "dup@example.com").await;
    let (status, _, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/register",
            Some(json!({"email": "dup@example.com", "password": "correct horse battery"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT);
    assert_eq!(body["code"], "email_taken");
}
