//! `/api/v1/identity/*` handlers (TASK-101; Doc 07 §3.1).

use axum::extract::{OriginalUri, State};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::Json;
use lifeos_application::identity::IdentityError;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::identity::dto::{
    GoalDto, OnboardingStatusDto, PillarDto, ProfileDto, PutGoalsRequest, PutPillarsRequest,
    PutProfileRequest,
};
use crate::identity::error::{identity_problem, identity_unavailable};
use crate::AppState;

/// Builds the `/api/v1/identity` sub-router.
pub fn identity_routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route("/identity/profile", get(get_profile).put(put_profile))
        .route("/identity/pillars", get(get_pillars).put(put_pillars))
        .route("/identity/goals", get(get_goals).put(put_goals))
        .route("/identity/onboarding-status", get(get_onboarding_status))
        .route("/identity/onboarding/complete", post(complete_onboarding))
}

/// `GET /api/v1/identity/profile`: the signed-in user's identity profile.
#[utoipa::path(
    get,
    tag = "Identity",
    operation_id = "identity_get_profile",
    path = "/api/v1/identity/profile",
    security(("bearer" = [])),
    responses(
        (status = 200, body = ProfileDto),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_profile(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(identity) = state.identity() else {
        return identity_unavailable(instance);
    };
    match identity.profile(user.user_id).await {
        Ok(Some(profile)) => Json(ProfileDto::from(profile)).into_response(),
        Ok(None) => identity_problem(&IdentityError::NotFound("identity profile"), instance),
        Err(error) => identity_problem(&error, instance),
    }
}

/// `PUT /api/v1/identity/profile`: upserts the profile (idempotent).
#[utoipa::path(
    put,
    tag = "Identity",
    operation_id = "identity_put_profile",
    path = "/api/v1/identity/profile",
    security(("bearer" = [])),
    request_body = PutProfileRequest,
    responses(
        (status = 200, body = ProfileDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn put_profile(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<PutProfileRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(identity) = state.identity() else {
        return identity_unavailable(instance);
    };
    let command = match body.into_command() {
        Ok(command) => command,
        Err(error) => return identity_problem(&error, instance),
    };
    match identity.submit_profile(user.user_id, command).await {
        Ok(profile) => Json(ProfileDto::from(profile)).into_response(),
        Err(error) => identity_problem(&error, instance),
    }
}

/// `GET /api/v1/identity/pillars`: the user's pillar floors.
#[utoipa::path(
    get,
    tag = "Identity",
    operation_id = "identity_get_pillars",
    path = "/api/v1/identity/pillars",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<PillarDto>),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_pillars(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(identity) = state.identity() else {
        return identity_unavailable(instance);
    };
    match identity.pillars(user.user_id).await {
        Ok(pillars) => {
            Json(pillars.into_iter().map(PillarDto::from).collect::<Vec<_>>()).into_response()
        }
        Err(error) => identity_problem(&error, instance),
    }
}

/// `PUT /api/v1/identity/pillars`: upserts floors, enforcing the
/// Over-Constraint rule (422 with the exact deficit, AC1).
#[utoipa::path(
    put,
    tag = "Identity",
    operation_id = "identity_put_pillars",
    path = "/api/v1/identity/pillars",
    security(("bearer" = [])),
    request_body = PutPillarsRequest,
    responses(
        (status = 200, body = Vec<PillarDto>),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 422, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn put_pillars(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<PutPillarsRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(identity) = state.identity() else {
        return identity_unavailable(instance);
    };
    let floors = match body.into_floors() {
        Ok(floors) => floors,
        Err(error) => return identity_problem(&error, instance),
    };
    match identity.put_pillars(user.user_id, floors).await {
        Ok(pillars) => {
            Json(pillars.into_iter().map(PillarDto::from).collect::<Vec<_>>()).into_response()
        }
        Err(error) => identity_problem(&error, instance),
    }
}

/// `GET /api/v1/identity/goals`: the season's Boss Fights and Daily Levers.
#[utoipa::path(
    get,
    tag = "Identity",
    operation_id = "identity_get_goals",
    path = "/api/v1/identity/goals",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<GoalDto>),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_goals(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(identity) = state.identity() else {
        return identity_unavailable(instance);
    };
    match identity.goals(user.user_id).await {
        Ok(goals) => Json(goals.into_iter().map(GoalDto::from).collect::<Vec<_>>()).into_response(),
        Err(error) => identity_problem(&error, instance),
    }
}

/// `PUT /api/v1/identity/goals`: replaces the season goal tree (idempotent).
#[utoipa::path(
    put,
    tag = "Identity",
    operation_id = "identity_put_goals",
    path = "/api/v1/identity/goals",
    security(("bearer" = [])),
    request_body = PutGoalsRequest,
    responses(
        (status = 200, body = Vec<GoalDto>),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn put_goals(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<PutGoalsRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(identity) = state.identity() else {
        return identity_unavailable(instance);
    };
    let command = match body.into_command() {
        Ok(command) => command,
        Err(error) => return identity_problem(&error, instance),
    };
    match identity.put_goals(user.user_id, command).await {
        Ok(goals) => Json(goals.into_iter().map(GoalDto::from).collect::<Vec<_>>()).into_response(),
        Err(error) => identity_problem(&error, instance),
    }
}

/// `GET /api/v1/identity/onboarding-status`: whether the signed-in account
/// has completed the 3-stage onboarding wizard (TASK-013, server source of
/// truth for the router gate).
#[utoipa::path(
    get,
    tag = "Identity",
    operation_id = "identity_get_onboarding_status",
    path = "/api/v1/identity/onboarding-status",
    security(("bearer" = [])),
    responses(
        (status = 200, body = OnboardingStatusDto),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_onboarding_status(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(identity) = state.identity() else {
        return identity_unavailable(instance);
    };
    match identity.onboarding_status(user.user_id).await {
        Ok(status) => Json(OnboardingStatusDto::from(status)).into_response(),
        Err(error) => identity_problem(&error, instance),
    }
}

/// `POST /api/v1/identity/onboarding/complete`: idempotently stamps the
/// account complete once profile, pillar floors and season goals are
/// persisted (TASK-013 AC2).
#[utoipa::path(
    post,
    tag = "Identity",
    operation_id = "identity_complete_onboarding",
    path = "/api/v1/identity/onboarding/complete",
    security(("bearer" = [])),
    responses(
        (status = 200, body = OnboardingStatusDto),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 409, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn complete_onboarding(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(identity) = state.identity() else {
        return identity_unavailable(instance);
    };
    match identity.complete_onboarding(user.user_id).await {
        Ok(status) => Json(OnboardingStatusDto::from(status)).into_response(),
        Err(error) => identity_problem(&error, instance),
    }
}
