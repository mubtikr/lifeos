//! TASK-003 proofs: password reset (6-digit, 15m, 5/hour) and account export.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

mod common;

use axum::http::{header, Method, StatusCode};
use common::{bearer, harness_with_ttl, login, register, request, send};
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
    let code = h.email.last_code_for(email).expect("code must be emailed");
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
