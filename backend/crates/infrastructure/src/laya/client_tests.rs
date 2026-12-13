//! Client behaviour: 500 ms timeout, API-key header, typed payload, breaker.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{net::TcpListener as StdTcpListener, time::Duration};

use axum::{http::StatusCode, response::Json, routing::post, Router};
use lifeos_application::laya::LayaError;
use rust_decimal::Decimal;
use serde_json::{json, Value};

use super::{
    circuit_breaker::BreakerConfig,
    client::{LayaClient, LayaClientConfig},
    types::FinanceTriageState,
};

fn state() -> FinanceTriageState {
    FinanceTriageState {
        raw_sms_or_wallet_event: "Card 4821 used for EGP 450.00 at ZAYED COFFEE".to_owned(),
        merchant: Some("ZAYED COFFEE".to_owned()),
        amount_egp: Decimal::new(45000, 2),
        hour_of_day: 9,
        energy_readiness: 70,
        daily_drift_minutes: 0,
        active_season: Some("Business Launch".to_owned()),
        category_candidates: vec![],
        asset_candidates: vec![],
    }
}

fn config(base_url: String) -> LayaClientConfig {
    LayaClientConfig {
        base_url,
        api_key: "test-key".to_owned(),
        timeout: Duration::from_millis(500),
        breaker: BreakerConfig {
            failure_threshold: 2,
            ..BreakerConfig::default()
        },
    }
}

fn decision() -> Value {
    json!({"choice": {"bucket": "essential_need"}, "noul": {"impulse_flag": false},
           "route": "auto", "prediction_set": {"bucket": ["essential_need"]}})
}

fn spawn(app: Router) -> String {
    let listener = StdTcpListener::bind("127.0.0.1:0").unwrap();
    listener.set_nonblocking(true).unwrap();
    let addr = listener.local_addr().unwrap();
    let listener = tokio::net::TcpListener::from_std(listener).unwrap();
    tokio::spawn(async move {
        let _ = axum::serve(listener, app).await;
    });
    format!("http://{addr}")
}

#[tokio::test]
async fn times_out_at_500ms() {
    async fn slow() -> Json<Value> {
        tokio::time::sleep(Duration::from_millis(800)).await;
        Json(decision())
    }
    let client = LayaClient::new(config(spawn(
        Router::new().route("/v1/classify", post(slow)),
    )))
    .unwrap();
    let started = std::time::Instant::now();
    let outcome = client.classify_finance_triage(&state()).await;
    assert!(
        matches!(outcome, Err(LayaError::Timeout)),
        "got {outcome:?}"
    );
    assert!(started.elapsed() < Duration::from_millis(750));
}

#[tokio::test]
async fn sends_api_key_and_decimal_string_payload() {
    async fn echo(headers: axum::http::HeaderMap, body: String) -> (StatusCode, Json<Value>) {
        if headers
            .get("x-api-key")
            .and_then(|value| value.to_str().ok())
            != Some("test-key")
        {
            return (StatusCode::FORBIDDEN, Json(json!({"detail": "denied"})));
        }
        let parsed: Value = serde_json::from_str(&body).unwrap();
        assert_eq!(parsed["schema_name"], "finance_triage");
        assert_eq!(parsed["state"]["amount_egp"], "450.00");
        (StatusCode::OK, Json(decision()))
    }
    let client = LayaClient::new(config(spawn(
        Router::new().route("/v1/classify", post(echo)),
    )))
    .unwrap();
    let decision = client.classify_finance_triage(&state()).await.unwrap();
    assert_eq!(decision.route, lifeos_application::laya::LayaRoute::Auto);
    assert_eq!(decision.choice["bucket"], "essential_need");
}

#[tokio::test]
async fn opens_circuit_after_repeated_failures() {
    let dead = StdTcpListener::bind("127.0.0.1:0").unwrap();
    let url = format!("http://{}", dead.local_addr().unwrap());
    drop(dead);
    let client = LayaClient::new(config(url)).unwrap();
    assert!(client.classify_finance_triage(&state()).await.is_err());
    assert!(client.classify_finance_triage(&state()).await.is_err());
    let outcome = client.classify_finance_triage(&state()).await;
    assert!(
        matches!(outcome, Err(LayaError::CircuitOpen)),
        "got {outcome:?}"
    );
}
