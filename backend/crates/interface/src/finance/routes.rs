//! `/api/v1/finance/*` handlers: capture, dry-run, accounts, ledger,
//! transfers, triage, recurring, summary, budgets, categories and shortcut
//! templates/events (Doc 07 §3.1, TASK-502 Phase 5).

use std::str::FromStr;

use axum::extract::{OriginalUri, Path, Query, State};
use axum::http::{HeaderMap, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, patch, post, put};
use axum::Json;
use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use base64::Engine as _;
use chrono::{DateTime, Datelike, NaiveDate, Utc};
use lifeos_application::finance::ports::{
    AccountUpdate, NewAccount, NewRecurringSchedule, TriageStatus,
};
use lifeos_application::finance::service::{
    CaptureCommand, CaptureInput, CreateTransactionCommand, RecurringPatch, RecurringPayCommand,
    ShortcutEventInput, StructuredCapture, TransferCommand, TriageConfirmItem,
};
use lifeos_application::finance::FinanceError;
use lifeos_domain::finance::intent::IntentBucket;
use lifeos_domain::finance::ledger::Direction;
use lifeos_domain::finance::money::Currency;
use lifeos_domain::finance::recurring::Cadence;
use rust_decimal::Decimal;
use uuid::Uuid;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::finance::dto::{
    AccountDto, CaptureRequest, CaptureResponse, CaptureSource, CategoryDto, CreateAccountRequest,
    CreateRecurringRequest, CreateTransactionRequest, DryRunResponse, FinanceBudgetDto,
    FinanceSummaryDto, PutBudgetRequest, ReconcileRequest, ReconcileResponse, RecurringAlertDto,
    RecurringPayRequest, RecurringPayResponse, RecurringScheduleDto, ShortcutEventDto,
    ShortcutEventsRequest, ShortcutEventsResponse, ShortcutTemplateDto, TransactionDto,
    TransactionListQuery, TransactionListResponse, TransferRequest, TransferResponse,
    TriageBulkResponse, TriageConfirmItemDto, TriageConfirmRequest, TriageFailureDto,
    UpdateAccountRequest, UpdateRecurringRequest, UpdateTransactionRequest,
};
use crate::finance::error::{
    device_id_required, finance_problem, finance_unavailable, idempotency_key_required,
};
use crate::AppState;

/// Builds the `/api/v1` finance sub-router.
pub fn finance_routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route("/finance/capture", post(capture))
        .route("/finance/capture/dry-run", post(dry_run_capture))
        .route(
            "/finance/transactions",
            get(list_transactions).post(create_transaction),
        )
        .route(
            "/finance/transactions/{id}",
            patch(update_transaction).delete(delete_transaction),
        )
        .route("/finance/triage/confirm", post(confirm_triage_bulk))
        .route("/finance/transfers", post(create_transfer))
        .route("/finance/accounts", get(list_accounts).post(create_account))
        .route(
            "/finance/accounts/{id}",
            patch(update_account).delete(delete_account),
        )
        .route("/finance/accounts/{id}/reconcile", post(reconcile_account))
        .route("/finance/recurring/alerts", get(recurring_alerts))
        .route(
            "/finance/recurring",
            get(list_recurring).post(create_recurring),
        )
        .route(
            "/finance/recurring/{id}",
            patch(update_recurring).delete(delete_recurring),
        )
        .route("/finance/recurring/{id}/pay", post(pay_recurring))
        .route("/finance/summary", get(finance_summary))
        .route("/finance/budgets", get(list_budgets))
        .route("/finance/budgets/{intent_bucket}", put(put_budget))
        .route("/finance/categories", get(list_categories))
        .route("/finance/shortcuts/templates", get(list_shortcut_templates))
        .route(
            "/finance/shortcuts/templates/{template_type}",
            get(get_shortcut_template),
        )
        .route("/finance/shortcuts/events", post(shortcut_events))
}

/// Optional `active` filter for recurring schedules.
#[derive(Debug, serde::Deserialize)]
pub struct RecurringListQuery {
    active: Option<String>,
}

/// Optional `pair` flag on transaction DELETE.
#[derive(Debug, serde::Deserialize)]
pub struct DeleteTransactionQuery {
    pair: Option<String>,
}

/// Optional filters for the finance summary.
#[derive(Debug, serde::Deserialize)]
pub struct SummaryQuery {
    currency: Option<String>,
    month: Option<String>,
    runway_months: Option<String>,
}

fn validation(message: impl Into<String>) -> FinanceError {
    FinanceError::Validation(message.into())
}

fn parse_amount(value: &str, field: &str) -> Result<Decimal, FinanceError> {
    Decimal::from_str(value.trim().replace(',', "").as_str())
        .map_err(|_| validation(format!("{field} must be a decimal string")))
}

fn parse_currency_safe(value: &str) -> Result<Currency, FinanceError> {
    Currency::parse_char3(value.trim())
        .map_err(|_| validation("currency must be one of EGP, USD, EUR, SAR"))
}

fn parse_bucket(value: &str) -> Result<IntentBucket, FinanceError> {
    IntentBucket::parse(value.trim())
        .ok_or_else(|| validation(format!("unknown intent_bucket: {}", value.trim())))
}

