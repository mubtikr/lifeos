//! Request/response bodies for `/api/v1/finance/*`.
//!
//! Amounts travel as **decimal strings** so JSON never passes through a float
//! (Doc 03 §4.3, Doc 06 §2.3-4).

use lifeos_application::finance::ports::{
    Account, Budget, LifeCategory, RecurringSchedule, Transaction,
};
use lifeos_application::finance::service::{DryRunPreview, RecurringAlert};
use lifeos_application::finance::shortcuts::ShortcutTemplate;
use lifeos_application::finance::summary::FinanceSummary;
use serde::{Deserialize, Deserializer, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

// Deliberately distinguishes absent (outer `None`) from explicit null (inner
// `None`) so PATCH bodies can clear nullable fields.
#[allow(clippy::option_option)]
fn double_option<'de, D, T>(deserializer: D) -> Result<Option<Option<T>>, D::Error>
where
    D: Deserializer<'de>,
    T: Deserialize<'de>,
{
    Option::<T>::deserialize(deserializer).map(Some)
}

/// One capture source, tagged by `source_kind`.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(tag = "source_kind", rename_all = "snake_case")]
pub enum CaptureSource {
    /// Raw Egyptian bank / InstaPay / Vodafone Cash SMS.
    Sms {
        /// Verbatim SMS body.
        raw_text: String,
    },
    /// Natural-language quick-add, e.g. `50 taxi cash` or `٥٠ تاكسي كاش`.
    QuickAdd {
        /// Verbatim quick-add text.
        text: String,
        /// Optional direction override (`debit` default or `credit`).
        direction: Option<String>,
    },
    /// Structured event from an Apple Pay / Shortcuts AppIntent.
    Structured {
        /// `debit` or `credit`.
        direction: String,
        /// Decimal string, e.g. `185.00`.
        amount: String,
        /// ISO-4217 code: EGP, USD, EUR, SAR.
        currency: String,
        /// Merchant display name.
        merchant: Option<String>,
        /// Counterparty handle or phone.
        counterparty: Option<String>,
        /// Intent bucket wire value.
        intent_bucket: Option<String>,
        /// Optional primary life category.
        primary_category_id: Option<Uuid>,
        /// Optional free-form note.
        note: Option<String>,
        /// Optional RFC 3339 occurrence timestamp.
        occurred_at: Option<String>,
    },
}

/// `POST /api/v1/finance/capture` and `/capture/dry-run` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct CaptureRequest {
    /// The capture source.
    pub source: CaptureSource,
    /// Explicit account override.
    pub account_id: Option<Uuid>,
    /// EGP-per-unit rate when the amount currency differs from the account.
    pub fx_rate: Option<String>,
}

/// `POST /api/v1/finance/capture` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct CaptureResponse {
    /// The stored (or replayed) transaction.
    pub transaction: TransactionDto,
    /// True when the Idempotency-Key had already been used.
    pub replayed: bool,
}

/// One transaction row.
#[derive(Debug, Serialize, ToSchema)]
pub struct TransactionDto {
    /// Primary key.
    pub id: Uuid,
    /// Owning account.
    pub account_id: Uuid,
    /// Owning account display name.
    pub account_name: String,
    /// `debit` or `credit`.
    pub direction: String,
    /// Decimal string.
    pub amount: String,
    /// ISO-4217 code.
    pub currency: String,
    /// Exact EGP equivalent when an explicit FX rate was supplied.
    pub egp_equivalent: Option<String>,
    /// Intent bucket wire value when known.
    pub intent_bucket: Option<String>,
    /// Merchant display name.
    pub merchant: Option<String>,
    /// InstaPay handle or wallet phone number.
    pub counterparty: Option<String>,
    /// Primary life category when assigned.
    pub primary_category_id: Option<Uuid>,
    /// Free-form user note.
    pub note: Option<String>,
    /// capture | manual | adjustment | transfer | recurring.
    pub source: String,
    /// `auto`, `pending_review` or `confirmed`.
    pub triage_status: String,
    /// Late-night discretionary impulse flag.
    pub impulse_flag: bool,
    /// Linked transfer leg when this row is part of an internal transfer.
    pub transfer_pair_id: Option<Uuid>,
    /// RFC 3339 capture timestamp.
    pub created_at: String,
    /// RFC 3339 last-update timestamp.
    pub updated_at: String,
}

