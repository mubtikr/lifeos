//! `/api/v1/horizon/dashboard` and `/api/v1/war-room/dashboard` handlers
//! (TASK-API-05): single-request aggregates for Horizon and the War Room.

use std::collections::BTreeMap;

use axum::extract::{OriginalUri, Query, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::routing::get;
use axum::{Json, Router};
use chrono::{DateTime, Duration, FixedOffset, NaiveDate, TimeZone, Utc};
use lifeos_application::connectors::{ExternalTaskFilter, TaskStatusFilter};
use lifeos_domain::time_focus::FilmstripRange;

use crate::ai_orchestrator::dto::{BriefingDto, WeeklyReviewDto};
use crate::ai_orchestrator::error::ai_problem;
use crate::auth::AuthUser;
use crate::calendar_supervisor::error::supervisor_problem;
use crate::connectors::calendar::dto::CalendarTimelineResponse;
use crate::connectors::calendar::error::calendar_problem;
use crate::connectors::dto::{ExternalTaskDto, ExternalTaskMetaDto, WorkspaceDto};
use crate::connectors::error::connector_problem;
use crate::dashboard::dto::{
    FocusBreakdownDto, HorizonDashboardResponse, HorizonQueuesDto, WarRoomDashboardResponse,
    WarRoomDayDto, WarRoomInspectorDto,
};
use crate::finance::error::finance_problem;
use crate::problem::ProblemDetails;
use crate::spiritual_relations::dto::PrayerSummaryResponse;
use crate::spiritual_relations::error::spiritual_problem;
use crate::time_focus::dto::{HighlightDto, LaserSessionDto, MemoryAnchorDto};
use crate::time_focus::error::time_focus_problem;
use crate::AppState;

/// Maximum ClickUp tasks returned in the War Room inspector first page.
const WAR_ROOM_CLICKUP_TASK_LIMIT: u32 = 25;
/// Maximum absolute UTC offset accepted for `tz_offset` (UTC-14..=UTC+14).
const MAX_TZ_OFFSET_MINUTES: i32 = 840;

/// Builds the `/api/v1` aggregate dashboard sub-router.
pub fn dashboard_routes() -> Router<AppState> {
    Router::new()
        .route("/horizon/dashboard", get(horizon_dashboard))
        .route("/war-room/dashboard", get(war_room_dashboard))
}

/// A 503 envelope used when a required subsystem service is not wired.
fn dashboard_unavailable(instance: String, missing: &str) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        format!("{missing} services are not configured on this instance"),
        instance,
        "dashboard_unavailable",
    )
    .into_response()
}

fn invalid_query(instance: &str, detail: &str) -> Response {
    ProblemDetails::new(
        StatusCode::BAD_REQUEST,
        "Bad Request",
        detail,
        instance.to_owned(),
        "invalid_request",
    )
    .into_response()
}

fn parse_optional_date(
    params: &BTreeMap<String, String>,
    field: &str,
    instance: &str,
) -> Result<Option<NaiveDate>, Response> {
    match params.get(field).map(String::as_str).map(str::trim) {
        None | Some("") => Ok(None),
        Some(raw) => raw
            .parse::<NaiveDate>()
            .map(Some)
            .map_err(|_| invalid_query(instance, &format!("{field} must be a YYYY-MM-DD date"))),
    }
}

fn parse_tz_offset(params: &BTreeMap<String, String>, instance: &str) -> Result<i32, Response> {
    let raw = match params.get("tz_offset").map(String::as_str).map(str::trim) {
        None | Some("") => return Ok(0),
        Some(raw) => raw,
    };
    let minutes = raw.parse::<i32>().map_err(|_| {
        invalid_query(
            instance,
            "tz_offset must be an integer UTC offset in minutes (e.g. 120 or -300)",
        )
    })?;
    if !(-MAX_TZ_OFFSET_MINUTES..=MAX_TZ_OFFSET_MINUTES).contains(&minutes) {
        return Err(invalid_query(
            instance,
            "tz_offset must be between -840 and 840 minutes",
        ));
    }
    Ok(minutes)
}