fn parse_direction(value: &str) -> Result<Direction, FinanceError> {
    Direction::parse(value.trim()).ok_or_else(|| validation("direction must be debit or credit"))
}

fn parse_triage(value: &str) -> Result<TriageStatus, FinanceError> {
    TriageStatus::parse(value.trim())
        .ok_or_else(|| validation("triage_status must be auto, pending_review or confirmed"))
}

fn parse_occurred_at(value: Option<&str>) -> Result<Option<DateTime<Utc>>, FinanceError> {
    value
        .map(|raw| {
            DateTime::parse_from_rfc3339(raw.trim())
                .map(|parsed| parsed.with_timezone(&Utc))
                .map_err(|_| validation("occurred_at must be an RFC 3339 timestamp"))
        })
        .transpose()
}

fn parse_date(value: &str, field: &str) -> Result<NaiveDate, FinanceError> {
    NaiveDate::parse_from_str(value.trim(), "%Y-%m-%d")
        .map_err(|_| validation(format!("{field} must be YYYY-MM-DD")))
}

fn header_str<'a>(headers: &'a HeaderMap, name: &str) -> Option<&'a str> {
    headers
        .get(name)
        .and_then(|value| value.to_str().ok())
        .map(str::trim)
        .filter(|value| !value.is_empty())
}

fn idempotency_key(headers: &HeaderMap) -> Option<&str> {
    header_str(headers, "idempotency-key")
}

fn has_device_id(headers: &HeaderMap) -> bool {
    header_str(headers, "x-device-id")
        .and_then(|value| Uuid::parse_str(value).ok())
        .is_some()
}

fn encode_cursor(cursor: (DateTime<Utc>, Uuid)) -> String {
    URL_SAFE_NO_PAD.encode(format!("{}:{}", cursor.0.timestamp_micros(), cursor.1))
}

fn decode_cursor(raw: &str) -> Result<(DateTime<Utc>, Uuid), FinanceError> {
    let bytes = URL_SAFE_NO_PAD
        .decode(raw.trim())
        .map_err(|_| validation("cursor is invalid"))?;
    let text = String::from_utf8(bytes).map_err(|_| validation("cursor is invalid"))?;
    let (timestamp, id) = text
        .split_once(':')
        .ok_or_else(|| validation("cursor is invalid"))?;
    let micros: i64 = timestamp
        .parse()
        .map_err(|_| validation("cursor is invalid"))?;
    let at = DateTime::<Utc>::from_timestamp_micros(micros)
        .ok_or_else(|| validation("cursor is invalid"))?;
    let parsed_id = Uuid::parse_str(id).map_err(|_| validation("cursor is invalid"))?;
    Ok((at, parsed_id))
}

fn to_command(body: CaptureRequest) -> Result<CaptureCommand, FinanceError> {
    let input = match body.source {
        CaptureSource::Sms { raw_text } => CaptureInput::Sms(raw_text),
        CaptureSource::QuickAdd { text, direction } => CaptureInput::QuickAdd {
            text,
            direction: direction
                .as_deref()
                .map(|value| parse_direction(value))
                .transpose()?,
        },
        CaptureSource::Structured {
            direction,
            amount,
            currency,
            merchant,
            counterparty,
            intent_bucket,
            primary_category_id,
            note,
            occurred_at,
        } => CaptureInput::Structured(StructuredCapture {
            direction: parse_direction(&direction)?,
            amount: parse_amount(&amount, "amount")?,
            currency: parse_currency_safe(&currency)?,
            merchant,
            counterparty,
            intent_bucket: intent_bucket.as_deref().map(parse_bucket).transpose()?,
            primary_category_id,
            note,
            occurred_at: parse_occurred_at(occurred_at.as_deref())?,
        }),
    };
    Ok(CaptureCommand {
        input,
        account_id: body.account_id,
        fx_rate: body
            .fx_rate
            .as_deref()
            .map(|value| parse_amount(value, "fx_rate"))
            .transpose()?,
    })
}

fn to_list_query(
    query: TransactionListQuery,
) -> Result<lifeos_application::finance::ports::TransactionQuery, FinanceError> {
    let limit = match query.limit.as_deref() {
        None => 50_i64,
        Some(raw) => match raw.trim().parse::<i64>() {
            Ok(limit) if limit > 0 => limit,
            _ => return Err(validation("limit must be a positive integer")),
        },
    };
    let account_id = query
        .account_id
        .as_deref()
        .map(|raw| Uuid::parse_str(raw.trim()).map_err(|_| validation("account_id must be a UUID")))
        .transpose()?;
    let category_id = query
        .category_id
        .as_deref()
        .map(|raw| {
            Uuid::parse_str(raw.trim()).map_err(|_| validation("category_id must be a UUID"))
        })
        .transpose()?;
    let intent_bucket = query
        .intent_bucket
        .as_deref()
        .map(parse_bucket)
        .transpose()?;
    let triage_status = query
        .triage_status
        .as_deref()
        .map(parse_triage)
        .transpose()?;
    let direction = query
        .direction
        .as_deref()
        .map(parse_direction)
        .transpose()?;
    let from = query
        .from
        .as_deref()
        .map(|raw| {
            parse_date(raw, "from").and_then(|date| {
                date.and_hms_opt(0, 0, 0)
                    .map(|naive| naive.and_utc())
                    .ok_or_else(|| validation("from is invalid"))
            })
        })
        .transpose()?;
    let to = query
        .to
        .as_deref()
        .map(|raw| {
            parse_date(raw, "to").and_then(|date| {
                date.succ_opt()
                    .and_then(|next| next.and_hms_opt(0, 0, 0))
                    .map(|naive| naive.and_utc())
                    .ok_or_else(|| validation("to is invalid"))
            })
        })
        .transpose()?;
    let cursor = query.cursor.as_deref().map(decode_cursor).transpose()?;
    Ok(lifeos_application::finance::ports::TransactionQuery {
        q: query.q,
        account_id,
        intent_bucket,
        triage_status,
        direction,
        from,
        to,
        category_id,
        cursor,
        limit,
    })
}