impl From<&Transaction> for TransactionDto {
    fn from(transaction: &Transaction) -> Self {
        Self {
            id: transaction.id,
            account_id: transaction.account_id,
            account_name: transaction.account_name.clone(),
            direction: transaction.direction.as_str().to_owned(),
            amount: transaction.amount.to_string(),
            currency: transaction.currency.as_char3().to_owned(),
            egp_equivalent: transaction.egp_equivalent.map(|value| value.to_string()),
            intent_bucket: transaction
                .intent_bucket
                .map(|bucket| bucket.as_str().to_owned()),
            merchant: transaction.merchant.clone(),
            counterparty: transaction.counterparty.clone(),
            primary_category_id: transaction.primary_category_id,
            note: transaction.note.clone(),
            source: transaction.source.clone(),
            triage_status: transaction.triage_status.as_str().to_owned(),
            impulse_flag: transaction.impulse_flag,
            transfer_pair_id: transaction.transfer_pair_id,
            created_at: transaction.created_at.to_rfc3339(),
            updated_at: transaction.updated_at.to_rfc3339(),
        }
    }
}

/// `GET /api/v1/finance/transactions` query parameters.
#[derive(Debug, Deserialize, ToSchema)]
pub struct TransactionListQuery {
    /// Search across merchant, counterparty, note and amount (Arabic-folded).
    pub q: Option<String>,
    /// Opaque keyset cursor returned as `next_cursor`.
    pub cursor: Option<String>,
    /// Page size (default 50, max 200).
    pub limit: Option<String>,
    /// Restrict to one account.
    pub account_id: Option<String>,
    /// Restrict to one intent bucket.
    pub intent_bucket: Option<String>,
    /// Restrict to one triage status.
    pub triage_status: Option<String>,
    /// Restrict to one direction (`debit` / `credit`).
    pub direction: Option<String>,
    /// Inclusive lower bound date (`YYYY-MM-DD`, UTC).
    pub from: Option<String>,
    /// Inclusive upper bound date (`YYYY-MM-DD`, UTC).
    pub to: Option<String>,
    /// Restrict to one primary category.
    pub category_id: Option<String>,
}

/// `GET /api/v1/finance/transactions` envelope.
#[derive(Debug, Serialize, ToSchema)]
pub struct TransactionListResponse {
    /// Returned rows, newest first.
    pub items: Vec<TransactionDto>,
    /// Cursor for the next page when more rows exist.
    pub next_cursor: Option<String>,
}

/// `GET /api/v1/finance/accounts` row.
#[derive(Debug, Serialize, ToSchema)]
pub struct AccountDto {
    /// Primary key.
    pub id: Uuid,
    /// Display name.
    pub name: String,
    /// cash | bank | credit_card | wallet | investment | business.
    pub account_type: String,
    /// ISO-4217 code.
    pub currency: String,
    /// Decimal string balance.
    pub balance: String,
}

impl From<&Account> for AccountDto {
    fn from(account: &Account) -> Self {
        Self {
            id: account.id,
            name: account.name.clone(),
            account_type: account.account_type.clone(),
            currency: account.currency.as_char3().to_owned(),
            balance: account.balance.to_string(),
        }
    }
}

/// `POST /api/v1/finance/accounts` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct CreateAccountRequest {
    /// Display name.
    pub name: String,
    /// cash | bank | credit_card | wallet | investment | business.
    pub account_type: String,
    /// ISO-4217 code: EGP, USD, EUR, SAR.
    pub currency: String,
    /// Optional opening balance as a decimal string (defaults to 0).
    pub opening_balance: Option<String>,
}

/// `PATCH /api/v1/finance/accounts/{id}` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpdateAccountRequest {
    /// New display name (1-80 trimmed chars).
    pub name: Option<String>,
    /// New whitelisted type.
    pub account_type: Option<String>,
    /// New denomination (rejected with 422 `currency_immutable` when the account has rows).
    pub currency: Option<String>,
}

