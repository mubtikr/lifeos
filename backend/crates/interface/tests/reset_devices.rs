//! TASK-003 proofs: password reset (6-digit, 15m, 5/hour).
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

mod common;

use axum::http::{header, Method, StatusCode};
use common::{harness_with_ttl, login, register, request, send};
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
