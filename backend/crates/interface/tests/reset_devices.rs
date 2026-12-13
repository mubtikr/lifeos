<<<<<<< HEAD
//! TASK-003 PR-B proofs: password reset (6-digit, 15m, 5/hour), account
//! export (5.1.1(v)), device registration/APNs token, and Mac pairing.
=======
//! TASK-003 proofs: password reset (6-digit, 15m, 5/hour).
>>>>>>> TASK-003-reset-devices
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

mod common;

use axum::http::{header, Method, StatusCode};
<<<<<<< HEAD
use common::{bearer, count, harness_with_ttl, login, register, request, send};
=======
use common::{harness_with_ttl, login, register, request, send};
>>>>>>> TASK-003-reset-devices
use serde_json::json;

#[tokio::test]
async fn reset_password_six_digit_flow_and_rate_limit() {
    let h = harness_with_ttl(900).await;
    let app = &h.app;
    let email = "reset@example.com";
    register(app, email).await;
    let session = login(app, email).await;
    let old_refresh = session["refresh_token"].as_str().unwrap().to_owned();

    let (status, _, _) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/forgot-password",
            Some(json!({"email": email})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let code = h.wait_for_code(email).await;
    assert_eq!(code.len(), 6);

    let (status, headers, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/reset-password",
            Some(json!({"email": email, "code": "000000", "new_password": "new password 123"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "wrong code: {body}");
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );

    let (status, _, _) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/reset-password",
            Some(json!({"email": email, "code": code, "new_password": "new password 123"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);

    let (status, _, _) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/login",
            Some(json!({"email": email, "password": "correct horse battery"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "old password must die");

    let (status, _, _) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/login",
            Some(json!({"email": email, "password": "new password 123"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "new password must work");

    let (status, _, _) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": old_refresh})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "reset revokes sessions");

    // Rate limit: the 6th request inside the hour is refused (5/hour rule).
    for attempt in 1..=5 {
        let (status, _, _) = send(
            app,
            request(
                Method::POST,
                "/api/v1/auth/forgot-password",
                Some(json!({"email": "unlimited@example.com"})),
            ),
        )
        .await;
        assert_eq!(status, StatusCode::NO_CONTENT, "attempt {attempt}");
    }
    let (status, _, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/forgot-password",
            Some(json!({"email": "unlimited@example.com"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::TOO_MANY_REQUESTS);
    assert_eq!(body["code"], "rate_limited");
}
<<<<<<< HEAD

#[tokio::test]
async fn account_export_is_full_json_without_secrets() {
    let h = harness_with_ttl(900).await;
    let app = &h.app;
    let registered = register(app, "export@example.com").await;
    let access = registered["access_token"].as_str().unwrap().to_owned();
    let user_id: uuid::Uuid = sqlx::query_scalar("SELECT id FROM users WHERE email = $1")
        .bind("export@example.com")
        .fetch_one(&h.pool)
        .await
        .unwrap();
    sqlx::query("INSERT INTO devices (user_id, platform, apns_token) VALUES ($1, 'ios', 'tok')")
        .bind(user_id)
        .execute(&h.pool)
        .await
        .unwrap();

    let (status, headers, body) =
        send(app, bearer(Method::GET, "/api/v1/account/export", &access)).await;
    assert_eq!(status, StatusCode::OK, "export: {body}");
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/json"
    );
    assert_eq!(body["users"][0]["email"], "export@example.com");
    assert!(body["users"][0].get("password_hash_argon2id").is_none());
    assert_eq!(body["devices"][0]["apns_token"], "tok");
    assert!(body.get("refresh_tokens").is_none());
    assert!(body.get("password_reset_codes").is_none());
    assert!(body.get("life_pillars").is_some());
}

#[tokio::test]
async fn device_registration_apns_and_mac_pairing() {
    let h = harness_with_ttl(900).await;
    let app = &h.app;
    let registered = register(app, "pair@example.com").await;
    let access = registered["access_token"].as_str().unwrap().to_owned();
    let iphone_id = uuid::Uuid::new_v4();

    let register_device = axum::http::Request::builder()
        .method(Method::POST)
        .uri("/api/v1/devices/register")
        .header(header::AUTHORIZATION, format!("Bearer {access}"))
        .header(header::CONTENT_TYPE, "application/json")
        .header("x-device-id", iphone_id.to_string())
        .body(axum::body::Body::from(
            json!({"platform": "ios", "apns_token": "a2-token"}).to_string(),
        ))
        .unwrap();
    let (status, _, body) = send(app, register_device).await;
    assert_eq!(status, StatusCode::OK, "register device: {body}");
    let stored: (String, Option<String>) =
        sqlx::query_as("SELECT platform, apns_token FROM devices WHERE id = $1")
            .bind(iphone_id)
            .fetch_one(&h.pool)
            .await
            .unwrap();
    assert_eq!(stored.0, "ios");
    assert_eq!(stored.1.as_deref(), Some("a2-token"));

    let (status, _, started) = send(
        app,
        bearer(Method::POST, "/api/v1/devices/pair/start", &access),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "pair start: {started}");
    let code = started["code"].as_str().unwrap().to_owned();
    assert_eq!(code.len(), 6);
    assert_eq!(started["expires_in"], 600);

    let (status, _, rejected) = send(
        app,
        request(
            Method::POST,
            "/api/v1/devices/pair/confirm",
            Some(json!({"code": "123", "platform": "macos"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "bad code: {rejected}");

    let (status, _, confirmed) = send(
        app,
        request(
            Method::POST,
            "/api/v1/devices/pair/confirm",
            Some(json!({"code": code, "platform": "macos"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "pair confirm: {confirmed}");
    assert_eq!(confirmed["token_type"], "Bearer");
    assert_eq!(count(&h.pool, "devices").await, 2);
    let mac_refresh = confirmed["refresh_token"].as_str().unwrap().to_owned();

    let (status, _, _) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": mac_refresh})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "paired device can refresh");
}

#[tokio::test]
async fn device_registration_cannot_hijack_another_account() {
    let h = harness_with_ttl(900).await;
    let app = &h.app;
    let first = register(app, "device-owner@example.com").await;
    let second = register(app, "device-attacker@example.com").await;
    let owner_token = first["access_token"].as_str().unwrap().to_owned();
    let attacker_token = second["access_token"].as_str().unwrap().to_owned();
    let device_id = uuid::Uuid::new_v4();

    let register_device = |token: &str, apns: &'static str| {
        axum::http::Request::builder()
            .method(Method::POST)
            .uri("/api/v1/devices/register")
            .header(axum::http::header::AUTHORIZATION, format!("Bearer {token}"))
            .header(axum::http::header::CONTENT_TYPE, "application/json")
            .header("x-device-id", device_id.to_string())
            .body(axum::body::Body::from(
                json!({"platform": "ios", "apns_token": apns}).to_string(),
            ))
            .unwrap()
    };

    let (status, _, _) = send(app, register_device(&owner_token, "owner-token")).await;
    assert_eq!(status, StatusCode::OK);
    let (status, _, body) = send(app, register_device(&attacker_token, "hijack-token")).await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "hijack must fail: {body}");

    let owner: (uuid::Uuid, Option<String>) =
        sqlx::query_as("SELECT user_id, apns_token FROM devices WHERE id = $1")
            .bind(device_id)
            .fetch_one(&h.pool)
            .await
            .unwrap();
    assert_eq!(
        owner.1.as_deref(),
        Some("owner-token"),
        "owner row untouched"
    );
    let owner_id: uuid::Uuid = sqlx::query_scalar("SELECT id FROM users WHERE email = $1")
        .bind("device-owner@example.com")
        .fetch_one(&h.pool)
        .await
        .unwrap();
    assert_eq!(owner.0, owner_id);
}
=======
>>>>>>> TASK-003-reset-devices