/// `POST /api/v1/finance/accounts/{id}/reconcile` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct ReconcileRequest {
    /// Actual balance observed by the user (decimal string, non-negative).
    pub actual_balance: String,
    /// Optional audit note.
    pub note: Option<String>,
}

/// `POST /api/v1/finance/accounts/{id}/reconcile` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct ReconcileResponse {
    /// Account after reconciliation.
    pub account: AccountDto,
    /// Created (or replayed) adjustment transaction; absent for a zero delta.
    pub adjustment: Option<TransactionDto>,
    /// True when the Idempotency-Key had already been used.
    pub replayed: bool,
}

/// `POST /api/v1/finance/transactions` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct CreateTransactionRequest {
    /// Target account.
    pub account_id: Uuid,
    /// `debit` or `credit`.
    pub direction: String,
    /// Exact positive decimal string (scale <= 4).
    pub amount: String,
    /// ISO-4217 code.
    pub currency: String,
    /// Merchant display name.
    pub merchant: Option<String>,
    /// Counterparty handle.
    pub counterparty: Option<String>,
    /// Intent bucket wire value.
    pub intent_bucket: Option<String>,
    /// Optional primary life category.
    pub primary_category_id: Option<Uuid>,
    /// Optional free-form note (max 500 chars).
    pub note: Option<String>,
    /// Optional RFC 3339 occurrence timestamp.
    pub occurred_at: Option<String>,
    /// Optional EGP-per-unit rate for cross-currency capture.
    pub fx_rate: Option<String>,
}

/// `PATCH /api/v1/finance/transactions/{id}` body.
///
/// Absent fields stay unchanged; explicit `null` clears nullable columns.
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpdateTransactionRequest {
    /// New intent bucket (`null` clears).
    #[serde(default, deserialize_with = "double_option")]
    #[schema(value_type = Option<String>)]
    pub intent_bucket: Option<Option<String>>,
    /// New primary category (`null` clears).
    #[serde(default, deserialize_with = "double_option")]
    #[schema(value_type = Option<Uuid>)]
    pub primary_category_id: Option<Option<Uuid>>,
    /// New merchant (`null` or empty clears).
    #[serde(default, deserialize_with = "double_option")]
    #[schema(value_type = Option<String>)]
    pub merchant: Option<Option<String>>,
    /// New counterparty (`null` or empty clears).
    #[serde(default, deserialize_with = "double_option")]
    #[schema(value_type = Option<String>)]
    pub counterparty: Option<Option<String>>,
    /// New note (`null` or empty clears).
    #[serde(default, deserialize_with = "double_option")]
    #[schema(value_type = Option<String>)]
    pub note: Option<Option<String>>,
    /// Optional explicit triage status.
    pub triage_status: Option<String>,
}

/// One bulk triage confirmation item.
#[derive(Debug, Deserialize, ToSchema)]
pub struct TriageConfirmItemDto {
    /// Target transaction.
    pub transaction_id: Uuid,
    /// Confirmed intent bucket wire value.
    pub intent_bucket: String,
    /// Optional note update.
    pub note: Option<String>,
    /// Optional primary category.
    pub primary_category_id: Option<Uuid>,
}

/// `POST /api/v1/finance/triage/confirm` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct TriageConfirmRequest {
    /// Up to 50 items.
    pub items: Vec<TriageConfirmItemDto>,
}

/// One failed bulk triage item.
#[derive(Debug, Serialize, ToSchema)]
pub struct TriageFailureDto {
    /// Target transaction.
    pub transaction_id: Uuid,
    /// Stable failure code.
    pub code: String,
}

/// `POST /api/v1/finance/triage/confirm` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct TriageBulkResponse {
    /// Successfully confirmed transactions.
    pub confirmed: Vec<TransactionDto>,
    /// Per-item failures.
    pub failed: Vec<TriageFailureDto>,
}

/// `POST /api/v1/finance/transfers` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct TransferRequest {
    /// Source account.
    pub from_account_id: Uuid,
    /// Destination account.
    pub to_account_id: Uuid,
    /// Exact positive decimal string.
    pub amount: String,
    /// ISO-4217 code (must match both accounts).
    pub currency: String,
    /// Optional note.
    pub note: Option<String>,
    /// Optional RFC 3339 occurrence timestamp.
    pub occurred_at: Option<String>,
}

