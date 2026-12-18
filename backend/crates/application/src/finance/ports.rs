//! Repository, clock-free ports and domain-event publisher for finance
//! (Doc 06 §2.2 hexagonal boundaries).

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::finance::intent::IntentBucket;
use lifeos_domain::finance::ledger::Direction;
use lifeos_domain::finance::money::Currency;
use lifeos_domain::finance::recurring::Cadence;
use rust_decimal::Decimal;
use uuid::Uuid;

use super::error::FinanceError;

/// `transactions.triage_status` (Doc 07 §2).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TriageStatus {
    /// Deterministic extraction confident; logged silently.
    Auto,
    /// Ambiguous; needs a 1-tap triage confirmation (Doc 04 §2.1-3).
    PendingReview,
    /// User-authored capture.
    Confirmed,
}

impl TriageStatus {
    /// Wire form stored in PostgreSQL.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Auto => "auto",
            Self::PendingReview => "pending_review",
            Self::Confirmed => "confirmed",
        }
    }

    /// Parses the stored wire form.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        match value {
            "auto" => Some(Self::Auto),
            "pending_review" => Some(Self::PendingReview),
            "confirmed" => Some(Self::Confirmed),
            _ => None,
        }
    }
}

/// One `accounts` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Account {
    /// Primary key.
    pub id: Uuid,
    /// Display name.
    pub name: String,
    /// cash | bank | credit_card | wallet | investment | business.
    pub account_type: String,
    /// Denomination of the account.
    pub currency: Currency,
    /// Exact current balance.
    pub balance: Decimal,
    /// Creation timestamp.
    pub created_at: DateTime<Utc>,
}

/// Account creation input.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewAccount {
    /// Display name.
    pub name: String,
    /// Account type.
    pub account_type: String,
    /// Denomination.
    pub currency: Currency,
    /// Opening balance (defaults to zero at the HTTP edge).
    pub opening_balance: Decimal,
}

/// One `transactions` row with its account type joined in.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Transaction {
    /// Primary key.
    pub id: Uuid,
    /// Owning account.
    pub account_id: Uuid,
    /// Owning account type (for wallet / InstaPay pairing).
    pub account_type: String,
    /// Ledger direction.
    pub direction: Direction,
    /// Exact amount.
    pub amount: Decimal,
    /// Denomination.
    pub currency: Currency,
    /// EGP equivalent when an explicit FX rate was supplied.
    pub egp_equivalent: Option<Decimal>,
    /// Intent bucket when known.
    pub intent_bucket: Option<IntentBucket>,
    /// Merchant / counterparty display name.
    pub merchant: Option<String>,
    /// InstaPay handle or wallet phone number.
    pub counterparty: Option<String>,
    /// Verbatim source (SMS text) for audit.
    pub raw_source: Option<String>,
    /// Triage state.
    pub triage_status: TriageStatus,
    /// Impulse flag (Laya noul head; set by later UI tasks).
    pub impulse_flag: bool,
    /// Linked transfer leg when this row is part of an internal transfer.
    pub transfer_pair_id: Option<Uuid>,
    /// Capture timestamp.
    pub created_at: DateTime<Utc>,
}

/// Insert input for one transaction plus its balance effect.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewTransaction {
    /// Target account.
    pub account_id: Uuid,
    /// Ledger direction.
    pub direction: Direction,
    /// Exact amount.
    pub amount: Decimal,
    /// Denomination.
    pub currency: Currency,
    /// Exact balance effect in the account currency (equals `amount` unless
    /// the capture was cross-currency with an explicit `fx_rate`).
    pub balance_amount: Decimal,
    /// EGP equivalent when an explicit FX rate was supplied.
    pub egp_equivalent: Option<Decimal>,
    /// Intent bucket when known.
    pub intent_bucket: Option<IntentBucket>,
    /// Merchant / counterparty display name.
    pub merchant: Option<String>,
    /// InstaPay handle or wallet phone number.
    pub counterparty: Option<String>,
    /// Verbatim source (SMS text) for audit.
    pub raw_source: Option<String>,
    /// Triage state.
    pub triage_status: TriageStatus,
    /// Impulse flag.
    pub impulse_flag: bool,
    /// Mandatory deduplication key (Doc 06 §2.3-5).
    pub idempotency_key: String,
}

/// Outcome of an idempotent insert.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RecordOutcome {
    /// The stored row (new or pre-existing).
    pub transaction: Transaction,
    /// False when the idempotency key had already been recorded.
    pub created: bool,
}

/// One `finance_recurring_schedules` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RecurringSchedule {
    /// Primary key.
    pub id: Uuid,
    /// income | bill.
    pub direction: String,
    /// Display title.
    pub title: String,
    /// Exact amount.
    pub amount: Decimal,
    /// Denomination.
    pub currency: Currency,
    /// Optional linked account.
    pub account_id: Option<Uuid>,
    /// weekly | monthly | custom.
    pub cadence: Cadence,
    /// Anchor date chosen by the user.
    pub anchor_date: NaiveDate,
    /// Next occurrence.
    pub next_due_date: NaiveDate,
    /// Pre-charge alert lead in hours (default 72).
    pub alert_lead_hours: i16,
    /// Active flag.
    pub active: bool,
}

