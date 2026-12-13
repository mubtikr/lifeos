//! Client behaviour: 500 ms timeout, API-key/type fidelity, breaker shedding.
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
        active_season: None,
        category_candidates: vec![],
        asset_candidates: vec![],
    }
}

fn client(url: String) -> LayaClient {
    LayaClient::new(LayaClientConfig {
        base_url: url,
        api_key: "test-key".to_owned(),
        timeout: Duration::from_millis(500),
        breaker: BreakerConfig {
            failure_threshold: 2,
            ..BreakerConfig::default()
        },
    })
    .unwrap()
}

fn decision() -> Value {
    json!({"choice": {"bucket": "essential_need"}, "route": "auto",
           "prediction_set": {"bucket": ["essential_need"]}})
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
    assert!(
        parsed["state"].get("asset_candidates").is_none(),
        "candidate pools must travel only at the top level, never inside state"
    );
    (StatusCode::OK, Json(decision()))
}

#[tokio::test]
async fn enforces_timeout_auth_typed_payload_and_circuit_breaker() {
    async fn slow() -> Json<Value> {
        tokio::time::sleep(Duration::from_millis(800)).await;
        Json(decision())
    }
    let started = std::time::Instant::now();
    assert!(matches!(
        client(spawn(Router::new().route("/v1/classify", post(slow))))
            .classify_finance_triage(&state())
            .await,
        Err(LayaError::Timeout)
    ));
    assert!(started.elapsed() < Duration::from_millis(750));

    let healthy = client(spawn(Router::new().route("/v1/classify", post(echo))));
    let decision = healthy.classify_finance_triage(&state()).await.unwrap();
    assert_eq!(decision.route, lifeos_application::laya::LayaRoute::Auto);
    assert_eq!(decision.choice["bucket"], "essential_need");

    let dead = StdTcpListener::bind("127.0.0.1:0").unwrap();
    let dead_url = format!("http://{}", dead.local_addr().unwrap());
    drop(dead);
    let down = client(dead_url);
    assert!(down.classify_finance_triage(&state()).await.is_err());
    assert!(down.classify_finance_triage(&state()).await.is_err());
    assert!(matches!(
        down.classify_finance_triage(&state()).await,
        Err(LayaError::CircuitOpen)
    ));
}