/// `POST /api/v1/finance/transfers` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct TransferResponse {
    /// Outgoing (debit) leg.
    pub out: TransactionDto,
    /// Incoming (credit) leg.
    #[serde(rename = "in")]
    pub incoming: TransactionDto,
    /// True when the Idempotency-Key had already been used.
    pub replayed: bool,
}

/// `POST /api/v1/finance/capture/dry-run` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct DryRunResponse {
    /// Parsed direction.
    pub direction: String,
    /// Parsed decimal amount.
    pub amount: String,
    /// Parsed ISO-4217 code.
    pub currency: String,
    /// Parsed merchant.
    pub merchant: Option<String>,
    /// Parsed counterparty.
    pub counterparty: Option<String>,
    /// Parsed/classified intent bucket.
    pub intent_bucket: Option<String>,
    /// Effective triage status.
    pub triage_status: String,
    /// Guessed account id.
    pub account_id: Option<Uuid>,
    /// Guessed account name.
    pub account_name: Option<String>,
    /// `high`, `medium` or `none`.
    pub account_confidence: String,
    /// Matched institution when known.
    pub institution: Option<String>,
    /// Non-fatal parse diagnostics.
    pub parse_errors: Vec<String>,
}

impl From<DryRunPreview> for DryRunResponse {
    fn from(preview: DryRunPreview) -> Self {
        Self {
            direction: preview.direction.as_str().to_owned(),
            amount: preview.amount.to_string(),
            currency: preview.currency.as_char3().to_owned(),
            merchant: preview.merchant,
            counterparty: preview.counterparty,
            intent_bucket: preview
                .intent_bucket
                .map(|bucket| bucket.as_str().to_owned()),
            triage_status: preview.triage_status.as_str().to_owned(),
            account_id: preview.account_id,
            account_name: preview.account_name,
            account_confidence: preview.account_confidence,
            institution: preview.institution,
            parse_errors: preview.parse_errors,
        }
    }
}

/// `POST /api/v1/finance/recurring` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct CreateRecurringRequest {
    /// `income` or `bill`.
    pub direction: String,
    /// Display title.
    pub title: String,
    /// Decimal string amount.
    pub amount: String,
    /// ISO-4217 code.
    pub currency: String,
    /// Optional linked account.
    pub account_id: Option<Uuid>,
    /// `weekly`, `monthly` or `custom`.
    pub cadence: String,
    /// Anchor date, `YYYY-MM-DD`.
    pub anchor_date: String,
    /// Pre-charge alert lead in hours (defaults to 72).
    pub alert_lead_hours: Option<i16>,
}

/// `PATCH /api/v1/finance/recurring/{id}` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpdateRecurringRequest {
    /// New title.
    pub title: Option<String>,
    /// New amount decimal string.
    pub amount: Option<String>,
    /// New ISO-4217 code.
    pub currency: Option<String>,
    /// New cadence (`weekly`, `monthly`, `custom`).
    pub cadence: Option<String>,
    /// New anchor date (`YYYY-MM-DD`).
    pub anchor_date: Option<String>,
    /// Explicit next due date (`YYYY-MM-DD`).
    pub next_due_date: Option<String>,
    /// New linked account.
    pub account_id: Option<Uuid>,
    /// New alert lead hours.
    pub alert_lead_hours: Option<i16>,
    /// New active flag.
    pub active: Option<bool>,
}

/// `POST /api/v1/finance/recurring/{id}/pay` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct RecurringPayRequest {
    /// Optional account override.
    pub account_id: Option<Uuid>,
    /// Optional amount override.
    pub amount: Option<String>,
    /// Optional RFC 3339 occurrence timestamp.
    pub occurred_at: Option<String>,
    /// Optional note copied onto the transaction.
    pub note: Option<String>,
}

/// `POST /api/v1/finance/recurring/{id}/pay` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct RecurringPayResponse {
    /// Updated (or replayed) schedule.
    pub schedule: RecurringScheduleDto,
    /// Created (or replayed) transaction.
    pub transaction: TransactionDto,
    /// True when the Idempotency-Key had already been used.
    pub replayed: bool,
}