/// Converts a local calendar day in `tz_offset_minutes` to a `[start, end)`
/// UTC window.
fn local_day_bounds(
    date: NaiveDate,
    tz_offset_minutes: i32,
) -> Option<(DateTime<Utc>, DateTime<Utc>)> {
    let offset = FixedOffset::east_opt(tz_offset_minutes.checked_mul(60)?)?;
    let start_local = date.and_hms_opt(0, 0, 0)?;
    let end_local = date.succ_opt()?.and_hms_opt(0, 0, 0)?;
    let start = offset
        .from_local_datetime(&start_local)
        .single()?
        .with_timezone(&Utc);
    let end = offset
        .from_local_datetime(&end_local)
        .single()?
        .with_timezone(&Utc);
    Some((start, end))
}

fn proposal_count(count: usize) -> u64 {
    u64::try_from(count).unwrap_or(u64::MAX)
}

/// `GET /api/v1/horizon/dashboard?date=&tz_offset=`: Horizon aggregate.
#[utoipa::path(
    get,
    tag = "Dashboards",
    operation_id = "get_horizon_dashboard",
    path = "/api/v1/horizon/dashboard",
    security(("bearer" = [])),
    params(
        ("date" = Option<String>, Query, description = "Calendar day in YYYY-MM-DD form; defaults to today in the user's timezone"),
        ("tz_offset" = Option<i32>, Query, description = "Client UTC offset in minutes, east-positive (-840..=840); defaults to 0 (UTC). Bounds the calendar-day window")
    ),
    responses(
        (status = 200, body = HorizonDashboardResponse),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn horizon_dashboard(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(params): Query<BTreeMap<String, String>>,
) -> Response {
    let instance = uri.path().to_owned();
    let (
        Some(connectors),
        Some(calendar),
        Some(telemetry),
        Some(spiritual),
        Some(supervisor),
        Some(finance),
    ) = (
        state.connectors(),
        state.calendar(),
        state.telemetry(),
        state.spiritual_relations(),
        state.calendar_supervisor(),
        state.finance(),
    )
    else {
        return dashboard_unavailable(
            instance,
            "connector, calendar, telemetry, spiritual, supervisor and finance",
        );
    };
    let date = match parse_optional_date(&params, "date", &instance) {
        Ok(date) => date,
        Err(response) => return response,
    };
    let tz_offset_minutes = match parse_tz_offset(&params, &instance) {
        Ok(offset) => offset,
        Err(response) => return response,
    };
    let summary = match telemetry.summary(user.user_id, date).await {
        Ok(view) => view,
        Err(error) => return time_focus_problem(&error, instance),
    };
    let resolved = summary.date;
    let Some((start, end)) = local_day_bounds(resolved, tz_offset_minutes) else {
        return invalid_query(
            &instance,
            "the requested date and tz_offset do not form a valid local day",
        );
    };
    let (workspaces, timeline, prayer, proposals, pending_triage) = tokio::join!(
        connectors.list_workspaces(user.user_id),
        calendar.timeline(user.user_id, start, end),
        spiritual.prayer_summary(user.user_id, resolved, resolved),
        supervisor.list_filtered(user.user_id, Some("pending"), None, None),
        finance.pending_triage_count(user.user_id),
    );
    let workspaces = match workspaces {
        Ok(workspaces) => workspaces,
        Err(error) => return connector_problem(&error, instance),
    };
    let timeline = match timeline {
        Ok(timeline) => timeline,
        Err(error) => return calendar_problem(&error, instance),
    };
    let prayer = match prayer {
        Ok(prayer) => prayer,
        Err(error) => return spiritual_problem(&error, instance),
    };
    let proposals_count = match proposals {
        Ok(proposals) => proposal_count(proposals.len()),
        Err(error) => return supervisor_problem(&error, instance),
    };
    let pending_triage = match pending_triage {
        Ok(count) => count,
        Err(error) => return finance_problem(&error, instance),
    };
    let telemetry_dto = FocusBreakdownDto::from(&summary);
    let highlight = summary.highlight.clone().map(HighlightDto::from);
    let laser = summary.laser.clone().map(LaserSessionDto::from);
    let prayer_dto = PrayerSummaryResponse::from(&prayer);
    Json(HorizonDashboardResponse {
        generated_at: Utc::now(),
        date: resolved,
        tz_offset_minutes,
        connectors: workspaces.into_iter().map(WorkspaceDto::from).collect(),
        calendar: CalendarTimelineResponse::from(timeline),
        highlight,
        prayer: prayer_dto,
        queues: HorizonQueuesDto { pending_triage },
        telemetry: telemetry_dto,
        laser,
        proposals_count,
    })
    .into_response()
}

/// `GET /api/v1/war-room/dashboard?week_end=`: War Room aggregate.
#[utoipa::path(
    get,
    tag = "Dashboards",
    operation_id = "get_war_room_dashboard",
    path = "/api/v1/war-room/dashboard",
    security(("bearer" = [])),
    params(
        ("week_end" = Option<String>, Query, description = "Last calendar day of the seven-day window (YYYY-MM-DD); defaults to today in the user's timezone and cannot be in the future")
    ),
    responses(
        (status = 200, body = WarRoomDashboardResponse),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
#[allow(clippy::too_many_lines)] // linear dashboard aggregation flow
pub async fn war_room_dashboard(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(params): Query<BTreeMap<String, String>>,
) -> Response {
    let instance = uri.path().to_owned();
    let (Some(telemetry), Some(supervisor), Some(time_focus), Some(connectors)) = (
        state.telemetry(),
        state.calendar_supervisor(),
        state.time_focus(),
        state.connectors(),
    ) else {
        return dashboard_unavailable(instance, "telemetry, supervisor, time/focus and connector");
    };
    let requested_end = match parse_optional_date(&params, "week_end", &instance) {
        Ok(date) => date,
        Err(response) => return response,
    };
    let today_view = match telemetry.summary(user.user_id, None).await {
        Ok(view) => view,
        Err(error) => return time_focus_problem(&error, instance),
    };
    let today = today_view.date;
    let week_end = requested_end.unwrap_or(today);
    if week_end > today {
        return invalid_query(&instance, "week_end cannot be in the future");
    }
    let week_start = week_end - Duration::days(6);
    let mut days = Vec::with_capacity(7);
    for offset in 0..7 {
        let day = week_start + Duration::days(offset);
        let view = if day == today {
            today_view.clone()
        } else {
            match telemetry.summary(user.user_id, Some(day)).await {
                Ok(view) => view,
                Err(error) => return time_focus_problem(&error, instance),
            }
        };
        days.push(WarRoomDayDto {
            date: day,
            telemetry: FocusBreakdownDto::from(&view),
            highlight: view.highlight.map(HighlightDto::from),
        });
    }
    let proposals_pending = match supervisor
        .list_filtered(user.user_id, Some("pending"), None, None)
        .await
    {
        Ok(proposals) => proposal_count(proposals.len()),
        Err(error) => return supervisor_problem(&error, instance),
    };
    let linked_notes = match time_focus
        .filmstrip(user.user_id, FilmstripRange::Week, Some(week_end))
        .await
    {
        Ok(strip) => strip
            .slots
            .into_iter()
            .filter_map(|slot| slot.anchor)
            .map(MemoryAnchorDto::from)
            .collect(),
        Err(error) => return time_focus_problem(&error, instance),
    };
    let filter = ExternalTaskFilter {
        workspace_tag: None,
        status: TaskStatusFilter::Open,
        due_before: None,
        limit: WAR_ROOM_CLICKUP_TASK_LIMIT,
        cursor: None,
    };
    let (clickup_tasks, clickup_tasks_meta, clickup_tasks_next_cursor) =
        match connectors.list_tasks_filtered(user.user_id, filter).await {
            Ok(page) => (
                page.tasks.into_iter().map(ExternalTaskDto::from).collect(),
                ExternalTaskMetaDto {
                    total_open: page.total_open,
                    total_done: page.total_done,
                },
                page.next_cursor,
            ),
            Err(error) => return connector_problem(&error, instance),
        };
    let (briefing, latest_review) = if let Some(ai) = state.ai_orchestrator() {
        let briefing = match ai.cached_briefing(user.user_id, week_end).await {
            Ok(record) => record.map(|record| BriefingDto::new(&record, true)),
            Err(error) => return ai_problem(&error, instance),
        };
        let latest_review = match ai.latest_weekly_review(user.user_id).await {
            Ok(record) => record.map(|record| WeeklyReviewDto::from_record(&record)),
            Err(error) => return ai_problem(&error, instance),
        };
        (briefing, latest_review)
    } else {
        (None, None)
    };
    Json(WarRoomDashboardResponse {
        generated_at: Utc::now(),
        week_start,
        week_end,
        days,
        proposals_pending,
        inspector: WarRoomInspectorDto {
            briefing,
            latest_review,
            linked_notes,
            clickup_tasks,
            clickup_tasks_meta,
            clickup_tasks_next_cursor,
        },
    })
    .into_response()
}
