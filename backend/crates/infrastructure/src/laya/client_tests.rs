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

fn sample_rows() -> Vec<lifeos_domain::laya::CalibrationSample> {
    (0..3)
        .map(|index| lifeos_domain::laya::CalibrationSample {
            id: uuid::Uuid::new_v4(),
            schema_name: "finance_triage".to_owned(),
            state_json: json!({"merchant": format!("MERCHANT {index}"), "amount_egp": "450.00"}),
            predicted_label: Some("lifestyle_want".to_owned()),
            confirmed_label: Some("essential_need".to_owned()),
        })
        .collect()
}

async fn accept_train(headers: axum::http::HeaderMap, body: String) -> (StatusCode, Json<Value>) {
    if headers
        .get("x-api-key")
        .and_then(|value| value.to_str().ok())
        != Some("test-key")
    {
        return (StatusCode::FORBIDDEN, Json(json!({"detail": "denied"})));
    }
    let parsed: Value = serde_json::from_str(&body).unwrap();
    assert_eq!(parsed["rows"][0]["schema_name"], "finance_triage");
    assert_eq!(parsed["rows"][0]["confirmed_label"], "essential_need");
    assert_eq!(parsed["rows"][0]["predicted_label"], "lifestyle_want");
    assert_eq!(parsed["rows"][0]["state_json"]["merchant"], "MERCHANT 0");
    (
        StatusCode::OK,
        Json(json!({
            "promoted": true,
            "checkpoint_version": "v0001",
            "reason": null,
            "report": {"n_fit": 150, "n_calibrate": 30, "kept": 5,
                       "serving": ["finance_triage"]},
            "smoke": {"passed": true, "checked": 10}
        })),
    )
}

async fn reject_train() -> (StatusCode, Json<Value>) {
    (
        StatusCode::SERVICE_UNAVAILABLE,
        Json(json!({"detail": "training unavailable"})),
    )
}

#[tokio::test]
async fn train_posts_rows_reports_promotion_and_uses_its_own_breaker() {
    use lifeos_application::laya::calibration::LayaTrainer;

    let healthy = client(spawn(Router::new().route("/v1/train", post(accept_train))));
    let outcome = LayaTrainer::train(&healthy, &sample_rows()).await.unwrap();
    assert!(outcome.promoted);
    assert_eq!(outcome.checkpoint_version.as_deref(), Some("v0001"));
    assert!(outcome.smoke.passed);
    assert_eq!(outcome.smoke.checked, 10);
    assert_eq!(outcome.report["serving"][0], "finance_triage");

    // A failing training endpoint opens only the training breaker; the
    // classification breaker stays closed (separate instances).
    let failing = client(spawn(Router::new().route("/v1/train", post(reject_train))));
    assert!(matches!(
        LayaTrainer::train(&failing, &sample_rows()).await,
        Err(lifeos_domain::laya::LayaCalibrationError::Transport(_))
    ));
    assert!(matches!(
        LayaTrainer::train(&failing, &sample_rows()).await,
        Err(lifeos_domain::laya::LayaCalibrationError::Transport(_))
    ));
    assert!(matches!(
        LayaTrainer::train(&failing, &sample_rows()).await,
        Err(lifeos_domain::laya::LayaCalibrationError::CircuitOpen)
    ));
}
