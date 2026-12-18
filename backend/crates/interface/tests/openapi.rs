#![allow(clippy::unwrap_used, clippy::panic)]

//! Contract proof: the utoipa document is OpenAPI 3.1 and carries every route
//! the generated Dart client consumes.

use lifeos_interface::openapi::ApiDoc;

#[test]
fn openapi_document_is_31_and_lists_every_route() {
    let document = ApiDoc::document();
    let value = serde_json::to_value(&document).unwrap();
    assert_eq!(value["openapi"], "3.1.0");
    let paths = value["paths"].as_object().unwrap();
    for path in [
        "/api/v1/auth/register",
        "/api/v1/auth/login",
        "/api/v1/auth/refresh",
        "/api/v1/auth/logout",
        "/api/v1/auth/forgot-password",
        "/api/v1/auth/reset-password",
        "/api/v1/account",
        "/api/v1/account/summary",
        "/api/v1/account/export",
        "/api/v1/account/export/summary",
        "/api/v1/account/export/{job_id}",
        "/api/v1/account/preferences",
        "/api/v1/settings/focus",
        "/api/v1/devices/register",
        "/api/v1/devices",
        "/api/v1/devices/pair/request",
        "/api/v1/devices/pair/lookup",
        "/api/v1/devices/pair/confirm",
        "/api/v1/devices/{device_id}",
        "/api/v1/devices/{device_id}/revoke",
        "/api/v1/connectors",
        "/api/v1/laser/settings/distraction-blocker",
        "/api/v1/today",
        "/api/v1/modules/summary",
        "/api/v1/quick-captures",
        "/api/v1/identity/onboarding-status",
        "/api/v1/identity/onboarding/complete",
    ] {
        assert!(paths.contains_key(path), "missing path {path}");
    }
    let security_schemes = value["components"]["securitySchemes"].as_object().unwrap();
    assert!(
        security_schemes.contains_key("bearer"),
        "bearer scheme must be declared"
    );
    let register = &value["paths"]["/api/v1/devices/register"]["post"];
    let params = register["parameters"].as_array().unwrap();
    assert!(
        params
            .iter()
            .any(|p| p["name"] == "x-device-id" && p["in"] == "header"),
        "device register must declare the X-Device-Id header"
    );
    assert!(
        value["paths"]["/api/v1/devices/pair/confirm"]["post"]["responses"]["200"]["content"]
            .is_object(),
        "pair confirm must declare its response body"
    );
    let schemas = value["components"]["schemas"].as_object().unwrap();
    for schema in [
        "TokenResponse",
        "ProblemDetails",
        "RegisterRequest",
        "PairConfirmResponse",
        "PairLookupRequest",
        "PairLookupResponse",
        "RenameDeviceRequest",
        "OnboardingStatusDto",
        "AccountSummaryDto",
        "ExportJobDto",
        "ExportJobSummaryDto",
        "ExportSummaryDto",
        "PreferencesDto",
        "PutPreferencesRequest",
        "FocusSettingsDto",
        "PutFocusRequest",
        "CreateExportRequest",
        "ConnectorStatusDto",
        "ConnectorsAggregateResponse",
        "DistractionBlockerSettingsDto",
        "DistractionBlockerRequest",
        "TodayResponse",
        "ModulesSummaryResponse",
        "QuickCaptureRequest",
        "QuickCaptureResponse",
    ] {
        assert!(schemas.contains_key(schema), "missing schema {schema}");
    }
}

#[tokio::test]
async fn contract_is_served_at_api_v1_openapi_json() {
    use tower::ServiceExt;
    let app = lifeos_interface::router(lifeos_interface::AppState::default());
    let request = axum::http::Request::builder()
        .uri("/api/v1/openapi.json")
        .body(axum::body::Body::empty())
        .unwrap();
    let response = app.oneshot(request).await.unwrap();
    assert_eq!(response.status(), axum::http::StatusCode::OK);
    let bytes = axum::body::to_bytes(response.into_body(), usize::MAX)
        .await
        .unwrap();
    let value: serde_json::Value = serde_json::from_slice(&bytes).unwrap();
    assert_eq!(value["openapi"], "3.1.0");
}