/// One recurring schedule.
#[derive(Debug, Serialize, ToSchema)]
pub struct RecurringScheduleDto {
    /// Primary key.
    pub id: Uuid,
    /// `income` or `bill`.
    pub direction: String,
    /// Display title.
    pub title: String,
    /// Decimal string amount.
    pub amount: String,
    /// ISO-4217 code.
    pub currency: String,
    /// Optional linked account.
    pub account_id: Option<Uuid>,
    /// `weekly`, `monthly` or `custom`.
    pub cadence: String,
    /// Anchor date, `YYYY-MM-DD`.
    pub anchor_date: String,
    /// Next occurrence, `YYYY-MM-DD`.
    pub next_due_date: String,
    /// Pre-charge alert lead in hours.
    pub alert_lead_hours: i16,
    /// Active flag.
    pub active: bool,
}

impl From<&RecurringSchedule> for RecurringScheduleDto {
    fn from(schedule: &RecurringSchedule) -> Self {
        Self {
            id: schedule.id,
            direction: schedule.direction.clone(),
            title: schedule.title.clone(),
            amount: schedule.amount.to_string(),
            currency: schedule.currency.as_char3().to_owned(),
            account_id: schedule.account_id,
            cadence: schedule.cadence.as_str().to_owned(),
            anchor_date: schedule.anchor_date.to_string(),
            next_due_date: schedule.next_due_date.to_string(),
            alert_lead_hours: schedule.alert_lead_hours,
            active: schedule.active,
        }
    }
}

/// One 72h pre-charge alert entry.
#[derive(Debug, Serialize, ToSchema)]
pub struct RecurringAlertDto {
    /// The schedule entering its 72h window.
    pub schedule: RecurringScheduleDto,
    /// RFC 3339 instant the 72h window opened.
    pub alert_opens_at: String,
    /// Whole hours until the charge (negative when overdue).
    pub hours_until_due: i64,
}

impl From<&RecurringAlert> for RecurringAlertDto {
    fn from(alert: &RecurringAlert) -> Self {
        Self {
            schedule: RecurringScheduleDto::from(&alert.schedule),
            alert_opens_at: alert.alert_opens_at.to_rfc3339(),
            hours_until_due: alert.hours_until_due,
        }
    }
}

/// Exact-decimal month bucket in the finance summary.
#[derive(Debug, Serialize, ToSchema)]
pub struct MonthSummaryDto {
    /// Credits in the reference month.
    pub income: String,
    /// Debits in the reference month.
    pub expense: String,
    /// `income - expense`.
    pub net: String,
}

/// One currency balance entry.
#[derive(Debug, Serialize, ToSchema)]
pub struct CurrencyBalanceDto {
    /// ISO-4217 code.
    pub currency: String,
    /// Exact summed balance.
    pub balance: String,
}

/// One net-spend bucket total with basis-point share.
#[derive(Debug, Serialize, ToSchema)]
pub struct BucketTotalDto {
    /// Intent bucket wire value.
    pub bucket: String,
    /// Exact signed net outflow.
    pub total: String,
    /// Share of positive bucket totals in basis points (0..=10000).
    pub share_bps: i64,
}

/// Runway block of the finance summary.
#[derive(Debug, Serialize, ToSchema)]
pub struct RunwayDto {
    /// Runway in tenths of a month.
    pub months_tenths: i64,
    /// Liquid reserves (cash + bank + wallet) in the summary currency.
    pub liquid_reserves: String,
    /// Average monthly overhead over the runway window.
    pub monthly_overhead: String,
    /// Number of months in the trailing window.
    pub window_months: u32,
    /// False when the window has no overhead.
    pub has_overhead: bool,
}

/// `GET /api/v1/finance/summary` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct FinanceSummaryDto {
    /// Summary currency.
    pub currency: String,
    /// Total balance across accounts of the summary currency.
    pub total_balance: String,
    /// Balances summed per currency across every account.
    pub balances_by_currency: Vec<CurrencyBalanceDto>,
    /// Month block.
    pub month: MonthSummaryDto,
    /// Canonical five spending buckets (always present).
    pub bucket_totals: Vec<BucketTotalDto>,
    /// Runway block.
    pub runway: RunwayDto,
    /// Transactions awaiting triage confirmation.
    pub pending_triage_count: i64,
    /// Active recurring bills due inside the reference month.
    pub bills_due_count: i64,
}

