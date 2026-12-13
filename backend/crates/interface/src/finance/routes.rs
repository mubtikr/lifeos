//! `/api/v1/finance/*` handlers: capture, accounts, ledger listing and the
//! recurring 72h alert window (Doc 07 §3.1).

use std::str::FromStr;

use axum::extract::{OriginalUri, Query, State};
use axum::http::{HeaderMap, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::Json;
use chrono::{NaiveDate, Utc};
use lifeos_application::finance::ports::NewAccount;
use lifeos_application::finance::service::{CaptureCommand, CaptureInput, StructuredCapture};
use lifeos_domain::finance::intent::IntentBucket;
use lifeos_domain::finance::ledger::Direction;
use lifeos_domain::finance::money::Currency;
use lifeos_domain::finance::recurring::Cadence;
use rust_decimal::Decimal;
use uuid::Uuid;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::finance::dto::{
    AccountDto, CaptureRequest, CaptureResponse, CaptureSource, CreateAccountRequest,
    CreateRecurringRequest, RecurringAlertDto, RecurringScheduleDto, TransactionDto,
};
use crate::finance::error::{
    device_id_required, finance_problem, finance_unavailable, idempotency_key_required,
};
use crate::AppState;

/// Builds the `/api/v1` finance sub-router.
pub fn finance_routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route("/finance/capture", post(capture))
        .route("/finance/transactions", get(list_transactions))
        .route("/finance/accounts", get(list_accounts).post(create_account))
        .route("/finance/recurring", post(create_recurring))
        .route("/finance/recurring/alerts", get(recurring_alerts))
}

/// Optional query parameters for the ledger listing.
#[derive(Debug, serde::Deserialize)]
pub struct ListQuery {
    limit: Option<String>,
}

fn parse_amount(
    value: &str,
    field: &str,
) -> Result<Decimal, lifeos_application::finance::FinanceError> {
    Decimal::from_str(value.trim().replace(',', "").as_str()).map_err(|_| {
        lifeos_application::finance::FinanceError::Validation(format!(
            "{field} must be a decimal string"
        ))
    })
}

fn parse_currency(value: &str) -> Result<Currency, lifeos_application::finance::FinanceError> {
    Currency::parse_char3(value)
        .map_err(|error| lifeos_application::finance::FinanceError::Validation(error.to_string()))
}

fn to_command(
    body: CaptureRequest,
) -> Result<CaptureCommand, lifeos_application::finance::FinanceError> {
    use lifeos_application::finance::FinanceError;

    let input = match body.source {
        CaptureSource::Sms { raw_text } => CaptureInput::Sms(raw_text),
        CaptureSource::QuickAdd { text } => CaptureInput::QuickAdd(text),
        CaptureSource::Structured {
            direction,
            amount,
            currency,
            merchant,
            counterparty,
            intent_bucket,
        } => CaptureInput::Structured(StructuredCapture {
            direction: Direction::parse(&direction).ok_or_else(|| {
                FinanceError::Validation("direction must be debit or credit".to_owned())
            })?,
            amount: parse_amount(&amount, "amount")?,
            currency: parse_currency(&currency)?,
            merchant,
            counterparty,
            intent_bucket: intent_bucket
                .as_deref()
                .map(|value| {
                    IntentBucket::parse(value).ok_or_else(|| {
                        FinanceError::Validation(format!("unknown intent_bucket: {value}"))
                    })
                })
                .transpose()?,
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
    let device_id = headers
        .get("x-device-id")
        .and_then(|value| value.to_str().ok())
        .and_then(|value| Uuid::parse_str(value.trim()).ok());
    if device_id.is_none() {
        return device_id_required(instance);
    }
    let Some(idempotency_key) = headers
        .get("idempotency-key")
        .and_then(|value| value.to_str().ok())
        .map(str::trim)
        .filter(|value| !value.is_empty())
    else {
        return idempotency_key_required(instance);
    };
    let command = match to_command(body) {
        Ok(command) => command,
        Err(error) => return finance_problem(&error, instance),
    };
    match finance
        .capture(user.user_id, idempotency_key, command, Utc::now())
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

/// `GET /api/v1/finance/transactions`: tenanted ledger, newest first.
#[utoipa::path(
    get,
    tag = "Finance",
    operation_id = "finance_list_transactions",
    path = "/api/v1/finance/transactions",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<TransactionDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_transactions(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<ListQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let limit = match query.limit.as_deref() {
        None => 100,
        Some(raw) => match raw.parse::<i64>() {
            Ok(limit) if limit > 0 => limit,
            _ => {
                return finance_problem(
                    &lifeos_application::finance::FinanceError::Validation(
                        "limit must be a positive integer".to_owned(),
                    ),
                    instance,
                );
            }
        },
    };
    match finance.list_transactions(user.user_id, limit).await {
        Ok(transactions) => Json(
            transactions
                .iter()
                .map(TransactionDto::from)
                .collect::<Vec<_>>(),
        )
        .into_response(),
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
    let currency = match parse_currency(&body.currency) {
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
    use lifeos_application::finance::ports::NewRecurringSchedule;
    use lifeos_application::finance::FinanceError;

    let instance = uri.path().to_owned();
    let Some(finance) = state.finance() else {
        return finance_unavailable(instance);
    };
    let amount = match parse_amount(&body.amount, "amount") {
        Ok(amount) => amount,
        Err(error) => return finance_problem(&error, instance),
    };
    let currency = match parse_currency(&body.currency) {
        Ok(currency) => currency,
        Err(error) => return finance_problem(&error, instance),
    };
    let Some(cadence) = Cadence::parse(&body.cadence) else {
        return finance_problem(
            &FinanceError::Validation("cadence must be weekly, monthly or custom".to_owned()),
            instance,
        );
    };
    let Ok(anchor_date) = NaiveDate::parse_from_str(&body.anchor_date, "%Y-%m-%d") else {
        return finance_problem(
            &FinanceError::Validation("anchor_date must be YYYY-MM-DD".to_owned()),
            instance,
        );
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
