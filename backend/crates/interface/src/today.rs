//! `/api/v1/today` and `/api/v1/modules/summary` aggregates (T-API-01).

use axum::extract::{OriginalUri, Query, State};
use axum::http::{header, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::get;
use axum::Json;
use chrono::Utc;
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

use crate::account::{account_problem, account_unavailable, parse_date_param};
use crate::auth::AuthUser;
use crate::problem::ProblemDetails;
use crate::AppState;

/// Builds the `/api/v1/today` + `/api/v1/modules` sub-router.
pub fn routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route("/today", get(get_today))
        .route("/modules/summary", get(modules_summary))
}

/// Optional `date=YYYY-MM-DD` query parameter.
#[derive(Debug, Deserialize)]
pub struct DateQuery {
    /// Local date (`YYYY-MM-DD`); defaults to today in the account timezone.
    pub date: Option<String>,
}

/// `GET /api/v1/today?date=YYYY-MM-DD`: Today cockpit aggregate.
#[utoipa::path(
    get,
    tag = "Today",
    operation_id = "today_get",
    path = "/api/v1/today",
    security(("bearer" = [])),
    params(("date" = Option<String>, Query, description = "Local date `YYYY-MM-DD`; defaults to the account timezone today")),
    responses(
        (status = 200, body = TodayResponse),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn get_today(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Query(query): Query<DateQuery>,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(account) = state.account() else {
        return account_unavailable(instance);
    };
    let date = match parse_date_param(&instance, "date", query.date.as_deref()) {
        Ok(date) => date,
        Err(response) => return response,
    };
    match account.today(user.user_id, date, Utc::now()).await {
        Ok(view) => {
            let snapshot = view.snapshot;
            let evening_closed = snapshot
                .highlight
                .as_ref()
                .is_some_and(|highlight| highlight.status == "completed");
            let mut triage = Vec::new();
            if snapshot.pending_transactions > 0 {
                triage.push(TriageItemDto {
                    id: "finance_pending_review".to_owned(),
                    kind: "finance_triage".to_owned(),
                    title: "Pending transactions".to_owned(),
                    detail: Some("Transactions awaiting triage".to_owned()),
                    count: snapshot.pending_transactions,
                    deep_link: "/finance/triage".to_owned(),
                });
            }
            if snapshot.pending_proposals > 0 {
                triage.push(TriageItemDto {
                    id: "calendar_proposals".to_owned(),
                    kind: "calendar_proposals".to_owned(),
                    title: "Calendar proposals".to_owned(),
                    detail: Some("Proposals awaiting a decision".to_owned()),
                    count: snapshot.pending_proposals,
                    deep_link: "/horizon/proposals".to_owned(),
                });
            }
            let response = TodayResponse {
                date: view.date.format("%Y-%m-%d").to_string(),
                highlight: snapshot.highlight.map(|highlight| TodayHighlightDto {
                    id: highlight.id,
                    title: highlight.title,
                    category: highlight.category,
                    scheduled_start: highlight.scheduled_start.map(|at| at.to_rfc3339()),
                    scheduled_end: highlight.scheduled_end.map(|at| at.to_rfc3339()),
                    status: highlight.status,
                }),
                evening_closed,
                memory_anchor: snapshot.memory_anchor.map(|anchor| TodayAnchorDto {
                    id: anchor.id,
                    sentence: anchor.sentence,
                    energy_rating: anchor.energy_rating,
                    focus_rating: anchor.focus_rating,
                }),
                triage,
                next_up: snapshot
                    .next_up
                    .into_iter()
                    .map(|item| NextUpDto {
                        id: item.id,
                        title: item.title,
                        starts_at: item.starts_at.to_rfc3339(),
                        ends_at: item.ends_at.map(|at| at.to_rfc3339()),
                        source: item.source,
                    })
                    .collect(),
                habits: snapshot
                    .habits
                    .into_iter()
                    .map(|habit| TodayHabitDto {
                        habit_id: habit.habit_id,
                        title: habit.title,
                        pillar_key: habit.pillar_key,
                        done_today: habit.done_today,
                        momentum_score: habit.momentum_score,
                    })
                    .collect(),
            };
            (
                StatusCode::OK,
                [(header::CACHE_CONTROL, "no-store")],
                Json(response),
            )
                .into_response()
        }
        Err(error) => account_problem(&error, instance),
    }
}

/// `GET /api/v1/modules/summary?date=YYYY-MM-DD`: Pulse module counters.
#[utoipa::path(
    get,
    tag = "Today",
    operation_id = "modules_summary_get",
    path = "/api/v1/modules/summary",
    security(("bearer" = [])),
    params(("date" = Option<String>, Query, description = "Local date `YYYY-MM-DD`; defaults to the account timezone today")),
    responses(
        (status = 200, body = ModulesSummaryResponse),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn modules_summary(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Query(query): Query<DateQuery>,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(account) = state.account() else {
        return account_unavailable(instance);
    };
    let date = match parse_date_param(&instance, "date", query.date.as_deref()) {
        Ok(date) => date,
        Err(response) => return response,
    };
    match account
        .modules_summary(user.user_id, date, Utc::now())
        .await
    {
        Ok(view) => {
            let record = view.record;
            (
                StatusCode::OK,
                [(header::CACHE_CONTROL, "no-store")],
                Json(ModulesSummaryResponse {
                    date: view.date.format("%Y-%m-%d").to_string(),
                    finance: FinanceModuleDto {
                        pending_review_count: record.pending_transactions,
                    },
                    deen: DeenModuleDto {
                        prayer_logs_today: record.prayer_logs_today,
                    },
                    habits: HabitsModuleDto {
                        total: record.habits_total,
                        done_today: record.habits_done_today,
                        average_momentum: record.average_momentum,
                    },
                    knowledge: KnowledgeModuleDto {
                        reading_now_count: record.reading_now_count,
                        reading_now_title: record.reading_now_title,
                    },
                    subscriptions: SubscriptionsModuleDto {
                        renewal_count: record.renewal_count,
                    },
                    calendar: CalendarModuleDto {
                        pending_proposals_count: record.pending_proposals,
                    },
                }),
            )
                .into_response()
        }
        Err(error) => account_problem(&error, instance),
    }
}

/// `GET /api/v1/today` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct TodayResponse {
    /// Resolved local date (`YYYY-MM-DD`).
    pub date: String,
    /// Today's Highlight, when set.
    pub highlight: Option<TodayHighlightDto>,
    /// True once today's Highlight is completed.
    pub evening_closed: bool,
    /// Today's Evening Memory Anchor, when set.
    pub memory_anchor: Option<TodayAnchorDto>,
    /// Pending triage groups (only non-zero counts are returned).
    pub triage: Vec<TriageItemDto>,
    /// Upcoming tasks and approved calendar blocks, soonest first.
    pub next_up: Vec<NextUpDto>,
    /// Habits with today's completion state.
    pub habits: Vec<TodayHabitDto>,
}

/// Highlight projection in Today.
#[derive(Debug, Serialize, ToSchema)]
pub struct TodayHighlightDto {
    /// Highlight id.
    pub id: Uuid,
    /// Title.
    pub title: String,
    /// `urgency`, `satisfaction` or `joy`.
    pub category: String,
    /// ISO-8601 planned start.
    pub scheduled_start: Option<String>,
    /// ISO-8601 planned end.
    pub scheduled_end: Option<String>,
    /// `locked` or `completed`.
    pub status: String,
}

/// Memory-anchor projection in Today.
#[derive(Debug, Serialize, ToSchema)]
pub struct TodayAnchorDto {
    /// Anchor id.
    pub id: Uuid,
    /// One-sentence memory.
    pub sentence: String,
    /// Optional 1..=5 energy rating.
    pub energy_rating: Option<i16>,
    /// Optional 1..=5 focus rating.
    pub focus_rating: Option<i16>,
}

/// One triage counter group in Today.
#[derive(Debug, Serialize, ToSchema)]
pub struct TriageItemDto {
    /// Stable group id.
    pub id: String,
    /// Machine kind (`finance_triage`, `calendar_proposals`, ...).
    pub kind: String,
    /// Short label clients can replace with a localized mapping.
    pub title: String,
    /// Optional secondary line.
    pub detail: Option<String>,
    /// Number of items awaiting triage.
    pub count: i64,
    /// Deep link into the owning module.
    pub deep_link: String,
}

/// One upcoming entry in Today's "Next up" list.
#[derive(Debug, Serialize, ToSchema)]
pub struct NextUpDto {
    /// Source row id.
    pub id: Uuid,
    /// Title.
    pub title: String,
    /// ISO-8601 start/due timestamp.
    pub starts_at: String,
    /// ISO-8601 end timestamp, when known.
    pub ends_at: Option<String>,
    /// `clickup` or `calendar`.
    pub source: String,
}

/// One habit row in Today.
#[derive(Debug, Serialize, ToSchema)]
pub struct TodayHabitDto {
    /// Habit id.
    pub habit_id: Uuid,
    /// Habit title.
    pub title: String,
    /// Owning pillar key.
    pub pillar_key: String,
    /// True when logged `done` for the requested date.
    pub done_today: bool,
    /// Momentum score (two-decimal string).
    pub momentum_score: String,
}

/// `GET /api/v1/modules/summary` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct ModulesSummaryResponse {
    /// Resolved local date (`YYYY-MM-DD`).
    pub date: String,
    /// Finance module counters.
    pub finance: FinanceModuleDto,
    /// Deen/prayer module counters.
    pub deen: DeenModuleDto,
    /// Habits module counters.
    pub habits: HabitsModuleDto,
    /// Knowledge module counters.
    pub knowledge: KnowledgeModuleDto,
    /// Subscriptions module counters.
    pub subscriptions: SubscriptionsModuleDto,
    /// Calendar module counters.
    pub calendar: CalendarModuleDto,
}

