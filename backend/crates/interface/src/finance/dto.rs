//! Request/response bodies for `/api/v1/finance/*`.
//!
//! Amounts travel as **decimal strings** so JSON never passes through a float
//! (Doc 03 §4.3, Doc 06 §2.3-4).

use lifeos_application::finance::ports::{Account, RecurringSchedule, Transaction};
use lifeos_application::finance::service::RecurringAlert;
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

/// One capture source, tagged by `source_kind`.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(tag = "source_kind", rename_all = "snake_case")]
pub enum CaptureSource {
    /// Raw Egyptian bank / InstaPay / Vodafone Cash SMS.
    Sms {
        /// Verbatim SMS body.
        raw_text: String,
    },
    /// Natural-language quick-add, e.g. `50 taxi cash`.
    QuickAdd {
        /// Verbatim quick-add text.
        text: String,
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
    },
}

/// `POST /api/v1/finance/capture` body.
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
    /// `auto`, `pending_review` or `confirmed`.
    pub triage_status: String,
    /// Linked transfer leg when this row is part of an internal transfer.
    pub transfer_pair_id: Option<Uuid>,
    /// RFC 3339 capture timestamp.
    pub created_at: String,
}

impl From<&Transaction> for TransactionDto {
    fn from(transaction: &Transaction) -> Self {
        Self {
            id: transaction.id,
            account_id: transaction.account_id,
            direction: transaction.direction.as_str().to_owned(),
            amount: transaction.amount.to_string(),
            currency: transaction.currency.as_char3().to_owned(),
            egp_equivalent: transaction.egp_equivalent.map(|value| value.to_string()),
            intent_bucket: transaction
                .intent_bucket
                .map(|bucket| bucket.as_str().to_owned()),
            merchant: transaction.merchant.clone(),
            counterparty: transaction.counterparty.clone(),
            triage_status: transaction.triage_status.as_str().to_owned(),
            transfer_pair_id: transaction.transfer_pair_id,
            created_at: transaction.created_at.to_rfc3339(),
        }
    }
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
    /// The schedule entering its window.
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
