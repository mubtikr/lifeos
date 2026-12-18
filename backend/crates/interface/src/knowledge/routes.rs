//! `/api/v1/knowledge/*` handlers: owned resources CRUD ranked by Goal
//! Relevance Score, experiment converter, subscriptions intelligence and the
//! 4-tier acquisition waterfall (TASK-402A, Doc 07 §3.1).

use std::str::FromStr;

use axum::extract::{OriginalUri, Path, Query, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::routing::post;
use axum::{Json, Router};
use chrono::NaiveDate;
use lifeos_application::knowledge::ports::ItemSort;
use lifeos_application::knowledge::service::{
    ConvertExperimentCommand, CreateItemCommand, ListItemsCommand, RegisterSubscriptionCommand,
    UpdateItemCommand, UpdateSubscriptionCommand,
};
use lifeos_domain::finance::money::Currency;
use lifeos_domain::knowledge::experiment::ExperimentTarget;
use lifeos_domain::knowledge::item::ItemType;
use lifeos_domain::knowledge::KnowledgeError;
use rust_decimal::Decimal;
use utoipa::ToSchema;
use uuid::Uuid;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::knowledge::dto::{
    AcquireResearchRequest, AcquireResearchResponse, AddChunkRequest, CatalogItemDto, ChunkDto,
    ConvertExperimentRequest, ConvertExperimentResponse, CreateItemRequest, ExperimentDto,
    ItemDetailDto, ItemDto, ListItemsResponse, RegisterSubscriptionRequest, SubscriptionDto,
    SubscriptionSummaryDto, SyncResponse, UpdateItemRequest, UpdateSubscriptionRequest,
};
use crate::knowledge::error::{knowledge_problem, knowledge_unavailable};
use crate::AppState;

/// Query parameters for the owned-resource listing.
#[derive(Debug, serde::Deserialize, ToSchema, utoipa::IntoParams)]
pub struct ListItemsQuery {
    /// Optional free-text search over title, author, ISBN and topics (≤200 chars).
    pub q: Option<String>,
    /// Optional `book` / `course` / `playlist` / `article` / `skill` filter.
    pub item_type: Option<String>,
    /// Optional taxonomy category filter.
    pub primary_category_id: Option<Uuid>,
    /// Sort order: `relevance` (default), `progress`, `updated` or `title`.
    pub sort: Option<String>,
    /// Page size 1–100 (default 20).
    pub limit: Option<String>,
    /// Opaque cursor returned as `next_cursor` by the previous page.
    pub cursor: Option<String>,
}

/// Builds the `/api/v1` knowledge sub-router.
pub fn knowledge_routes() -> Router<AppState> {
    Router::new()
        .route(
            "/knowledge/items",
            axum::routing::get(list_items).post(create_item),
        )
        .route(
            "/knowledge/items/{item_id}",
            axum::routing::get(get_item)
                .patch(update_item)
                .delete(delete_item),
        )
        .route(
            "/knowledge/items/{item_id}/chunks",
            axum::routing::get(list_chunks).post(add_chunk),
        )
        .route(
            "/knowledge/experiments",
            axum::routing::get(list_experiments).post(convert_experiment),
        )
        .route(
            "/knowledge/subscriptions",
            axum::routing::get(list_subscriptions).post(register_subscription),
        )
        .route("/knowledge/subscriptions/sync", post(sync_subscriptions))
        .route(
            "/knowledge/subscriptions/{subscription_id}",
            axum::routing::patch(update_subscription),
        )
        .route(
            "/knowledge/subscriptions/{subscription_id}/catalog",
            axum::routing::get(get_subscription_catalog),
        )
        .route(
            "/knowledge/subscriptions/{subscription_id}/catalog/retry",
            post(retry_subscription_catalog),
        )
        .route("/knowledge/acquire-research", post(acquire_research))
}

fn parse_decimal(raw: &str, field: &str) -> Result<Decimal, KnowledgeError> {
    Decimal::from_str(raw.trim().replace(',', "").as_str())
        .map_err(|_| KnowledgeError::Validation(format!("{field} must be a decimal string")))
}

fn parse_date(raw: &str, field: &str) -> Result<NaiveDate, KnowledgeError> {
    NaiveDate::parse_from_str(raw.trim(), "%Y-%m-%d")
        .map_err(|_| KnowledgeError::Validation(format!("{field} must be a YYYY-MM-DD date")))
}

fn parse_item_type(raw: &str) -> Result<ItemType, KnowledgeError> {
    ItemType::parse(raw).ok_or_else(|| {
        KnowledgeError::Validation(format!(
            "item_type must be one of: book, course, playlist, article, skill (got {})",
            raw.trim()
        ))
    })
}

fn parse_currency(raw: Option<&str>) -> Result<Currency, KnowledgeError> {
    match raw {
        Some(value) => Currency::parse_char3(value)
            .map_err(|error| KnowledgeError::Validation(error.to_string())),
        None => Ok(Currency::default_egp()),
    }
}

/// `POST /api/v1/knowledge/items`: create an owned resource.
#[utoipa::path(
    post,
    tag = "Knowledge",
    operation_id = "knowledge_create_item",
    path = "/api/v1/knowledge/items",
    security(("bearer" = [])),
    request_body = CreateItemRequest,
    responses(
        (status = 201, body = ItemDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn create_item(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CreateItemRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    let item_type = match parse_item_type(&body.item_type) {
        Ok(item_type) => item_type,
        Err(error) => return knowledge_problem(&error, instance),
    };
    let progress_pct = match body.progress_pct.as_deref() {
        Some(raw) => match parse_decimal(raw, "progress_pct") {
            Ok(value) => value,
            Err(error) => return knowledge_problem(&error, instance),
        },
        None => Decimal::ZERO,
    };
    let estimated_hours = match body.estimated_hours.as_deref() {
        Some(raw) if !raw.trim().is_empty() => match parse_decimal(raw, "estimated_hours") {
            Ok(value) => Some(value),
            Err(error) => return knowledge_problem(&error, instance),
        },
        _ => None,
    };
    match service
        .create_item(
            user.user_id,
            CreateItemCommand {
                primary_category_id: body.primary_category_id,
                item_type,
                title: body.title,
                topics: body.topics,
                progress_pct,
                isbn: body.isbn,
                url: body.url,
                author: body.author,
                total_pages: body.total_pages,
                estimated_hours,
                cover_url: body.cover_url,
            },
        )
        .await
    {
        Ok(item) => (StatusCode::CREATED, Json(ItemDto::from(&item))).into_response(),
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `GET /api/v1/knowledge/items`: list owned resources ranked by Goal
/// Relevance Score.
#[utoipa::path(
    get,
    tag = "Knowledge",
    operation_id = "knowledge_list_items",
    path = "/api/v1/knowledge/items",
    security(("bearer" = [])),
    params(ListItemsQuery),
    responses(
        (status = 200, body = ListItemsResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_items(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<ListItemsQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    let item_type = match query.item_type.as_deref() {
        Some(raw) => match parse_item_type(raw) {
            Ok(item_type) => Some(item_type),
            Err(error) => return knowledge_problem(&error, instance),
        },
        None => None,
    };
    let sort = match query.sort.as_deref() {
        Some(raw) => {
            if let Some(sort) = ItemSort::parse(raw) {
                sort
            } else {
                let error = KnowledgeError::Validation(
                    "sort must be relevance, progress, updated or title".to_owned(),
                );
                return knowledge_problem(&error, instance);
            }
        }
        None => ItemSort::Relevance,
    };
    let limit = match query.limit.as_deref() {
        Some(raw) => {
            if let Ok(limit) = raw.trim().parse::<u32>() {
                Some(limit)
            } else {
                let error = KnowledgeError::Validation(
                    "limit must be an integer between 1 and 100".to_owned(),
                );
                return knowledge_problem(&error, instance);
            }
        }
        None => None,
    };
    match service
        .list_items(
            user.user_id,
            ListItemsCommand {
                q: query.q,
                item_type,
                primary_category_id: query.primary_category_id,
                sort,
                limit,
                cursor: query.cursor,
            },
        )
        .await
    {
        Ok(page) => Json(ListItemsResponse {
            items: page.items.iter().map(ItemDto::from).collect(),
            next_cursor: page.next_cursor,
        })
        .into_response(),
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `GET /api/v1/knowledge/items/{item_id}`: one owned resource.
#[utoipa::path(
    get,
    tag = "Knowledge",
    operation_id = "knowledge_get_item",
    path = "/api/v1/knowledge/items/{item_id}",
    security(("bearer" = [])),
    params(("item_id" = Uuid, Path, description = "Knowledge item UUID")),
    responses(
        (status = 200, body = ItemDetailDto),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_item(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(item_id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    match service.get_item(user.user_id, item_id).await {
        Ok(item) => match service.list_chunks(user.user_id, item_id).await {
            Ok(chunks) => Json(ItemDetailDto {
                item: ItemDto::from(&item),
                chunks: chunks.iter().map(ChunkDto::from).collect(),
            })
            .into_response(),
            Err(error) => knowledge_problem(&error, instance),
        },
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `PATCH /api/v1/knowledge/items/{item_id}`: partial update.
#[utoipa::path(
    patch,
    tag = "Knowledge",
    operation_id = "knowledge_update_item",
    path = "/api/v1/knowledge/items/{item_id}",
    security(("bearer" = [])),
    request_body = UpdateItemRequest,
    params(("item_id" = Uuid, Path, description = "Knowledge item UUID")),
    responses(
        (status = 200, body = ItemDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn update_item(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(item_id): Path<Uuid>,
    ApiJson(body): ApiJson<UpdateItemRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    let progress_pct = match body.progress_pct.as_deref() {
        Some(raw) => match parse_decimal(raw, "progress_pct") {
            Ok(value) => Some(value),
            Err(error) => return knowledge_problem(&error, instance),
        },
        None => None,
    };
    let primary_category_id = if body.clear_primary_category {
        Some(None)
    } else {
        body.primary_category_id.map(Some)
    };
    let estimated_hours = match body.estimated_hours {
        Some(Some(raw)) if raw.trim().is_empty() => Some(None),
        Some(Some(raw)) => match parse_decimal(&raw, "estimated_hours") {
            Ok(value) => Some(Some(value)),
            Err(error) => return knowledge_problem(&error, instance),
        },
        Some(None) => Some(None),
        None => None,
    };
    match service
        .update_item(
            user.user_id,
            item_id,
            UpdateItemCommand {
                title: body.title,
                topics: body.topics,
                progress_pct,
                primary_category_id,
                isbn: body.isbn,
                url: body.url,
                author: body.author,
                total_pages: body.total_pages,
                estimated_hours,
                cover_url: body.cover_url,
                current_chapter: body.current_chapter,
            },
        )
        .await
    {
        Ok(item) => Json(ItemDto::from(&item)).into_response(),
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `DELETE /api/v1/knowledge/items/{item_id}`: delete an owned resource.
#[utoipa::path(
    delete,
    tag = "Knowledge",
    operation_id = "knowledge_delete_item",
    path = "/api/v1/knowledge/items/{item_id}",
    security(("bearer" = [])),
    params(("item_id" = Uuid, Path, description = "Knowledge item UUID")),
    responses(
        (status = 204, description = "Deleted"),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn delete_item(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(item_id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    match service.delete_item(user.user_id, item_id).await {
        Ok(_) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `POST /api/v1/knowledge/items/{item_id}/chunks`: append chapter/note text
/// for Tier-1 RAG.
#[utoipa::path(
    post,
    tag = "Knowledge",
    operation_id = "knowledge_add_chunk",
    path = "/api/v1/knowledge/items/{item_id}/chunks",
    security(("bearer" = [])),
    request_body = AddChunkRequest,
    params(("item_id" = Uuid, Path, description = "Knowledge item UUID")),
    responses(
        (status = 201, body = ChunkDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn add_chunk(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(item_id): Path<Uuid>,
    ApiJson(body): ApiJson<AddChunkRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    match service
        .add_chunk(user.user_id, item_id, &body.content)
        .await
    {
        Ok(chunk) => (StatusCode::CREATED, Json(ChunkDto::from(&chunk))).into_response(),
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `GET /api/v1/knowledge/items/{item_id}/chunks`: list chapter notes and
/// highlights for one owned resource.
#[utoipa::path(
    get,
    tag = "Knowledge",
    operation_id = "knowledge_list_chunks",
    path = "/api/v1/knowledge/items/{item_id}/chunks",
    security(("bearer" = [])),
    params(("item_id" = Uuid, Path, description = "Knowledge item UUID")),
    responses(
        (status = 200, body = Vec<ChunkDto>),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_chunks(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(item_id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    match service.list_chunks(user.user_id, item_id).await {
        Ok(chunks) => {
            Json(chunks.iter().map(ChunkDto::from).collect::<Vec<ChunkDto>>()).into_response()
        }
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `POST /api/v1/knowledge/experiments`: convert a finished chapter/course
/// into a 7-day experiment [A], Module 3 micro-habit [B] or private ClickUp
/// task [C].
#[utoipa::path(
    post,
    tag = "Knowledge",
    operation_id = "knowledge_convert_experiment",
    path = "/api/v1/knowledge/experiments",
    security(("bearer" = [])),
    request_body = ConvertExperimentRequest,
    responses(
        (status = 201, body = ConvertExperimentResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 409, body = crate::problem::ProblemDetails)
    )
)]
pub async fn convert_experiment(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<ConvertExperimentRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    let Some(target) = ExperimentTarget::parse(&body.target) else {
        let error = KnowledgeError::Validation(format!(
            "target must be seven_day_experiment, micro_habit or clickup_task (got {})",
            body.target.trim()
        ));
        return knowledge_problem(&error, instance);
    };
    match service
        .convert_experiment(
            user.user_id,
            ConvertExperimentCommand {
                knowledge_item_id: body.knowledge_item_id,
                target,
                title: body.title,
                notes: body.notes,
            },
        )
        .await
    {
        Ok(outcome) => (
            StatusCode::CREATED,
            Json(ConvertExperimentResponse::from(&outcome)),
        )
            .into_response(),
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `GET /api/v1/knowledge/experiments`: list converted experiments.
#[utoipa::path(
    get,
    tag = "Knowledge",
    operation_id = "knowledge_list_experiments",
    path = "/api/v1/knowledge/experiments",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<ExperimentDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_experiments(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    match service.list_experiments(user.user_id).await {
        Ok(experiments) => Json(
            experiments
                .iter()
                .map(ExperimentDto::from)
                .collect::<Vec<ExperimentDto>>(),
        )
        .into_response(),
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `GET /api/v1/knowledge/subscriptions`: active subscriptions with usage
/// minutes and catalog counts.
#[utoipa::path(
    get,
    tag = "Knowledge",
    operation_id = "knowledge_list_subscriptions",
    path = "/api/v1/knowledge/subscriptions",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<SubscriptionSummaryDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_subscriptions(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    match service.list_subscriptions(user.user_id).await {
        Ok(summaries) => Json(
            summaries
                .iter()
                .map(SubscriptionSummaryDto::from)
                .collect::<Vec<SubscriptionSummaryDto>>(),
        )
        .into_response(),
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `POST /api/v1/knowledge/subscriptions`: manual subscription registration.
#[utoipa::path(
    post,
    tag = "Knowledge",
    operation_id = "knowledge_register_subscription",
    path = "/api/v1/knowledge/subscriptions",
    security(("bearer" = [])),
    request_body = RegisterSubscriptionRequest,
    responses(
        (status = 201, body = SubscriptionDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn register_subscription(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<RegisterSubscriptionRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    let cost = match parse_decimal(&body.cost, "cost") {
        Ok(value) => value,
        Err(error) => return knowledge_problem(&error, instance),
    };
    let currency = match parse_currency(body.currency.as_deref()) {
        Ok(currency) => currency,
        Err(error) => return knowledge_problem(&error, instance),
    };
    let next_renewal_date = match body.next_renewal_date.as_deref() {
        Some(raw) => match parse_date(raw, "next_renewal_date") {
            Ok(date) => Some(date),
            Err(error) => return knowledge_problem(&error, instance),
        },
        None => None,
    };
    match service
        .register_subscription(
            user.user_id,
            RegisterSubscriptionCommand {
                provider_name: body.provider_name,
                cost,
                currency,
                billing_cycle: body.billing_cycle,
                next_renewal_date,
            },
        )
        .await
    {
        Ok(record) => (StatusCode::CREATED, Json(SubscriptionDto::from(&record))).into_response(),
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `PATCH /api/v1/knowledge/subscriptions/{subscription_id}`: edit or cancel
/// a subscription.
#[utoipa::path(
    patch,
    tag = "Knowledge",
    operation_id = "knowledge_update_subscription",
    path = "/api/v1/knowledge/subscriptions/{subscription_id}",
    security(("bearer" = [])),
    request_body = UpdateSubscriptionRequest,
    params(("subscription_id" = Uuid, Path, description = "Subscription UUID")),
    responses(
        (status = 200, body = SubscriptionDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn update_subscription(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(subscription_id): Path<Uuid>,
    ApiJson(body): ApiJson<UpdateSubscriptionRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    let cost = match body.cost.as_deref() {
        Some(raw) => match parse_decimal(raw, "cost") {
            Ok(value) => Some(value),
            Err(error) => return knowledge_problem(&error, instance),
        },
        None => None,
    };
    let currency = match parse_currency(body.currency.as_deref()) {
        Ok(currency) => body.currency.as_deref().map(|_| currency),
        Err(error) => return knowledge_problem(&error, instance),
    };
    let next_renewal_date = match body.next_renewal_date {
        Some(Some(raw)) => match parse_date(&raw, "next_renewal_date") {
            Ok(date) => Some(Some(date)),
            Err(error) => return knowledge_problem(&error, instance),
        },
        Some(None) => Some(None),
        None => None,
    };
    match service
        .update_subscription(
            user.user_id,
            subscription_id,
            UpdateSubscriptionCommand {
                provider_name: body.provider_name,
                cost,
                currency,
                billing_cycle: body.billing_cycle,
                next_renewal_date,
                active: body.active,
            },
        )
        .await
    {
        Ok(record) => Json(SubscriptionDto::from(&record)).into_response(),
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `POST /api/v1/knowledge/subscriptions/{subscription_id}/catalog/retry`:
/// re-queues catalog research for one subscription.
#[utoipa::path(
    post,
    tag = "Knowledge",
    operation_id = "knowledge_retry_subscription_catalog",
    path = "/api/v1/knowledge/subscriptions/{subscription_id}/catalog/retry",
    security(("bearer" = [])),
    params(("subscription_id" = Uuid, Path, description = "Subscription UUID")),
    responses(
        (status = 202, description = "Catalog research re-queued"),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn retry_subscription_catalog(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(subscription_id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    match service
        .retry_catalog_research(user.user_id, subscription_id)
        .await
    {
        Ok(()) => StatusCode::ACCEPTED.into_response(),
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `POST /api/v1/knowledge/subscriptions/sync`: pull-sync recurring charges
/// from the Module 4 finance ledger.
#[utoipa::path(
    post,
    tag = "Knowledge",
    operation_id = "knowledge_sync_subscriptions",
    path = "/api/v1/knowledge/subscriptions/sync",
    security(("bearer" = [])),
    responses(
        (status = 200, body = SyncResponse),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn sync_subscriptions(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    match service.sync_subscriptions(user.user_id).await {
        Ok(summary) => Json(SyncResponse {
            detected: summary.detected,
            created: summary.created,
        })
        .into_response(),
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `GET /api/v1/knowledge/subscriptions/{subscription_id}/catalog`: indexed
/// included courses.
#[utoipa::path(
    get,
    tag = "Knowledge",
    operation_id = "knowledge_get_subscription_catalog",
    path = "/api/v1/knowledge/subscriptions/{subscription_id}/catalog",
    security(("bearer" = [])),
    params(("subscription_id" = Uuid, Path, description = "Subscription UUID")),
    responses(
        (status = 200, body = Vec<CatalogItemDto>),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_subscription_catalog(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(subscription_id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    match service
        .list_catalog_items(user.user_id, subscription_id)
        .await
    {
        Ok(items) => Json(
            items
                .iter()
                .map(CatalogItemDto::from)
                .collect::<Vec<CatalogItemDto>>(),
        )
        .into_response(),
        Err(error) => knowledge_problem(&error, instance),
    }
}

/// `POST /api/v1/knowledge/acquire-research`: the 4-tier value-first
/// acquisition waterfall (Doc 03 §5.2-3).
#[utoipa::path(
    post,
    tag = "Knowledge",
    operation_id = "knowledge_acquire_research",
    path = "/api/v1/knowledge/acquire-research",
    security(("bearer" = [])),
    request_body = AcquireResearchRequest,
    responses(
        (status = 200, body = AcquireResearchResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn acquire_research(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<AcquireResearchRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.knowledge() else {
        return knowledge_unavailable(instance);
    };
    match service
        .acquire_research(user.user_id, &body.query_topic)
        .await
    {
        Ok(outcome) => Json(AcquireResearchResponse::from(&outcome)).into_response(),
        Err(error) => knowledge_problem(&error, instance),
    }
}
