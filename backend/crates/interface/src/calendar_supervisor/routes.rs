//! `/api/v1/calendar/proposals*` and `/api/v1/calendar/rebalance` handlers
//! (TASK-501; Doc 02 §2.4, Doc 07 §3.1).

use std::str::FromStr;

use axum::extract::{OriginalUri, Path, Query, State};
use axum::http::{HeaderMap, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{delete, get, post};
use axum::Json;
use chrono::NaiveDate;
use lifeos_application::calendar_supervisor::{ProposeCommand, DEFAULT_DURATION_MINUTES};
use lifeos_domain::calendar_supervisor::CognitiveProfile;
use lifeos_domain::identity::PillarKey;
use rust_decimal::Decimal;
use serde_json::json;
use uuid::Uuid;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::calendar_supervisor::dto::{
    ApproveProposalResponse, AutoRuleDto, AutoRuleListResponse, DeleteAutoRuleResponse,
    ProposalCreatedResponse, ProposalDto, ProposalListQuery, ProposalListResponse,
    ProposeProposalRequest, RebalanceRequest, RebalanceResponse, ShiftProposalResponse,
    UpsertAutoRuleRequest,
};
use crate::calendar_supervisor::error::{
    invalid_request, supervisor_problem, supervisor_unavailable,
};
use crate::problem::ProblemDetails;
use crate::time_focus::routes::idempotency_key;
use crate::AppState;

/// Builds the `/api/v1/calendar/proposals*` and `/rebalance` sub-router.
pub fn supervisor_routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route(
            "/calendar/proposals",
            post(propose_proposal).get(list_proposals),
        )
        .route(
            "/calendar/proposals/{proposal_id}/approve",
            post(approve_proposal),
        )
        .route(
            "/calendar/proposals/{proposal_id}/dismiss",
            post(dismiss_proposal),
        )
        .route(
            "/calendar/proposals/{proposal_id}/shift",
            post(shift_proposal),
        )
        .route("/calendar/rebalance", post(rebalance_day))
        .route(
            "/calendar/auto-rules",
            get(list_auto_rules).put(upsert_auto_rule),
        )
        .route("/calendar/auto-rules/{rule_type}", delete(delete_auto_rule))
}

/// Publishes a `proposal.new` envelope to the user's WebSocket room
/// (Doc 07 §3.1-4).
fn publish_proposal(state: &AppState, user_id: Uuid, proposal: &ProposalDto) {
    let envelope = json!({ "type": "proposal.new", "payload": proposal });
    if let Ok(encoded) = serde_json::to_string(&envelope) {
        let _ = state.hub().publish(user_id, &encoded);
    }
}

fn parse_proposal_id(raw: &str, instance: &str) -> Result<Uuid, Response> {
    Uuid::parse_str(raw.trim())
        .map_err(|_| invalid_request(instance.to_owned(), "proposal_id must be a UUID"))
}