impl From<&FinanceSummary> for FinanceSummaryDto {
    fn from(summary: &FinanceSummary) -> Self {
        Self {
            currency: summary.currency.as_char3().to_owned(),
            total_balance: summary.total_balance.to_string(),
            balances_by_currency: summary
                .balances_by_currency
                .iter()
                .map(|entry| CurrencyBalanceDto {
                    currency: entry.currency.as_char3().to_owned(),
                    balance: entry.balance.to_string(),
                })
                .collect(),
            month: MonthSummaryDto {
                income: summary.month.income.to_string(),
                expense: summary.month.expense.to_string(),
                net: summary.month.net.to_string(),
            },
            bucket_totals: summary
                .bucket_totals
                .iter()
                .map(|entry| BucketTotalDto {
                    bucket: entry.bucket.as_str().to_owned(),
                    total: entry.total.to_string(),
                    share_bps: entry.share_bps,
                })
                .collect(),
            runway: RunwayDto {
                months_tenths: summary.runway.months_tenths,
                liquid_reserves: summary.runway.liquid_reserves.to_string(),
                monthly_overhead: summary.runway.monthly_overhead.to_string(),
                window_months: summary.runway.window_months,
                has_overhead: summary.runway.has_overhead,
            },
            pending_triage_count: summary.pending_triage_count,
            bills_due_count: summary.bills_due_count,
        }
    }
}

/// One finance budget row.
#[derive(Debug, Serialize, ToSchema)]
pub struct FinanceBudgetDto {
    /// Primary key.
    pub id: Uuid,
    /// Bucket the budget applies to.
    pub intent_bucket: Option<String>,
    /// Optional category scope.
    pub primary_category_id: Option<Uuid>,
    /// Exact monthly limit.
    pub monthly_limit: String,
    /// ISO-4217 code.
    pub currency: String,
}

impl From<&Budget> for FinanceBudgetDto {
    fn from(budget: &Budget) -> Self {
        Self {
            id: budget.id,
            intent_bucket: budget.intent_bucket.clone(),
            primary_category_id: budget.primary_category_id,
            monthly_limit: budget.monthly_limit.to_string(),
            currency: budget.currency.as_char3().to_owned(),
        }
    }
}

/// `PUT /api/v1/finance/budgets/{intent_bucket}` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct PutBudgetRequest {
    /// Exact positive decimal monthly limit.
    pub monthly_limit: String,
    /// ISO-4217 code.
    pub currency: String,
}

/// One life category row.
#[derive(Debug, Serialize, ToSchema)]
pub struct CategoryDto {
    /// Primary key.
    pub id: Uuid,
    /// Owning pillar.
    pub pillar_id: Uuid,
    /// Optional parent category.
    pub parent_category_id: Option<Uuid>,
    /// Display name.
    pub name: String,
    /// Unique slug per user.
    pub slug: String,
    /// Icon key.
    pub icon_key: Option<String>,
    /// Optional color override.
    pub color_override_hex: Option<String>,
    /// Pinned hub flag.
    pub is_pinned_hub: bool,
}

impl From<&LifeCategory> for CategoryDto {
    fn from(category: &LifeCategory) -> Self {
        Self {
            id: category.id,
            pillar_id: category.pillar_id,
            parent_category_id: category.parent_category_id,
            name: category.name.clone(),
            slug: category.slug.clone(),
            icon_key: category.icon_key.clone(),
            color_override_hex: category.color_override_hex.clone(),
            is_pinned_hub: category.is_pinned_hub,
        }
    }
}

/// Shortcuts automation block mirrored from the client JSON templates.
#[derive(Debug, Serialize, ToSchema)]
pub struct ShortcutAutomationDto {
    /// Automation trigger.
    pub trigger: String,
    /// Run the shortcut immediately.
    pub run_immediately: bool,
    /// Filter incoming messages by sender id.
    pub filter_by_sender: bool,
}