/// Recurring schedule creation input.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewRecurringSchedule {
    /// income | bill.
    pub direction: String,
    /// Display title.
    pub title: String,
    /// Exact amount.
    pub amount: Decimal,
    /// Denomination.
    pub currency: Currency,
    /// Optional linked account.
    pub account_id: Option<Uuid>,
    /// Cadence.
    pub cadence: Cadence,
    /// Anchor date.
    pub anchor_date: NaiveDate,
    /// Pre-charge alert lead in hours.
    pub alert_lead_hours: i16,
    /// Next occurrence computed by the use case.
    pub next_due_date: NaiveDate,
}

/// Persistence port for `accounts`.
#[async_trait]
pub trait AccountRepository: Send + Sync {
    /// Inserts one tenanted account.
    async fn create(&self, user_id: Uuid, new: &NewAccount) -> Result<Account, FinanceError>;

    /// Lists this user's accounts (oldest first).
    async fn list(&self, user_id: Uuid) -> Result<Vec<Account>, FinanceError>;

    /// Finds one account by id for this user.
    async fn find(&self, user_id: Uuid, account_id: Uuid) -> Result<Option<Account>, FinanceError>;
}

/// Persistence port for `transactions`.
#[async_trait]
pub trait TransactionRepository: Send + Sync {
    /// Inserts a transaction and applies its balance delta in one DB
    /// transaction. A duplicate `(user_id, idempotency_key)` returns the
    /// original row with `created = false` (AC2).
    async fn record(
        &self,
        user_id: Uuid,
        new: &NewTransaction,
        occurred_at: DateTime<Utc>,
    ) -> Result<RecordOutcome, FinanceError>;

    /// Finds a previously recorded transaction by idempotency key.
    async fn find_by_idempotency_key(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
    ) -> Result<Option<Transaction>, FinanceError>;

    /// Lists this user's transactions, newest first.
    async fn list(&self, user_id: Uuid, limit: i64) -> Result<Vec<Transaction>, FinanceError>;

    /// Most recent unpaired transaction of `direction` on another account,
    /// created at or after `since` (candidate for internal transfer pairing).
    async fn find_transfer_candidate(
        &self,
        user_id: Uuid,
        account_id: Uuid,
        direction: Direction,
        amount: Decimal,
        since: DateTime<Utc>,
    ) -> Result<Option<Transaction>, FinanceError>;

    /// Links two rows as an internal transfer and marks both
    /// `intent_bucket = internal_transfer`.
    async fn link_pair(&self, user_id: Uuid, first: Uuid, second: Uuid)
        -> Result<(), FinanceError>;

    /// Counts this user's transactions awaiting 1-tap triage
    /// (`triage_status = 'pending_review'`).
    async fn count_pending_triage(&self, user_id: Uuid) -> Result<u64, FinanceError>;

    /// Counts earlier same-merchant same-amount captures since `since`,
    /// excluding `exclude` (deterministic subscription recurrence signal,
    /// Doc 07 §4.1-21).
    async fn count_similar(
        &self,
        user_id: Uuid,
        merchant: &str,
        amount: Decimal,
        currency: Currency,
        since: DateTime<Utc>,
        exclude: Uuid,
    ) -> Result<i64, FinanceError>;
}

/// Persistence port for `finance_recurring_schedules`.
#[async_trait]
pub trait RecurringScheduleRepository: Send + Sync {
    /// Inserts one schedule.
    async fn create(
        &self,
        user_id: Uuid,
        new: &NewRecurringSchedule,
    ) -> Result<RecurringSchedule, FinanceError>;

    /// Lists this user's schedules.
    async fn list(&self, user_id: Uuid) -> Result<Vec<RecurringSchedule>, FinanceError>;
}

/// Domain events emitted by Module 4 (Doc 03 module metadata line 13).
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum FinanceEvent {
    /// `transaction.captured`
    TransactionCaptured {
        /// Stored transaction id.
        transaction_id: Uuid,
        /// Ledger direction.
        direction: Direction,
        /// Exact amount.
        amount: Decimal,
        /// Denomination.
        currency: Currency,
        /// Final intent bucket (after pairing).
        intent_bucket: Option<IntentBucket>,
    },
    /// `subscription.detected`
    SubscriptionDetected {
        /// Merchant name.
        merchant: String,
        /// Exact charge.
        amount: Decimal,
        /// Denomination.
        currency: Currency,
    },
}

/// Publishes finance domain events (Doc 03 module ownership).
#[async_trait]
pub trait FinanceEventPublisher: Send + Sync {
    /// Publishes one event for `user_id`. Publishing must not fail the
    /// capture; transports log or retry internally.
    async fn publish(&self, user_id: Uuid, event: FinanceEvent);
}
