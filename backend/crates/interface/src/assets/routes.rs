//! `/api/v1/assets/*` handlers for the tangible asset registry (TASK-503A).

use axum::extract::{OriginalUri, Path, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::routing::{delete, get, post};
use axum::{Json, Router};
use chrono::Utc;
use lifeos_application::assets::ports::NewMaintenance;
use lifeos_application::assets::{
    AssetError, AssetsService, CreateAssetCommand, CreateAssetGoalCommand,
};
use lifeos_domain::assets::{GuardrailInput, MarketListing};
use uuid::Uuid;

use crate::api_json::ApiJson;
use crate::assets::dto::{
    parse_asset_behavior, parse_asset_class, parse_expense_type, parse_liquidity_tier, AssetDto,
    AssetGoalDto, AssetGoalsResponseDto, AssetOverviewDto, AutoLinkResponseDto,
    CreateAssetGoalRequest, CreateAssetRequest, CreateMaintenanceRequest, GuardrailEvaluateRequest,
    GuardrailEvaluateResponseDto, LinkExpenseRequest, LinkExpenseResponseDto, MaintenanceDto,
    MaintenanceSyncResponseDto, PreviewValuationRequest, RevalueResponseDto, ValuationBandDto,
};
use crate::assets::error::{asset_problem, assets_unavailable};
use crate::auth::AuthUser;
use crate::problem::ProblemDetails;
use crate::AppState;

/// Builds the `/api/v1` asset sub-router.
pub fn asset_routes() -> Router<AppState> {
    Router::new()
        .route("/assets/overview", get(overview))
        .route("/assets", post(create_asset))
        .route("/assets/{id}", delete(delete_asset))
        .route("/assets/{id}/revalue", post(revalue))
        .route("/assets/{id}/auto-link", post(auto_link))
        .route("/assets/{id}/expenses/link", post(link_expense))
        .route("/assets/{id}/maintenance", post(add_maintenance))
        .route("/assets/maintenance/sync", post(sync_maintenance))
        .route("/assets/valuation/preview", post(preview_valuation))
        .route("/assets/guardrails/evaluate", post(evaluate_guardrails))
        .route("/assets/goals", get(list_goals).post(create_goal))
        .route("/assets/goals/{id}", delete(delete_goal))
}

fn validation(message: &str, instance: String) -> Response {
    asset_problem(&AssetError::Validation(message.to_owned()), instance)
}

/// `GET /api/v1/assets/overview`: allocation ring, assets, goals and maintenance.
#[utoipa::path(
    get,
    tag = "Assets",
    operation_id = "assets_overview",
    path = "/api/v1/assets/overview",
    security(("bearer" = [])),
    responses(
        (status = 200, body = AssetOverviewDto),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn overview(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.assets() else {
        return assets_unavailable(instance);
    };
    match service.overview(user.user_id).await {
        Ok(overview) => Json(AssetOverviewDto::from_overview(&overview)).into_response(),
        Err(error) => asset_problem(&error, instance),
    }
}

/// `POST /api/v1/assets`: registers one vehicle/real-estate/hardware/
/// investment/digital-IP asset.
#[utoipa::path(
    post,
    tag = "Assets",
    operation_id = "assets_create",
    path = "/api/v1/assets",
    security(("bearer" = [])),
    request_body = CreateAssetRequest,
    responses(
        (status = 201, body = AssetDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn create_asset(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CreateAssetRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.assets() else {
        return assets_unavailable(instance);
    };
    let Some(asset_class) = parse_asset_class(&body.asset_class) else {
        return validation(
            "asset_class must be vehicle, real_estate, hardware, investments or digital_ip",
            instance,
        );
    };
    let liquidity_tier = match body.liquidity_tier.as_deref() {
        Some(value) => match parse_liquidity_tier(value) {
            Some(parsed) => Some(parsed),
            None => {
                return validation(
                    "liquidity_tier must be liquid_cash, semi_liquid or illiquid_physical",
                    instance,
                )
            }
        },
        None => None,
    };
    let asset_behavior = match body.asset_behavior.as_deref() {
        Some(value) => match parse_asset_behavior(value) {
            Some(parsed) => Some(parsed),
            None => {
                return validation(
                    "asset_behavior must be appreciating, income_producing or depreciating",
                    instance,
                )
            }
        },
        None => None,
    };
    let initial_market_listings = body.initial_market_listings.map(|listings| {
        listings
            .into_iter()
            .map(crate::assets::dto::MarketListingDto::into_domain)
            .collect::<Vec<MarketListing>>()
    });
    match service
        .create_asset(
            user.user_id,
            CreateAssetCommand {
                asset_class,
                make: body.make,
                model: body.model,
                year: body.year,
                metadata: body.metadata,
                purchase_price: body.purchase_price,
                liquidity_tier,
                asset_behavior,
                initial_market_listings,
            },
            Utc::now(),
        )
        .await
    {
        Ok(asset) => (StatusCode::CREATED, Json(AssetDto::from_record(&asset))).into_response(),
        Err(error) => asset_problem(&error, instance),
    }
}

/// `DELETE /api/v1/assets/{id}`: removes an asset and cascaded valuations/schedules.
#[utoipa::path(
    delete,
    tag = "Assets",
    operation_id = "assets_delete",
    path = "/api/v1/assets/{id}",
    security(("bearer" = [])),
    params(("id" = Uuid, Path, description = "Asset id")),
    responses(
        (status = 204, description = "Deleted"),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn delete_asset(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.assets() else {
        return assets_unavailable(instance);
    };
    match service.delete_asset(user.user_id, id).await {
        Ok(true) => StatusCode::NO_CONTENT.into_response(),
        Ok(false) => asset_problem(&AssetError::NotFound("asset"), instance),
        Err(error) => asset_problem(&error, instance),
    }
}

/// `POST /api/v1/assets/{id}/revalue`: refreshes the live band (cooldown 1/week).
#[utoipa::path(
    post,
    tag = "Assets",
    operation_id = "assets_revalue",
    path = "/api/v1/assets/{id}/revalue",
    security(("bearer" = [])),
    params(("id" = Uuid, Path, description = "Asset id")),
    responses(
        (status = 200, body = RevalueResponseDto),
        (status = 404, body = ProblemDetails),
        (status = 429, body = ProblemDetails),
        (status = 502, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn revalue(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.assets() else {
        return assets_unavailable(instance);
    };
    match service
        .refresh_valuation(user.user_id, id, Utc::now(), true)
        .await
    {
        Ok(outcome) => RevalueResponseDto::from_outcome(&outcome).map_or_else(
            || asset_problem(&AssetError::NotFound("asset"), instance),
            |dto| Json(dto).into_response(),
        ),
        Err(error) => asset_problem(&error, instance),
    }
}

/// `POST /api/v1/assets/{id}/auto-link`: classifies recent debits into TCO.
#[utoipa::path(
    post,
    tag = "Assets",
    operation_id = "assets_auto_link",
    path = "/api/v1/assets/{id}/auto-link",
    security(("bearer" = [])),
    params(("id" = Uuid, Path, description = "Asset id")),
    responses(
        (status = 200, body = AutoLinkResponseDto),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn auto_link(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.assets() else {
        return assets_unavailable(instance);
    };
    match service
        .auto_link_expenses(user.user_id, id, Utc::now())
        .await
    {
        Ok(result) => Json(AutoLinkResponseDto::from_result(&result)).into_response(),
        Err(error) => asset_problem(&error, instance),
    }
}

/// `POST /api/v1/assets/{id}/expenses/link`: explicitly links one transaction.
#[utoipa::path(
    post,
    tag = "Assets",
    operation_id = "assets_link_expense",
    path = "/api/v1/assets/{id}/expenses/link",
    security(("bearer" = [])),
    params(("id" = Uuid, Path, description = "Asset id")),
    request_body = LinkExpenseRequest,
    responses(
        (status = 200, body = LinkExpenseResponseDto),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn link_expense(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
    ApiJson(body): ApiJson<LinkExpenseRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.assets() else {
        return assets_unavailable(instance);
    };
    let explicit_type = match body.expense_type.as_deref() {
        Some(value) => match parse_expense_type(value) {
            Some(parsed) => Some(parsed),
            None => return validation("unknown expense_type", instance),
        },
        None => None,
    };
    match service
        .link_expense(user.user_id, id, body.transaction_id, explicit_type)
        .await
    {
        Ok(expense_type) => Json(LinkExpenseResponseDto::new(
            body.transaction_id,
            expense_type,
        ))
        .into_response(),
        Err(error) => asset_problem(&error, instance),
    }
}

/// `POST /api/v1/assets/{id}/maintenance`: adds a preventive schedule.
#[utoipa::path(
    post,
    tag = "Assets",
    operation_id = "assets_add_maintenance",
    path = "/api/v1/assets/{id}/maintenance",
    security(("bearer" = [])),
    params(("id" = Uuid, Path, description = "Asset id")),
    request_body = CreateMaintenanceRequest,
    responses(
        (status = 201, body = MaintenanceDto),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn add_maintenance(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
    ApiJson(body): ApiJson<CreateMaintenanceRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.assets() else {
        return assets_unavailable(instance);
    };
    let now = Utc::now();
    match service
        .add_maintenance(
            user.user_id,
            id,
            NewMaintenance {
                task_name: body.task_name,
                interval_km: body.interval_km,
                interval_days: body.interval_days,
                next_due_date: body.next_due_date,
            },
            now.date_naive(),
        )
        .await
    {
        Ok(schedule) => (
            StatusCode::CREATED,
            Json(MaintenanceDto::from_schedule(&schedule)),
        )
            .into_response(),
        Err(error) => asset_problem(&error, instance),
    }
}

/// `POST /api/v1/assets/maintenance/sync`: emits due maintenance to Calendar proposals.
#[utoipa::path(
    post,
    tag = "Assets",
    operation_id = "assets_sync_maintenance",
    path = "/api/v1/assets/maintenance/sync",
    security(("bearer" = [])),
    responses(
        (status = 200, body = MaintenanceSyncResponseDto),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn sync_maintenance(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.assets() else {
        return assets_unavailable(instance);
    };
    match service
        .sync_maintenance_proposals(user.user_id, Utc::now().date_naive())
        .await
    {
        Ok(result) => Json(MaintenanceSyncResponseDto {
            due_count: result.due_count,
            created_count: result.created_count,
        })
        .into_response(),
        Err(error) => asset_problem(&error, instance),
    }
}

/// `POST /api/v1/assets/valuation/preview`: runs the Market Sanitizer on raw listings.
#[utoipa::path(
    post,
    tag = "Assets",
    operation_id = "assets_preview_valuation",
    path = "/api/v1/assets/valuation/preview",
    security(("bearer" = [])),
    request_body = PreviewValuationRequest,
    responses(
        (status = 200, body = ValuationBandDto),
        (status = 401, body = ProblemDetails),
        (status = 502, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn preview_valuation(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    _user: AuthUser,
    ApiJson(body): ApiJson<PreviewValuationRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    if state.assets().is_none() {
        return assets_unavailable(instance);
    }
    let listings: Vec<MarketListing> = body
        .listings
        .into_iter()
        .map(crate::assets::dto::MarketListingDto::into_domain)
        .collect();
    match AssetsService::preview_valuation(&listings) {
        Ok(band) => Json(ValuationBandDto::from_band(&band)).into_response(),
        Err(error) => asset_problem(&error, instance),
    }
}

/// `POST /api/v1/assets/guardrails/evaluate`: pure anti-overextension evaluation.
#[utoipa::path(
    post,
    tag = "Assets",
    operation_id = "assets_evaluate_guardrails",
    path = "/api/v1/assets/guardrails/evaluate",
    security(("bearer" = [])),
    request_body = GuardrailEvaluateRequest,
    responses(
        (status = 200, body = GuardrailEvaluateResponseDto),
        (status = 400, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn evaluate_guardrails(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    _user: AuthUser,
    ApiJson(body): ApiJson<GuardrailEvaluateRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    if state.assets().is_none() {
        return assets_unavailable(instance);
    }
    let defaults = GuardrailInput::default();
    let input = GuardrailInput {
        net_worth: body.net_worth,
        liquid_cash: body.liquid_cash,
        monthly_essential_expenses: body.monthly_essential_expenses,
        target_price: body.target_price,
        current_resale_value: body.current_resale_value.unwrap_or_default(),
        monthly_income: body.monthly_income,
        new_monthly_operating_cost: body.new_monthly_operating_cost,
        emergency_months: body.emergency_months.unwrap_or(defaults.emergency_months),
        max_single_depreciating_share_pct: body
            .max_single_depreciating_share_pct
            .unwrap_or(defaults.max_single_depreciating_share_pct),
        max_monthly_tco_burden_pct: body
            .max_monthly_tco_burden_pct
            .unwrap_or(defaults.max_monthly_tco_burden_pct),
        transfer_buffer_pct: body
            .transfer_buffer_pct
            .unwrap_or(defaults.transfer_buffer_pct),
        monthly_savings: body.monthly_savings,
    };
    match AssetsService::evaluate_guardrails(&input, Utc::now().date_naive()) {
        Ok(result) => GuardrailEvaluateResponseDto::from_result(&result).map_or_else(
            || {
                asset_problem(
                    &AssetError::store("failed to serialize guardrail report"),
                    instance,
                )
            },
            |dto| Json(dto).into_response(),
        ),
        Err(error) => asset_problem(&error, instance),
    }
}

/// `GET /api/v1/assets/goals`: lists acquisition goals.
#[utoipa::path(
    get,
    tag = "Assets",
    operation_id = "assets_list_goals",
    path = "/api/v1/assets/goals",
    security(("bearer" = [])),
    responses(
        (status = 200, body = AssetGoalsResponseDto),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn list_goals(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.assets() else {
        return assets_unavailable(instance);
    };
    match service.overview(user.user_id).await {
        Ok(overview) => Json(AssetGoalsResponseDto {
            goals: overview
                .goals
                .iter()
                .map(AssetGoalDto::from_record)
                .collect(),
        })
        .into_response(),
        Err(error) => asset_problem(&error, instance),
    }
}

/// `POST /api/v1/assets/goals`: evaluates guardrails and persists an acquisition goal.
#[utoipa::path(
    post,
    tag = "Assets",
    operation_id = "assets_create_goal",
    path = "/api/v1/assets/goals",
    security(("bearer" = [])),
    request_body = CreateAssetGoalRequest,
    responses(
        (status = 201, body = AssetGoalDto),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn create_goal(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CreateAssetGoalRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.assets() else {
        return assets_unavailable(instance);
    };
    match service
        .create_goal(
            user.user_id,
            CreateAssetGoalCommand {
                target_title: body.target_title,
                trade_in_asset_id: body.trade_in_asset_id,
                target_median_price: body.target_median_price,
                monthly_essential_expenses: body.monthly_essential_expenses,
                monthly_income: body.monthly_income,
                new_monthly_operating_cost: body.new_monthly_operating_cost,
                monthly_savings: body.monthly_savings,
                emergency_months: body.emergency_months,
                max_single_depreciating_share_pct: body.max_single_depreciating_share_pct,
                max_monthly_tco_burden_pct: body.max_monthly_tco_burden_pct,
                transfer_buffer_pct: body.transfer_buffer_pct,
            },
            Utc::now(),
        )
        .await
    {
        Ok(goal) => (StatusCode::CREATED, Json(AssetGoalDto::from_record(&goal))).into_response(),
        Err(error) => asset_problem(&error, instance),
    }
}

/// `DELETE /api/v1/assets/goals/{id}`: removes one acquisition goal.
#[utoipa::path(
    delete,
    tag = "Assets",
    operation_id = "assets_delete_goal",
    path = "/api/v1/assets/goals/{id}",
    security(("bearer" = [])),
    params(("id" = Uuid, Path, description = "Goal id")),
    responses(
        (status = 204, description = "Deleted"),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn delete_goal(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.assets() else {
        return assets_unavailable(instance);
    };
    match service.delete_goal(user.user_id, id).await {
        Ok(true) => StatusCode::NO_CONTENT.into_response(),
        Ok(false) => asset_problem(&AssetError::NotFound("acquisition goal"), instance),
        Err(error) => asset_problem(&error, instance),
    }
}