/// Shortcuts intent parameters mirrored from the client JSON templates.
#[derive(Debug, Serialize, ToSchema)]
pub struct ShortcutIntentParametersDto {
    /// Raw message text binding.
    #[serde(rename = "rawText")]
    pub raw_text: String,
    /// Sender binding.
    pub sender: String,
    /// Timestamp binding hint.
    pub timestamp: String,
}

/// Shortcuts intent block mirrored from the client JSON templates.
#[derive(Debug, Serialize, ToSchema)]
pub struct ShortcutIntentDto {
    /// Intent name.
    pub name: String,
    /// Parameter bindings.
    pub parameters: ShortcutIntentParametersDto,
}

/// One allowlisted Shortcuts template.
#[derive(Debug, Serialize, ToSchema)]
pub struct ShortcutTemplateDto {
    /// Template type key (`type` in JSON).
    #[serde(rename = "type")]
    pub template_type: String,
    /// Institution display name.
    pub institution: String,
    /// English display name.
    pub display_name_en: String,
    /// Arabic display name.
    pub display_name_ar: String,
    /// SMS sender ids.
    pub sender_ids: Vec<String>,
    /// English trigger keywords.
    pub trigger_keywords_en: Vec<String>,
    /// Arabic trigger keywords.
    pub trigger_keywords_ar: Vec<String>,
    /// Supported ISO-4217 currencies.
    pub currencies: Vec<String>,
    /// Automation block.
    pub automation: ShortcutAutomationDto,
    /// Intent block.
    pub intent: ShortcutIntentDto,
    /// Client artifact reference path.
    pub artifact_ref: String,
    /// Optional hosted install URL.
    pub install_url: Option<String>,
}

impl From<&ShortcutTemplate> for ShortcutTemplateDto {
    fn from(template: &ShortcutTemplate) -> Self {
        Self {
            template_type: template.template_type.to_owned(),
            institution: template.institution.to_owned(),
            display_name_en: template.display_name_en.to_owned(),
            display_name_ar: template.display_name_ar.to_owned(),
            sender_ids: template.sender_ids.iter().map(|s| (*s).to_owned()).collect(),
            trigger_keywords_en: template
                .trigger_keywords_en
                .iter()
                .map(|s| (*s).to_owned())
                .collect(),
            trigger_keywords_ar: template
                .trigger_keywords_ar
                .iter()
                .map(|s| (*s).to_owned())
                .collect(),
            currencies: template.currencies.iter().map(|s| (*s).to_owned()).collect(),
            automation: ShortcutAutomationDto {
                trigger: "message_received".to_owned(),
                run_immediately: true,
                filter_by_sender: true,
            },
            intent: ShortcutIntentDto {
                name: "CaptureBankSmsIntent".to_owned(),
                parameters: ShortcutIntentParametersDto {
                    raw_text: "Shortcut Input (Message content)".to_owned(),
                    sender: "Shortcut Input (Sender)".to_owned(),
                    timestamp: "Optional — omit for a stable sender+text key; wire the message date when available"
                        .to_owned(),
                },
            },
            artifact_ref: template.artifact_ref.to_owned(),
            install_url: template.install_url.map(str::to_owned),
        }
    }
}

/// One client shortcut review event.
#[derive(Debug, Deserialize, ToSchema)]
pub struct ShortcutEventDto {
    /// Event id (primary idempotency key).
    pub id: Option<String>,
    /// Alternate event id.
    pub client_event_id: Option<String>,
    /// Event type (`review_action`).
    #[serde(rename = "type")]
    pub event_type: String,
    /// Action (`confirm` or `edit`).
    pub action: String,
    /// Target transaction.
    pub transaction_id: Uuid,
    /// RFC 3339 event timestamp.
    pub occurred_at_iso: String,
}

/// `POST /api/v1/finance/shortcuts/events` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct ShortcutEventsRequest {
    /// Up to 100 events.
    pub events: Vec<ShortcutEventDto>,
}

/// `POST /api/v1/finance/shortcuts/events` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct ShortcutEventsResponse {
    /// Events applied to a transaction.
    pub applied: usize,
    /// Duplicate, unknown or invalid events.
    pub skipped: usize,
}
