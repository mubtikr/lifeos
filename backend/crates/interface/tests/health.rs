//! Acceptance criteria 1: health routes against real PostgreSQL + Valkey containers.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{sync::Arc, time::Duration};

use axum::{
    body::Body,
    http::{Request, StatusCode},
};
use lifeos_infrastructure::{PgProbe, ValkeyProbe};
use lifeos_interface::{router, AppState};
use sqlx::postgres::PgPoolOptions;
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    GenericImage, ImageExt,
};
use tower::ServiceExt;

async fn start_postgres() -> (testcontainers::ContainerAsync<GenericImage>, sqlx::PgPool) {
    let container = GenericImage::new("timescale/timescaledb-ha", "pg16")
        .with_exposed_port(5432_u16.tcp())
        .with_wait_for(WaitFor::seconds(8))
        .with_env_var("POSTGRES_USER", "lifeos")
        .with_env_var("POSTGRES_PASSWORD", "lifeos")
        .with_env_var("POSTGRES_DB", "lifeos")
        .start()
        .await
        .unwrap();
    let port = container.get_host_port_ipv4(5432).await.unwrap();
    let pool = loop {
        match PgPoolOptions::new()
            .max_connections(2)
            .connect(&format!("postgres://lifeos:lifeos@127.0.0.1:{port}/lifeos"))
            .await
        {
            Ok(pool) => break pool,
            Err(_) => tokio::time::sleep(Duration::from_millis(500)).await,
        }
    };
    (container, pool)
}

async fn start_valkey() -> (testcontainers::ContainerAsync<GenericImage>, String) {
    let container = GenericImage::new("valkey/valkey", "8-alpine")
        .with_exposed_port(6379_u16.tcp())
        .with_wait_for(WaitFor::message_on_stdout("Ready to accept connections"))
        .start()
        .await
        .unwrap();
    let port = container.get_host_port_ipv4(6379).await.unwrap();
    (container, format!("redis://127.0.0.1:{port}"))
}

fn request(path: &str) -> Request<Body> {
    Request::builder().uri(path).body(Body::empty()).unwrap()
}

#[tokio::test]
async fn live_returns_200_without_dependencies() {
    let response = router(AppState::default())
        .oneshot(request("/health/live"))
        .await
        .unwrap();
    assert_eq!(response.status(), StatusCode::OK);
}

#[tokio::test]
async fn ready_returns_200_with_real_database_and_valkey() {
    let (_pg, pool) = start_postgres().await;
    let (_vk, valkey_url) = start_valkey().await;
    let state = AppState::new(
        Arc::new(PgProbe::new(pool)),
        Arc::new(ValkeyProbe::new(redis::Client::open(valkey_url).unwrap())),
    );
    let response = router(state)
        .oneshot(request("/health/ready"))
        .await
        .unwrap();
    assert_eq!(response.status(), StatusCode::OK);
    let body = axum::body::to_bytes(response.into_body(), 1024)
        .await
        .unwrap();
    let body = String::from_utf8(body.to_vec()).unwrap();
    assert!(body.contains("\"database\":\"ok\""), "body: {body}");
    assert!(body.contains("\"valkey\":\"ok\""), "body: {body}");
}

#[tokio::test]
async fn ready_reports_503_problem_details_when_valkey_is_down() {
    let (_pg, pool) = start_postgres().await;
    let state = AppState::new(
        Arc::new(PgProbe::new(pool)),
        Arc::new(ValkeyProbe::new(
            redis::Client::open("redis://127.0.0.1:1").unwrap(),
        )),
    );
    let response = router(state)
        .oneshot(request("/health/ready"))
        .await
        .unwrap();
    assert_eq!(response.status(), StatusCode::SERVICE_UNAVAILABLE);
    assert_eq!(
        response.headers().get("content-type").unwrap(),
        "application/problem+json"
    );
}