/// `POST /api/v1/finance/capture`: idempotent multi-channel capture (AC1/AC2).
#[utoipa::path(
    post,
    tag = "Finance",
    operation_id = "finance_capture",
    path = "/api/v1/finance/capture",
    security(("bearer" = [])),
    request_body = CaptureRequest,
    params(
        ("Idempotency-Key" = String, Header, description = "Mandatory deduplication key (Doc 07 §3.1-3)"),
        ("X-Device-Id" = String, Header, description = "Mandatory originating device UUID (Doc 07 §3.1-3)")
    ),
    responses(
        (status = 201, body = CaptureResponse),
        (status = 200, body = CaptureResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 422, body = crate::problem::ProblemDetails)
    )
)]
pub async fn capture(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
    ApiJson(body): ApiJson<CaptureRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    if !has_device_id(&headers) {
        return device_id_required(instance);
    }
    let Some(key) = idempotency_key(&headers) else {
        return idempotency_key_required(instance);
    };
    let command = match to_command(body) {
        Ok(command) => command,
        Err(error) => return finance_problem(&error, instance),
    };
    match finance
        .capture(user.user_id, key, command, Utc::now())
        .await
    {
        Ok(outcome) => {
            let replayed = outcome.replayed();
            let body = CaptureResponse {
                transaction: TransactionDto::from(outcome.transaction()),
                replayed,
            };
            let status = if replayed {
                StatusCode::OK
            } else {
                StatusCode::CREATED
            };
            (status, Json(body)).into_response()
        }
        Err(error) => finance_problem(&error, instance),
    }
}

