#![allow(clippy::unwrap_used, clippy::panic)]

//! Contract proof: the utoipa document is OpenAPI 3.1 and carries every route
//! the generated Dart client consumes.

use lifeos_interface::openapi::ApiDoc;

#[test]
#[allow(clippy::too_many_lines)] // one contract sweep: routes, parameters, and schemas
fn openapi_document_is_31_and_lists_every_route() {
    let document = ApiDoc::document();
    let value = serde_json::to_value(&document).unwrap();
    assert_eq!(value["openapi"], "3.1.0");
    let paths = value["paths"].as_object().unwrap();
    for path in [
        "/api/v1/assets/overview",
        "/api/v1/assets",
        "/api/v1/assets/{id}",
        "/api/v1/assets/{id}/revalue",
        "/api/v1/assets/{id}/auto-link",
        "/api/v1/assets/{id}/expenses/link",
        "/api/v1/assets/{id}/maintenance",
        "/api/v1/assets/maintenance/sync",
        "/api/v1/assets/valuation/preview",
        "/api/v1/assets/guardrails/evaluate",
        "/api/v1/assets/goals",
        "/api/v1/assets/goals/{id}",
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
        "/api/v1/horizon/dashboard",
        "/api/v1/war-room/dashboard",
        "/api/v1/ai/briefing",
        "/api/v1/ai/briefing/refresh",
        "/api/v1/ai/weekly-review/run",
        "/api/v1/ai/weekly-review/latest",
        "/api/v1/calendar/timeline",
        "/api/v1/calendar/auto-rules",
        "/api/v1/calendar/auto-rules/{rule_type}",
        "/api/v1/highlights/today",
        "/api/v1/highlights/range",
        "/api/v1/telemetry/sessions/timeline",
        "/api/v1/laser/sessions",
        "/api/v1/spiritual/prayer-logs/summary",
        "/api/v1/connectors/external-tasks/{task_id}",
        "/api/v1/connectors/external-tasks/{task_id}/reopen",
        "/api/v1/connectors/clickup/discover",
        "/api/v1/connectors/clickup/oauth/start",
        "/api/v1/connectors/clickup/oauth/callback",
        "/api/v1/finance/capture",
        "/api/v1/finance/capture/dry-run",
        "/api/v1/finance/transactions",
        "/api/v1/finance/transactions/{id}",
        "/api/v1/finance/triage/confirm",
        "/api/v1/finance/transfers",
        "/api/v1/finance/accounts",
        "/api/v1/finance/accounts/{id}",
        "/api/v1/finance/accounts/{id}/reconcile",
        "/api/v1/finance/recurring",
        "/api/v1/finance/recurring/{id}",
        "/api/v1/finance/recurring/{id}/pay",
        "/api/v1/finance/recurring/alerts",
        "/api/v1/finance/summary",
        "/api/v1/finance/budgets",
        "/api/v1/finance/budgets/{intent_bucket}",
        "/api/v1/finance/categories",
        "/api/v1/finance/shortcuts/templates",
        "/api/v1/finance/shortcuts/templates/{template_type}",
        "/api/v1/finance/shortcuts/events",
        "/api/v1/health/readiness",
        "/api/v1/health/readiness/subjective",
        "/api/v1/health/readiness/compute",
        "/api/v1/health/wearables/status",
        "/api/v1/health/wearables/ingest-token",
        "/api/v1/health/biometrics/series",
        "/api/v1/health/reminders",
        "/api/v1/health/conditions/schema",
        "/api/v1/health/today",
        "/api/v1/habits/{habit_id}",
        "/api/v1/habits/{habit_id}/archive",
        "/api/v1/habits/{habit_id}/logs/{date}",
        "/api/v1/habits/{habit_id}/history",
        "/api/v1/memory-anchors/today",
        "/api/v1/memory-anchors/{anchor_id}",
        "/api/v1/memory-anchors/{anchor_id}/photo",
        "/api/v1/laser/bypass-events",
        "/api/v1/laser/bypass-events/summary",
        "/api/v1/laser/drift-events",
        "/api/v1/laser/settings/drift",
        "/api/v1/laser/drift-context",
        "/api/v1/spiritual/prayer-logs/today",
        "/api/v1/spiritual/prayer-logs/batch",
        "/api/v1/spiritual/prayer-logs/{date}/{prayer_name}",
        "/api/v1/spiritual/cities",
        "/api/v1/prayer/times",
        "/api/v1/spiritual/prayer-settings",
        "/api/v1/spiritual/zakat/profile",
        "/api/v1/spiritual/floor-status",
        "/api/v1/sensory/dashboard",
        "/api/v1/sensory/devices",
        "/api/v1/sensory/devices/{id}",
        "/api/v1/sensory/preferences",
        "/api/v1/sensory/ingest",
        "/api/v1/sensory/ingest/ws",
        "/api/v1/sensory/pause",
        "/api/v1/sensory/resume",
        "/api/v1/sensory/forget-last-5-minutes",
        "/api/v1/sensory/proposals",
        "/api/v1/sensory/proposals/{id}/approve",
        "/api/v1/sensory/commitments",
        "/api/v1/sensory/livekit/token",
        "/api/v1/sensory/relationships/{id}/voiceprint",
        "/api/v1/people/{id}/brief",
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
    assert!(
        value["paths"]["/api/v1/horizon/dashboard"]["get"]["responses"]["200"]["content"]
            .is_object(),
        "horizon dashboard must declare its response body"
    );
    assert!(
        value["paths"]["/api/v1/war-room/dashboard"]["get"]["responses"]["200"]["content"]
            .is_object(),
        "war room dashboard must declare its response body"
    );
    assert!(
        value["paths"]["/api/v1/ai/briefing/refresh"]["post"]["responses"]["200"]["content"]
            .is_object(),
        "briefing refresh must declare its response body"
    );

    let ledger = &value["paths"]["/api/v1/finance/transactions"];
    assert!(ledger["get"].is_object(), "ledger search is GET");
    assert!(ledger["post"].is_object(), "manual creation is POST");
    let ledger_params = ledger["get"]["parameters"].as_array().unwrap();
    for name in [
        "q",
        "cursor",
        "limit",
        "account_id",
        "category_id",
        "from",
        "to",
    ] {
        assert!(
            ledger_params
                .iter()
                .any(|param| param["name"] == name && param["in"] == "query"),
            "ledger search must declare query parameter {name}"
        );
    }
    let tx_item = &value["paths"]["/api/v1/finance/transactions/{id}"];
    assert!(tx_item["patch"].is_object(), "transaction edit is PATCH");
    assert!(
        tx_item["delete"].is_object(),
        "transaction delete is DELETE"
    );
    let account_item = &value["paths"]["/api/v1/finance/accounts/{id}"];
    assert!(account_item["patch"].is_object(), "account edit is PATCH");
    assert!(
        account_item["delete"].is_object(),
        "account delete is DELETE"
    );
    assert!(
        value["paths"]["/api/v1/finance/accounts/{id}/reconcile"]["post"].is_object(),
        "reconcile is POST"
    );
    assert!(
        value["paths"]["/api/v1/finance/budgets/{intent_bucket}"]["put"].is_object(),
        "budget upsert is PUT"
    );
    assert!(
        value["paths"]["/api/v1/finance/recurring/{id}/pay"]["post"].is_object(),
        "recurring pay is POST"
    );
    assert_eq!(
        value["paths"]["/api/v1/finance/capture"]["post"]["responses"]["201"]["content"]
            ["application/json"]["schema"]["$ref"],
        "#/components/schemas/CaptureResponse"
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
        "HorizonDashboardResponse",
        "HorizonQueuesDto",
        "WarRoomDashboardResponse",
        "WarRoomDayDto",
        "WarRoomInspectorDto",
        "FocusBreakdownDto",
        "BriefingDto",
        "CalendarTimelineResponse",
        "TimelineEntryDto",
        "TimelineProviderStatusDto",
        "AppleCalendarStatusDto",
        "AutoRuleDto",
        "AutoRuleListResponse",
        "UpsertAutoRuleRequest",
        "DeleteAutoRuleResponse",
        "TodayHighlightResponse",
        "HighlightRangeResponse",
        "TelemetryBlockDto",
        "TelemetryTimelineResponse",
        "LaserSessionsResponse",
        "PrayerSummaryResponse",
        "PrayerSummaryEntryDto",
        "ClickUpDiscoveryDto",
        "ClickUpTeamDto",
        "ClickUpListDto",
        "ClickUpOAuthStartRequest",
        "ClickUpOAuthStartDto",
        "ClickUpOAuthCallbackRequest",
        "ExternalTaskMetaDto",
        "UpdateExternalTaskRequest",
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
        "TransactionDto",
        "TransactionListResponse",
        "AccountDto",
        "ReconcileResponse",
        "TransferResponse",
        "DryRunResponse",
        "RecurringPayResponse",
        "FinanceSummaryDto",
        "FinanceBudgetDto",
        "CategoryDto",
        "ShortcutTemplateDto",
        "ShortcutEventsResponse",
        "ReadinessResponse",
        "BiometricSeriesResponse",
        "HealthTodayResponse",
        "HabitHistoryResponse",
        "HighlightDayResponse",
        "AnchorDayResponse",
        "PhotoDownloadResponse",
        "BypassEventResponse",
        "BypassSummaryDto",
        "DriftEventResponse",
        "DriftSettingsDto",
        "PrayerDayResponse",
        "PrayerBatchResponse",
        "CityDto",
        "PrayerTimesResponse",
        "PrayerSettingsDto",
        "ZakatProfileResponse",
        "FloorStatusResponse",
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