/// Finance counters.
#[derive(Debug, Serialize, ToSchema)]
pub struct FinanceModuleDto {
    /// Transactions awaiting triage.
    pub pending_review_count: i64,
}

/// Deen counters.
#[derive(Debug, Serialize, ToSchema)]
pub struct DeenModuleDto {
    /// Prayer logs recorded for the date.
    pub prayer_logs_today: i64,
}

/// Habits counters.
#[derive(Debug, Serialize, ToSchema)]
pub struct HabitsModuleDto {
    /// Total habits.
    pub total: i64,
    /// Habits completed for the date.
    pub done_today: i64,
    /// Mean momentum score (two-decimal string), when any habit exists.
    pub average_momentum: Option<String>,
}

/// Knowledge counters.
#[derive(Debug, Serialize, ToSchema)]
pub struct KnowledgeModuleDto {
    /// In-progress knowledge items.
    pub reading_now_count: i64,
    /// Title of the most recently touched in-progress item.
    pub reading_now_title: Option<String>,
}

/// Subscriptions counters.
#[derive(Debug, Serialize, ToSchema)]
pub struct SubscriptionsModuleDto {
    /// Active subscriptions renewing within 30 days.
    pub renewal_count: i64,
}

/// Calendar counters.
#[derive(Debug, Serialize, ToSchema)]
pub struct CalendarModuleDto {
    /// Calendar proposals awaiting a decision.
    pub pending_proposals_count: i64,
}