/// `POST /api/v1/finance/capture/dry-run`: parsed preview with zero writes.
#[utoipa::path(
    post,
    tag = "Finance",
    operation_id = "finance_capture_dry_run",
    path = "/api/v1/finance/capture/dry-run",
    security(("bearer" = [])),
    request_body = CaptureRequest,
    responses(
        (status = 200, body = DryRunResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 422, body = crate::problem::ProblemDetails),
        (status = 429, body = crate::problem::ProblemDetails)
    )
)]
pub async fn dry_run_capture(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CaptureRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let command = match to_command(body) {
        Ok(command) => command,
        Err(error) => return finance_problem(&error, instance),
    };
    match finance
        .dry_run_capture(user.user_id, command, Utc::now())
        .await
    {
        Ok(preview) => Json(DryRunResponse::from(preview)).into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `GET /api/v1/finance/transactions`: searchable, cursor-paginated ledger.
#[utoipa::path(
    get,
    tag = "Finance",
    operation_id = "finance_list_transactions",
    path = "/api/v1/finance/transactions",
    security(("bearer" = [])),
    params(
        ("q" = Option<String>, Query, description = "Search token (Arabic-folded)"),
        ("cursor" = Option<String>, Query, description = "Opaque keyset cursor"),
        ("limit" = Option<String>, Query, description = "Page size, default 50, max 200"),
        ("account_id" = Option<Uuid>, Query),
        ("intent_bucket" = Option<String>, Query),
        ("triage_status" = Option<String>, Query),
        ("direction" = Option<String>, Query),
        ("from" = Option<String>, Query, description = "Inclusive YYYY-MM-DD"),
        ("to" = Option<String>, Query, description = "Inclusive YYYY-MM-DD"),
        ("category_id" = Option<Uuid>, Query)
    ),
    responses(
        (status = 200, body = TransactionListResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_transactions(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<TransactionListQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let parsed = match to_list_query(query) {
        Ok(parsed) => parsed,
        Err(error) => return finance_problem(&error, instance),
    };
    match finance.search_transactions(user.user_id, parsed).await {
        Ok(page) => Json(TransactionListResponse {
            items: page.items.iter().map(TransactionDto::from).collect(),
            next_cursor: page.next_cursor.map(encode_cursor),
        })
        .into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `POST /api/v1/finance/transactions`: manual structured transaction.
#[utoipa::path(
    post,
    tag = "Finance",
    operation_id = "finance_create_transaction",
    path = "/api/v1/finance/transactions",
    security(("bearer" = [])),
    request_body = CreateTransactionRequest,
    params(("Idempotency-Key" = String, Header)),
    responses(
        (status = 201, body = TransactionDto),
        (status = 200, body = TransactionDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 422, body = crate::problem::ProblemDetails)
    )
)]
pub async fn create_transaction(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
    ApiJson(body): ApiJson<CreateTransactionRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let Some(key) = idempotency_key(&headers) else {
        return idempotency_key_required(instance);
    };
    let command = (|| -> Result<CreateTransactionCommand, FinanceError> {
        Ok(CreateTransactionCommand {
            account_id: body.account_id,
            direction: parse_direction(&body.direction)?,
            amount: parse_amount(&body.amount, "amount")?,
            currency: parse_currency_safe(&body.currency)?,
            merchant: body.merchant,
            counterparty: body.counterparty,
            intent_bucket: body
                .intent_bucket
                .as_deref()
                .map(parse_bucket)
                .transpose()?,
            primary_category_id: body.primary_category_id,
            note: body.note,
            occurred_at: parse_occurred_at(body.occurred_at.as_deref())?,
            fx_rate: body
                .fx_rate
                .as_deref()
                .map(|value| parse_amount(value, "fx_rate"))
                .transpose()?,
        })
    })();
    let command = match command {
        Ok(command) => command,
        Err(error) => return finance_problem(&error, instance),
    };
    match finance
        .create_transaction(user.user_id, key, &command, Utc::now())
        .await
    {
        Ok(outcome) => {
            let status = if outcome.created {
                StatusCode::CREATED
            } else {
                StatusCode::OK
            };
            (status, Json(TransactionDto::from(&outcome.transaction))).into_response()
        }
        Err(error) => finance_problem(&error, instance),
    }
}

/// `PATCH /api/v1/finance/transactions/{id}`: edit intent/category/fields.
#[utoipa::path(
    patch,
    tag = "Finance",
    operation_id = "finance_update_transaction",
    path = "/api/v1/finance/transactions/{id}",
    security(("bearer" = [])),
    params(("id" = Uuid, Path)),
    request_body = UpdateTransactionRequest,
    responses(
        (status = 200, body = TransactionDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 422, body = crate::problem::ProblemDetails)
    )
)]
pub async fn update_transaction(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
    ApiJson(body): ApiJson<UpdateTransactionRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let patch =
        (|| -> Result<lifeos_application::finance::ports::TransactionUpdate, FinanceError> {
            let intent_bucket = body
                .intent_bucket
                .map(|inner| inner.as_deref().map(parse_bucket).transpose())
                .transpose()?;
            let primary_category_id = body.primary_category_id;
            let triage_status = body
                .triage_status
                .as_deref()
                .map(parse_triage)
                .transpose()?;
            Ok(lifeos_application::finance::ports::TransactionUpdate {
                intent_bucket,
                primary_category_id,
                merchant: body.merchant,
                counterparty: body.counterparty,
                note: body.note,
                triage_status,
                impulse_flag: None,
            })
        })();
    let patch = match patch {
        Ok(patch) => patch,
        Err(error) => return finance_problem(&error, instance),
    };
    match finance
        .update_transaction(user.user_id, id, &patch, Utc::now())
        .await
    {
        Ok(transaction) => Json(TransactionDto::from(&transaction)).into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `DELETE /api/v1/finance/transactions/{id}`: reverse delta; `?pair=true`
/// deletes the paired transfer leg too.
#[utoipa::path(
    delete,
    tag = "Finance",
    operation_id = "finance_delete_transaction",
    path = "/api/v1/finance/transactions/{id}",
    security(("bearer" = [])),
    params(
        ("id" = Uuid, Path),
        ("pair" = Option<bool>, Query, description = "Also delete the paired transfer leg")
    ),
    responses(
        (status = 204),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn delete_transaction(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
    Query(query): Query<DeleteTransactionQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let delete_pair = match query.pair.as_deref() {
        None => false,
        Some(raw) => match raw.trim() {
            "true" | "1" => true,
            "false" | "0" | "" => false,
            _ => return finance_problem(&validation("pair must be true or false"), instance),
        },
    };
    match finance
        .delete_transaction(user.user_id, id, delete_pair)
        .await
    {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `POST /api/v1/finance/triage/confirm`: bulk-idempotent triage confirmation.
#[utoipa::path(
    post,
    tag = "Finance",
    operation_id = "finance_confirm_triage_bulk",
    path = "/api/v1/finance/triage/confirm",
    security(("bearer" = [])),
    request_body = TriageConfirmRequest,
    responses(
        (status = 200, body = TriageBulkResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn confirm_triage_bulk(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<TriageConfirmRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let items = match body
        .items
        .into_iter()
        .map(|item: TriageConfirmItemDto| {
            Ok(TriageConfirmItem {
                transaction_id: item.transaction_id,
                intent_bucket: parse_bucket(&item.intent_bucket)?,
                note: item.note,
                primary_category_id: item.primary_category_id,
            })
        })
        .collect::<Result<Vec<_>, FinanceError>>()
    {
        Ok(items) => items,
        Err(error) => return finance_problem(&error, instance),
    };
    match finance
        .confirm_triage_bulk(user.user_id, items, Utc::now())
        .await
    {
        Ok(outcome) => Json(TriageBulkResponse {
            confirmed: outcome.confirmed.iter().map(TransactionDto::from).collect(),
            failed: outcome
                .failed
                .into_iter()
                .map(|failure| TriageFailureDto {
                    transaction_id: failure.transaction_id,
                    code: failure.code,
                })
                .collect(),
        })
        .into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `POST /api/v1/finance/transfers`: atomic paired internal transfer.
#[utoipa::path(
    post,
    tag = "Finance",
    operation_id = "finance_create_transfer",
    path = "/api/v1/finance/transfers",
    security(("bearer" = [])),
    request_body = TransferRequest,
    params(("Idempotency-Key" = String, Header)),
    responses(
        (status = 201, body = TransferResponse),
        (status = 200, body = TransferResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 422, body = crate::problem::ProblemDetails)
    )
)]
pub async fn create_transfer(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
    ApiJson(body): ApiJson<TransferRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let Some(key) = idempotency_key(&headers) else {
        return idempotency_key_required(instance);
    };
    let command = (|| -> Result<TransferCommand, FinanceError> {
        Ok(TransferCommand {
            from_account_id: body.from_account_id,
            to_account_id: body.to_account_id,
            amount: parse_amount(&body.amount, "amount")?,
            currency: parse_currency_safe(&body.currency)?,
            note: body.note,
            occurred_at: parse_occurred_at(body.occurred_at.as_deref())?,
        })
    })();
    let command = match command {
        Ok(command) => command,
        Err(error) => return finance_problem(&error, instance),
    };
    match finance
        .create_transfer(user.user_id, key, &command, Utc::now())
        .await
    {
        Ok(outcome) => {
            let status = if outcome.created {
                StatusCode::CREATED
            } else {
                StatusCode::OK
            };
            let body = TransferResponse {
                out: TransactionDto::from(&outcome.out),
                incoming: TransactionDto::from(&outcome.r#in),
                replayed: !outcome.created,
            };
            (status, Json(body)).into_response()
        }
        Err(error) => finance_problem(&error, instance),
    }
}

/// `POST /api/v1/finance/accounts`: create a multi-currency account.
#[utoipa::path(
    post,
    tag = "Finance",
    operation_id = "finance_create_account",
    path = "/api/v1/finance/accounts",
    security(("bearer" = [])),
    request_body = CreateAccountRequest,
    responses(
        (status = 201, body = AccountDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn create_account(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CreateAccountRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let currency = match parse_currency_safe(&body.currency) {
        Ok(currency) => currency,
        Err(error) => return finance_problem(&error, instance),
    };
    let opening_balance = match body.opening_balance.as_deref() {
        Some(value) => match parse_amount(value, "opening_balance") {
            Ok(value) => value,
            Err(error) => return finance_problem(&error, instance),
        },
        None => Decimal::ZERO,
    };
    let new = NewAccount {
        name: body.name,
        account_type: body.account_type,
        currency,
        opening_balance,
    };
    match finance.create_account(user.user_id, &new).await {
        Ok(account) => (StatusCode::CREATED, Json(AccountDto::from(&account))).into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `GET /api/v1/finance/accounts`: this user's accounts.
#[utoipa::path(
    get,
    tag = "Finance",
    operation_id = "finance_list_accounts",
    path = "/api/v1/finance/accounts",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<AccountDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_accounts(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    match finance.list_accounts(user.user_id).await {
        Ok(accounts) => {
            Json(accounts.iter().map(AccountDto::from).collect::<Vec<_>>()).into_response()
        }
        Err(error) => finance_problem(&error, instance),
    }
}

/// `PATCH /api/v1/finance/accounts/{id}`: rename, retype or change currency.
#[utoipa::path(
    patch,
    tag = "Finance",
    operation_id = "finance_update_account",
    path = "/api/v1/finance/accounts/{id}",
    security(("bearer" = [])),
    params(("id" = Uuid, Path)),
    request_body = UpdateAccountRequest,
    responses(
        (status = 200, body = AccountDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 422, body = crate::problem::ProblemDetails)
    )
)]
pub async fn update_account(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
    ApiJson(body): ApiJson<UpdateAccountRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let currency = match body
        .currency
        .as_deref()
        .map(parse_currency_safe)
        .transpose()
    {
        Ok(currency) => currency,
        Err(error) => return finance_problem(&error, instance),
    };
    let update = AccountUpdate {
        name: body.name,
        account_type: body.account_type,
        currency,
    };
    match finance.update_account(user.user_id, id, &update).await {
        Ok(account) => Json(AccountDto::from(&account)).into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `DELETE /api/v1/finance/accounts/{id}`: delete only when empty.
#[utoipa::path(
    delete,
    tag = "Finance",
    operation_id = "finance_delete_account",
    path = "/api/v1/finance/accounts/{id}",
    security(("bearer" = [])),
    params(("id" = Uuid, Path)),
    responses(
        (status = 204),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 409, body = crate::problem::ProblemDetails)
    )
)]
pub async fn delete_account(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    match finance.delete_account(user.user_id, id).await {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `POST /api/v1/finance/accounts/{id}/reconcile`: auditable adjustment.
#[utoipa::path(
    post,
    tag = "Finance",
    operation_id = "finance_reconcile_account",
    path = "/api/v1/finance/accounts/{id}/reconcile",
    security(("bearer" = [])),
    params(
        ("id" = Uuid, Path),
        ("Idempotency-Key" = String, Header)
    ),
    request_body = ReconcileRequest,
    responses(
        (status = 200, body = ReconcileResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 409, body = crate::problem::ProblemDetails),
        (status = 422, body = crate::problem::ProblemDetails)
    )
)]
pub async fn reconcile_account(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
    headers: HeaderMap,
    ApiJson(body): ApiJson<ReconcileRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let Some(key) = idempotency_key(&headers) else {
        return idempotency_key_required(instance);
    };
    let actual_balance = match parse_amount(&body.actual_balance, "actual_balance") {
        Ok(amount) => amount,
        Err(error) => return finance_problem(&error, instance),
    };
    match finance
        .reconcile_account(user.user_id, id, actual_balance, body.note, key, Utc::now())
        .await
    {
        Ok(outcome) => Json(ReconcileResponse {
            account: AccountDto::from(&outcome.account),
            adjustment: outcome.adjustment.as_ref().map(TransactionDto::from),
            replayed: outcome.replayed,
        })
        .into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `POST /api/v1/finance/recurring`: schedule an income/bill with a 72h lead.
#[utoipa::path(
    post,
    tag = "Finance",
    operation_id = "finance_create_recurring",
    path = "/api/v1/finance/recurring",
    security(("bearer" = [])),
    request_body = CreateRecurringRequest,
    responses(
        (status = 201, body = RecurringScheduleDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn create_recurring(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CreateRecurringRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let amount = match parse_amount(&body.amount, "amount") {
        Ok(amount) => amount,
        Err(error) => return finance_problem(&error, instance),
    };
    let currency = match parse_currency_safe(&body.currency) {
        Ok(currency) => currency,
        Err(error) => return finance_problem(&error, instance),
    };
    let Some(cadence) = Cadence::parse(&body.cadence) else {
        return finance_problem(
            &validation("cadence must be weekly, monthly or custom"),
            instance,
        );
    };
    let Ok(anchor_date) = NaiveDate::parse_from_str(&body.anchor_date, "%Y-%m-%d") else {
        return finance_problem(&validation("anchor_date must be YYYY-MM-DD"), instance);
    };
    let new = NewRecurringSchedule {
        direction: body.direction,
        title: body.title,
        amount,
        currency,
        account_id: body.account_id,
        cadence,
        anchor_date,
        alert_lead_hours: body.alert_lead_hours.unwrap_or(72),
        next_due_date: anchor_date,
    };
    match finance
        .create_recurring(user.user_id, &new, Utc::now())
        .await
    {
        Ok(schedule) => (
            StatusCode::CREATED,
            Json(RecurringScheduleDto::from(&schedule)),
        )
            .into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `GET /api/v1/finance/recurring`: list schedules with optional active filter.
#[utoipa::path(
    get,
    tag = "Finance",
    operation_id = "finance_list_recurring",
    path = "/api/v1/finance/recurring",
    security(("bearer" = [])),
    params(("active" = Option<bool>, Query)),
    responses(
        (status = 200, body = Vec<RecurringScheduleDto>),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_recurring(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<RecurringListQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let active = match query.active.as_deref() {
        None => None,
        Some(raw) => match raw.trim() {
            "true" | "1" => Some(true),
            "false" | "0" => Some(false),
            _ => return finance_problem(&validation("active must be true or false"), instance),
        },
    };
    match finance.list_recurring(user.user_id, active).await {
        Ok(schedules) => Json(
            schedules
                .iter()
                .map(RecurringScheduleDto::from)
                .collect::<Vec<_>>(),
        )
        .into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `PATCH /api/v1/finance/recurring/{id}`: edit a recurring schedule.
#[utoipa::path(
    patch,
    tag = "Finance",
    operation_id = "finance_update_recurring",
    path = "/api/v1/finance/recurring/{id}",
    security(("bearer" = [])),
    params(("id" = Uuid, Path)),
    request_body = UpdateRecurringRequest,
    responses(
        (status = 200, body = RecurringScheduleDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn update_recurring(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
    ApiJson(body): ApiJson<UpdateRecurringRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let patch = (|| -> Result<RecurringPatch, FinanceError> {
        Ok(RecurringPatch {
            title: body.title,
            amount: body
                .amount
                .as_deref()
                .map(|value| parse_amount(value, "amount"))
                .transpose()?,
            currency: body
                .currency
                .as_deref()
                .map(parse_currency_safe)
                .transpose()?,
            cadence: body
                .cadence
                .as_deref()
                .map(|value| {
                    Cadence::parse(value.trim())
                        .ok_or_else(|| validation("cadence must be weekly, monthly or custom"))
                })
                .transpose()?,
            anchor_date: body
                .anchor_date
                .as_deref()
                .map(|value| parse_date(value, "anchor_date"))
                .transpose()?,
            next_due_date: body
                .next_due_date
                .as_deref()
                .map(|value| parse_date(value, "next_due_date"))
                .transpose()?,
            account_id: body.account_id,
            alert_lead_hours: body.alert_lead_hours,
            active: body.active,
        })
    })();
    let patch = match patch {
        Ok(patch) => patch,
        Err(error) => return finance_problem(&error, instance),
    };
    match finance
        .update_recurring(user.user_id, id, &patch, Utc::now())
        .await
    {
        Ok(schedule) => Json(RecurringScheduleDto::from(&schedule)).into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `DELETE /api/v1/finance/recurring/{id}`: delete a recurring schedule.
#[utoipa::path(
    delete,
    tag = "Finance",
    operation_id = "finance_delete_recurring",
    path = "/api/v1/finance/recurring/{id}",
    security(("bearer" = [])),
    params(("id" = Uuid, Path)),
    responses(
        (status = 204),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn delete_recurring(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    match finance.delete_recurring(user.user_id, id).await {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `POST /api/v1/finance/recurring/{id}/pay`: pay one occurrence atomically.
#[utoipa::path(
    post,
    tag = "Finance",
    operation_id = "finance_pay_recurring",
    path = "/api/v1/finance/recurring/{id}/pay",
    security(("bearer" = [])),
    params(
        ("id" = Uuid, Path),
        ("Idempotency-Key" = String, Header)
    ),
    request_body = RecurringPayRequest,
    responses(
        (status = 201, body = RecurringPayResponse),
        (status = 200, body = RecurringPayResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 422, body = crate::problem::ProblemDetails)
    )
)]
pub async fn pay_recurring(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
    headers: HeaderMap,
    ApiJson(body): ApiJson<RecurringPayRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let Some(key) = idempotency_key(&headers) else {
        return idempotency_key_required(instance);
    };
    let command = (|| -> Result<RecurringPayCommand, FinanceError> {
        Ok(RecurringPayCommand {
            account_id: body.account_id,
            amount: body
                .amount
                .as_deref()
                .map(|value| parse_amount(value, "amount"))
                .transpose()?,
            occurred_at: parse_occurred_at(body.occurred_at.as_deref())?,
            note: body.note,
        })
    })();
    let command = match command {
        Ok(command) => command,
        Err(error) => return finance_problem(&error, instance),
    };
    match finance
        .pay_recurring(user.user_id, id, key, &command, Utc::now())
        .await
    {
        Ok(outcome) => {
            let status = if outcome.replayed {
                StatusCode::OK
            } else {
                StatusCode::CREATED
            };
            let body = RecurringPayResponse {
                schedule: RecurringScheduleDto::from(&outcome.schedule),
                transaction: TransactionDto::from(&outcome.transaction),
                replayed: outcome.replayed,
            };
            (status, Json(body)).into_response()
        }
        Err(error) => finance_problem(&error, instance),
    }
}

/// `GET /api/v1/finance/recurring/alerts`: schedules inside the 72h window.
#[utoipa::path(
    get,
    tag = "Finance",
    operation_id = "finance_recurring_alerts",
    path = "/api/v1/finance/recurring/alerts",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<RecurringAlertDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn recurring_alerts(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    match finance.recurring_alerts(user.user_id, Utc::now()).await {
        Ok(alerts) => Json(
            alerts
                .iter()
                .map(RecurringAlertDto::from)
                .collect::<Vec<_>>(),
        )
        .into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `GET /api/v1/finance/summary`: exact-decimal monthly summary and runway.
#[utoipa::path(
    get,
    tag = "Finance",
    operation_id = "finance_summary",
    path = "/api/v1/finance/summary",
    security(("bearer" = [])),
    params(
        ("currency" = Option<String>, Query, description = "EGP (default), USD, EUR or SAR"),
        ("month" = Option<String>, Query, description = "YYYY-MM (defaults to current UTC month)"),
        ("runway_months" = Option<String>, Query, description = "1..24 (default 3)")
    ),
    responses(
        (status = 200, body = FinanceSummaryDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn finance_summary(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<SummaryQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let currency = match query
        .currency
        .as_deref()
        .map(parse_currency_safe)
        .transpose()
    {
        Ok(currency) => currency.unwrap_or(Currency::Egp),
        Err(error) => return finance_problem(&error, instance),
    };
    let month = match query.month.as_deref().map(parse_month).transpose() {
        Ok(month) => month,
        Err(error) => return finance_problem(&error, instance),
    };
    let runway_months = match query.runway_months.as_deref() {
        None => 3_u32,
        Some(raw) => match raw.trim().parse::<u32>() {
            Ok(value) => value,
            Err(_) => {
                return finance_problem(
                    &validation("runway_months must be a positive integer"),
                    instance,
                );
            }
        },
    };
    match finance
        .summary(user.user_id, currency, month, runway_months)
        .await
    {
        Ok(summary) => Json(FinanceSummaryDto::from(&summary)).into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

fn parse_month(raw: &str) -> Result<NaiveDate, FinanceError> {
    let trimmed = raw.trim();
    let candidate = if trimmed.len() == 7 {
        format!("{trimmed}-01")
    } else {
        trimmed.to_owned()
    };
    let date = NaiveDate::parse_from_str(&candidate, "%Y-%m-%d")
        .map_err(|_| validation("month must be YYYY-MM"))?;
    NaiveDate::from_ymd_opt(date.year(), date.month(), 1)
        .ok_or_else(|| validation("month must be YYYY-MM"))
}

/// `GET /api/v1/finance/budgets`: this user's budgets.
#[utoipa::path(
    get,
    tag = "Finance",
    operation_id = "finance_list_budgets",
    path = "/api/v1/finance/budgets",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<FinanceBudgetDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_budgets(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    match finance.list_budgets(user.user_id).await {
        Ok(budgets) => Json(
            budgets
                .iter()
                .map(FinanceBudgetDto::from)
                .collect::<Vec<_>>(),
        )
        .into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `PUT /api/v1/finance/budgets/{intent_bucket}`: upsert a bucket budget.
#[utoipa::path(
    put,
    tag = "Finance",
    operation_id = "finance_put_budget",
    path = "/api/v1/finance/budgets/{intent_bucket}",
    security(("bearer" = [])),
    params(("intent_bucket" = String, Path)),
    request_body = PutBudgetRequest,
    responses(
        (status = 200, body = FinanceBudgetDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn put_budget(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(intent_bucket): Path<String>,
    ApiJson(body): ApiJson<PutBudgetRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let bucket = match parse_bucket(&intent_bucket) {
        Ok(bucket) => bucket,
        Err(error) => return finance_problem(&error, instance),
    };
    let monthly_limit = match parse_amount(&body.monthly_limit, "monthly_limit") {
        Ok(limit) => limit,
        Err(error) => return finance_problem(&error, instance),
    };
    let currency = match parse_currency_safe(&body.currency) {
        Ok(currency) => currency,
        Err(error) => return finance_problem(&error, instance),
    };
    match finance
        .put_budget(user.user_id, bucket, monthly_limit, currency)
        .await
    {
        Ok(budget) => Json(FinanceBudgetDto::from(&budget)).into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}

/// `GET /api/v1/finance/categories`: this user's life categories.
#[utoipa::path(
    get,
    tag = "Finance",
    operation_id = "finance_list_categories",
    path = "/api/v1/finance/categories",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<CategoryDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_categories(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    match finance.list_categories(user.user_id).await {
        Ok(categories) => {
            Json(categories.iter().map(CategoryDto::from).collect::<Vec<_>>()).into_response()
        }
        Err(error) => finance_problem(&error, instance),
    }
}

/// `GET /api/v1/finance/shortcuts/templates`: allowlisted templates.
#[utoipa::path(
    get,
    tag = "Finance",
    operation_id = "finance_list_shortcut_templates",
    path = "/api/v1/finance/shortcuts/templates",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<ShortcutTemplateDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_shortcut_templates(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    _user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let templates: Vec<ShortcutTemplateDto> = finance
        .shortcut_templates()
        .iter()
        .map(ShortcutTemplateDto::from)
        .collect();
    Json(templates).into_response()
}

/// `GET /api/v1/finance/shortcuts/templates/{template_type}`: one template.
#[utoipa::path(
    get,
    tag = "Finance",
    operation_id = "finance_get_shortcut_template",
    path = "/api/v1/finance/shortcuts/templates/{template_type}",
    security(("bearer" = [])),
    params(("template_type" = String, Path)),
    responses(
        (status = 200, body = ShortcutTemplateDto),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_shortcut_template(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    _user: AuthUser,
    Path(template_type): Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    match finance.shortcut_template(&template_type) {
        Some(template) => Json(ShortcutTemplateDto::from(template)).into_response(),
        None => finance_problem(&FinanceError::NotFound("shortcut_template"), instance),
    }
}

/// `POST /api/v1/finance/shortcuts/events`: idempotent review events.
#[utoipa::path(
    post,
    tag = "Finance",
    operation_id = "finance_shortcut_events",
    path = "/api/v1/finance/shortcuts/events",
    security(("bearer" = [])),
    params(("X-Device-Id" = String, Header)),
    request_body = ShortcutEventsRequest,
    responses(
        (status = 200, body = ShortcutEventsResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn shortcut_events(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
    ApiJson(body): ApiJson<ShortcutEventsRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    if !has_device_id(&headers) {
        return device_id_required(instance);
    }
    let events = body
        .events
        .into_iter()
        .map(|event: ShortcutEventDto| ShortcutEventInput {
            id: event.id,
            client_event_id: event.client_event_id,
            event_type: event.event_type,
            action: event.action,
            transaction_id: event.transaction_id,
            occurred_at_iso: event.occurred_at_iso,
        })
        .collect();
    match finance
        .apply_shortcut_events(user.user_id, events, Utc::now())
        .await
    {
        Ok(outcome) => Json(ShortcutEventsResponse {
            applied: outcome.applied,
            skipped: outcome.skipped,
        })
        .into_response(),
        Err(error) => finance_problem(&error, instance),
    }
}