/// `POST /api/v1/calendar/proposals`: Level 1 propose — scores the next 7
/// days and persists a pending proposal (never writes external calendar
/// unless an opt-in Level 2 protective rule auto-blocks).
#[utoipa::path(
    post,
    tag = "Calendar",
    operation_id = "propose_calendar_slot",
    path = "/api/v1/calendar/proposals",
    security(("bearer" = [])),
    request_body = ProposeProposalRequest,
    responses(
        (status = 201, body = ProposalCreatedResponse),
        (status = 400, body = ProblemDetails),
        (status = 409, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn propose_proposal(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<ProposeProposalRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(supervisor) = state.calendar_supervisor() else {
        return supervisor_unavailable(instance);
    };
    let profile = match CognitiveProfile::parse(&body.cognitive_profile) {
        Ok(profile) => profile,
        Err(error) => return invalid_request(instance, error.to_string()),
    };
    let Ok(goal_impact) = body
        .goal_impact
        .as_deref()
        .map(|raw| Decimal::from_str(raw.trim()))
        .transpose()
    else {
        return invalid_request(
            instance,
            "goal_impact must be an exact decimal string (0.1–1.0)",
        );
    };
    let pillar = match body.pillar.as_deref() {
        Some(raw) => match PillarKey::parse(raw) {
            Some(pillar) => Some(pillar),
            None => {
                return invalid_request(instance, format!("unknown pillar key '{}'", raw.trim()))
            }
        },
        None => None,
    };
    let command = ProposeCommand {
        source_module: body.source_module,
        title: body.title,
        profile,
        duration_minutes: body.duration_minutes.unwrap_or(DEFAULT_DURATION_MINUTES),
        goal_impact,
        pillar,
    };
    match supervisor.propose(user.user_id, command).await {
        Ok(outcome) => {
            let response = ProposalCreatedResponse::from(outcome);
            publish_proposal(&state, user.user_id, &response.proposal);
            (StatusCode::CREATED, Json(response)).into_response()
        }
        Err(error) => supervisor_problem(&error, instance),
    }
}

/// `GET /api/v1/calendar/proposals?status=`: list the user's proposals.
#[utoipa::path(
    get,
    tag = "Calendar",
    operation_id = "list_calendar_proposals",
    path = "/api/v1/calendar/proposals",
    security(("bearer" = [])),
    params(ProposalListQuery),
    responses(
        (status = 200, body = ProposalListResponse),
        (status = 400, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn list_proposals(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<ProposalListQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(supervisor) = state.calendar_supervisor() else {
        return supervisor_unavailable(instance);
    };
    let from = match query
        .from
        .as_deref()
        .map(str::trim)
        .filter(|v| !v.is_empty())
    {
        Some(raw) => match parse_proposal_bound(raw, false) {
            Ok(value) => Some(value),
            Err(detail) => return invalid_request(instance, detail),
        },
        None => None,
    };
    let to = match query.to.as_deref().map(str::trim).filter(|v| !v.is_empty()) {
        Some(raw) => match parse_proposal_bound(raw, true) {
            Ok(value) => Some(value),
            Err(detail) => return invalid_request(instance, detail),
        },
        None => None,
    };
    match supervisor
        .list_filtered(user.user_id, query.status.as_deref(), from, to)
        .await
    {
        Ok(proposals) => Json(ProposalListResponse {
            proposals: proposals.into_iter().map(ProposalDto::from).collect(),
        })
        .into_response(),
        Err(error) => supervisor_problem(&error, instance),
    }
}

/// `POST /api/v1/calendar/proposals/{proposal_id}/approve`: approve a
/// pending proposal and write the idempotent `[LifeOS]` event (AC2).
#[utoipa::path(
    post,
    tag = "Calendar",
    operation_id = "approve_calendar_proposal",
    path = "/api/v1/calendar/proposals/{proposal_id}/approve",
    security(("bearer" = [])),
    params(
        ("proposal_id" = String, Path, description = "Calendar proposal UUID"),
        ("Idempotency-Key" = String, Header, description = "Mandatory deduplication key (Doc 07 §3.1-3)")
    ),
    responses(
        (status = 200, body = ApproveProposalResponse),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 409, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn approve_proposal(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Path(proposal_id): Path<String>,
    user: AuthUser,
    headers: HeaderMap,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(supervisor) = state.calendar_supervisor() else {
        return supervisor_unavailable(instance);
    };
    let proposal_id = match parse_proposal_id(&proposal_id, &instance) {
        Ok(id) => id,
        Err(response) => return response,
    };
    if let Err(response) = idempotency_key(&headers, &instance) {
        return response;
    }
    match supervisor.approve(user.user_id, proposal_id).await {
        Ok(approved) => Json(ApproveProposalResponse::from(approved)).into_response(),
        Err(error) => supervisor_problem(&error, instance),
    }
}

/// `POST /api/v1/calendar/proposals/{proposal_id}/dismiss`: Level 1 card
/// `[Dismiss]`.
#[utoipa::path(
    post,
    tag = "Calendar",
    operation_id = "dismiss_calendar_proposal",
    path = "/api/v1/calendar/proposals/{proposal_id}/dismiss",
    security(("bearer" = [])),
    params(("proposal_id" = String, Path, description = "Calendar proposal UUID")),
    responses(
        (status = 200, body = ProposalDto),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 409, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn dismiss_proposal(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Path(proposal_id): Path<String>,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(supervisor) = state.calendar_supervisor() else {
        return supervisor_unavailable(instance);
    };
    let proposal_id = match parse_proposal_id(&proposal_id, &instance) {
        Ok(id) => id,
        Err(response) => return response,
    };
    match supervisor.dismiss(user.user_id, proposal_id).await {
        Ok(proposal) => Json(ProposalDto::from(proposal)).into_response(),
        Err(error) => supervisor_problem(&error, instance),
    }
}

/// `POST /api/v1/calendar/proposals/{proposal_id}/shift`: Level 1 card
/// `[Shift Time]` — re-scores to the next optimal slot.
#[utoipa::path(
    post,
    tag = "Calendar",
    operation_id = "shift_calendar_proposal",
    path = "/api/v1/calendar/proposals/{proposal_id}/shift",
    security(("bearer" = [])),
    params(("proposal_id" = String, Path, description = "Calendar proposal UUID")),
    responses(
        (status = 201, body = ShiftProposalResponse),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 409, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn shift_proposal(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Path(proposal_id): Path<String>,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(supervisor) = state.calendar_supervisor() else {
        return supervisor_unavailable(instance);
    };
    let proposal_id = match parse_proposal_id(&proposal_id, &instance) {
        Ok(id) => id,
        Err(response) => return response,
    };
    match supervisor.shift(user.user_id, proposal_id).await {
        Ok(shifted) => {
            let response = ShiftProposalResponse::from(shifted);
            publish_proposal(&state, user.user_id, &response.proposal);
            (StatusCode::CREATED, Json(response)).into_response()
        }
        Err(error) => supervisor_problem(&error, instance),
    }
}

/// `POST /api/v1/calendar/rebalance`: Level 3 Day Rebalance Plan on external
/// collision or Readiness < 50%.
#[utoipa::path(
    post,
    tag = "Calendar",
    operation_id = "rebalance_calendar_day",
    path = "/api/v1/calendar/rebalance",
    security(("bearer" = [])),
    request_body = RebalanceRequest,
    responses(
        (status = 200, body = RebalanceResponse),
        (status = 400, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn rebalance_day(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<RebalanceRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(supervisor) = state.calendar_supervisor() else {
        return supervisor_unavailable(instance);
    };
    let date = match body.date.as_deref() {
        Some(raw) => match NaiveDate::parse_from_str(raw.trim(), "%Y-%m-%d") {
            Ok(date) => Some(date),
            Err(_) => return invalid_request(instance, "date must be a YYYY-MM-DD local date"),
        },
        None => None,
    };
    match supervisor.rebalance(user.user_id, date).await {
        Ok(outcome) => {
            let response = RebalanceResponse::from(outcome);
            for shift in &response.shifts {
                publish_proposal(&state, user.user_id, &shift.proposal);
            }
            Json(response).into_response()
        }
        Err(error) => supervisor_problem(&error, instance),
    }
}

fn parse_proposal_bound(
    raw: &str,
    end_of_day: bool,
) -> Result<chrono::DateTime<chrono::Utc>, String> {
    if let Ok(parsed) = chrono::DateTime::parse_from_rfc3339(raw) {
        return Ok(parsed.with_timezone(&chrono::Utc));
    }
    if let Ok(date) = NaiveDate::parse_from_str(raw, "%Y-%m-%d") {
        let target = if end_of_day {
            date.succ_opt()
                .ok_or_else(|| "date is out of range".to_owned())?
        } else {
            date
        };
        return target
            .and_hms_opt(0, 0, 0)
            .map(|naive| naive.and_utc())
            .ok_or_else(|| "date is out of range".to_owned());
    }
    Err("from/to must be RFC 3339 timestamps or YYYY-MM-DD dates".to_owned())
}

/// `GET /api/v1/calendar/auto-rules` (A17): list opt-in protective rules.
#[utoipa::path(
    get,
    tag = "Calendar",
    operation_id = "list_calendar_auto_rules",
    path = "/api/v1/calendar/auto-rules",
    security(("bearer" = [])),
    responses(
        (status = 200, body = AutoRuleListResponse),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn list_auto_rules(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(supervisor) = state.calendar_supervisor() else {
        return supervisor_unavailable(instance);
    };
    match supervisor.list_auto_rules(user.user_id).await {
        Ok(rules) => Json(AutoRuleListResponse {
            rules: rules.into_iter().map(AutoRuleDto::from).collect(),
        })
        .into_response(),
        Err(error) => supervisor_problem(&error, instance),
    }
}

/// `PUT /api/v1/calendar/auto-rules` (A17): upsert one opt-in protective
/// auto rule. Only whitelisted protective categories are accepted.
#[utoipa::path(
    put,
    tag = "Calendar",
    operation_id = "upsert_calendar_auto_rule",
    path = "/api/v1/calendar/auto-rules",
    security(("bearer" = [])),
    request_body = UpsertAutoRuleRequest,
    responses(
        (status = 200, body = AutoRuleDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn upsert_auto_rule(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<UpsertAutoRuleRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(supervisor) = state.calendar_supervisor() else {
        return supervisor_unavailable(instance);
    };
    match supervisor
        .upsert_auto_rule(
            user.user_id,
            &body.rule_type,
            body.enabled,
            body.buffer_minutes,
        )
        .await
    {
        Ok(rule) => Json(AutoRuleDto::from(rule)).into_response(),
        Err(error) => supervisor_problem(&error, instance),
    }
}

/// `DELETE /api/v1/calendar/auto-rules/{rule_type}` (A17): remove one opt-in
/// protective auto rule.
#[utoipa::path(
    delete,
    tag = "Calendar",
    operation_id = "delete_calendar_auto_rule",
    path = "/api/v1/calendar/auto-rules/{rule_type}",
    security(("bearer" = [])),
    params(("rule_type" = String, Path, description = "Protective rule category")),
    responses(
        (status = 200, body = DeleteAutoRuleResponse),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn delete_auto_rule(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Path(rule_type): Path<String>,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(supervisor) = state.calendar_supervisor() else {
        return supervisor_unavailable(instance);
    };
    match supervisor.delete_auto_rule(user.user_id, &rule_type).await {
        Ok(true) => Json(DeleteAutoRuleResponse { deleted: true }).into_response(),
        Ok(false) => ProblemDetails::new(
            StatusCode::NOT_FOUND,
            "Not Found",
            "calendar auto rule not found",
            instance,
            "not_found",
        )
        .into_response(),
        Err(error) => supervisor_problem(&error, instance),
    }
}
