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

/// PATCH input for an account; `None` leaves the stored value unchanged.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct AccountUpdate {
    /// New display name.
    pub name: Option<String>,
    /// New account type.
    pub account_type: Option<String>,
    /// New denomination (rejected when ledger rows exist).
    pub currency: Option<Currency>,
}

/// Outcome of deleting an account.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AccountDeleteOutcome {
    /// The account was deleted.
    Deleted,
    /// No such account for this user.
    NotFound,
    /// The account still owns transactions; nothing was deleted.
    HasTransactions,
}

/// One `transactions` row with its account name/type joined in.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Transaction {
    /// Primary key.
    pub id: Uuid,
    /// Owning account.
    pub account_id: Uuid,
    /// Owning account display name.
    pub account_name: String,
    /// Owning account type (for wallet / InstaPay pairing).
    pub account_type: String,
    /// Ledger direction.
    pub direction: Direction,
    /// Exact amount.
    pub amount: Decimal,
    /// Denomination.
    pub currency: Currency,
    /// Exact balance effect in the account currency.
    pub balance_amount: Decimal,
    /// EGP equivalent when an explicit FX rate was supplied.
    pub egp_equivalent: Option<Decimal>,
    /// Intent bucket when known.
    pub intent_bucket: Option<IntentBucket>,
    /// Merchant / counterparty display name.
    pub merchant: Option<String>,
    /// InstaPay handle or wallet phone number.
    pub counterparty: Option<String>,
    /// Primary life category when assigned.
    pub primary_category_id: Option<Uuid>,
    /// Free-form user note.
    pub note: Option<String>,
    /// Verbatim source (SMS text) for audit; never exposed over HTTP.
    pub raw_source: Option<String>,
    /// capture | manual | adjustment | transfer.
    pub source: String,
    /// Triage state.
    pub triage_status: TriageStatus,
    /// Impulse flag computed by the late-night discretionary policy.
    pub impulse_flag: bool,
    /// Linked transfer leg when this row is part of an internal transfer.
    pub transfer_pair_id: Option<Uuid>,
    /// Capture timestamp.
    pub created_at: DateTime<Utc>,
    /// Last update timestamp.
    pub updated_at: DateTime<Utc>,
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
    /// Primary life category when assigned.
    pub primary_category_id: Option<Uuid>,
    /// Free-form user note.
    pub note: Option<String>,
    /// Verbatim source (SMS text) for audit.
    pub raw_source: Option<String>,
    /// capture | manual | adjustment | transfer.
    pub source: String,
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

/// Filters and keyset cursor for `GET /api/v1/finance/transactions`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TransactionQuery {
    /// Normalised search token (already lowercased/folded by the service).
    pub q: Option<String>,
    /// Restrict to one account.
    pub account_id: Option<Uuid>,
    /// Restrict to one intent bucket.
    pub intent_bucket: Option<IntentBucket>,
    /// Restrict to one triage status.
    pub triage_status: Option<TriageStatus>,
    /// Restrict to one direction.
    pub direction: Option<Direction>,
    /// Inclusive lower bound on `created_at`.
    pub from: Option<DateTime<Utc>>,
    /// Exclusive upper bound on `created_at`.
    pub to: Option<DateTime<Utc>>,
    /// Restrict to one primary category.
    pub category_id: Option<Uuid>,
    /// Exclusive keyset cursor `(created_at, id)`.
    pub cursor: Option<(DateTime<Utc>, Uuid)>,
    /// Page size (already clamped by the service).
    pub limit: i64,
}

impl Default for TransactionQuery {
    fn default() -> Self {
        Self {
            q: None,
            account_id: None,
            intent_bucket: None,
            triage_status: None,
            direction: None,
            from: None,
            to: None,
            category_id: None,
            cursor: None,
            limit: 50,
        }
    }
}

/// One keyset page of ledger rows.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TransactionPage {
    /// Returned rows, newest first.
    pub items: Vec<Transaction>,
    /// Cursor to pass as `cursor=` for the next page, when more rows exist.
    pub next_cursor: Option<(DateTime<Utc>, Uuid)>,
}

/// PATCH input for a transaction; outer `None` means "leave unchanged",
/// inner `None` clears the column.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
#[allow(clippy::option_option)]
pub struct TransactionUpdate {
    /// New intent bucket (or clear).
    pub intent_bucket: Option<Option<IntentBucket>>,
    /// New primary category (or clear).
    pub primary_category_id: Option<Option<Uuid>>,
    /// New merchant (or clear).
    pub merchant: Option<Option<String>>,
    /// New counterparty (or clear).
    pub counterparty: Option<Option<String>>,
    /// New note (or clear).
    pub note: Option<Option<String>>,
    /// Explicit triage status override.
    pub triage_status: Option<TriageStatus>,
    /// Recomputed impulse flag.
    pub impulse_flag: Option<bool>,
}

/// Outcome of deleting one transaction (or its pair).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DeleteTransactionOutcome {
    /// The row (and optional partner leg) was deleted and balances reversed.
    Deleted,
    /// No such transaction for this user.
    NotFound,
}

/// Input for an atomic paired internal transfer.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewTransfer {
    /// Source account.
    pub from_account_id: Uuid,
    /// Destination account.
    pub to_account_id: Uuid,
    /// Exact amount (same currency on both accounts).
    pub amount: Decimal,
    /// Denomination.
    pub currency: Currency,
    /// Optional note copied onto both legs.
    pub note: Option<String>,
    /// Merchant label on the outgoing leg.
    pub merchant_out: Option<String>,
    /// Merchant label on the incoming leg.
    pub merchant_in: Option<String>,
    /// Mandatory deduplication key.
    pub idempotency_key: String,
}

/// Result of an idempotent paired transfer.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TransferOutcome {
    /// Outgoing (debit) leg.
    pub out: Transaction,
    /// Incoming (credit) leg.
    pub r#in: Transaction,
    /// False when the idempotency key had already been recorded.
    pub created: bool,
}

/// Result of reconciling an account to an actual balance.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ReconcileOutcome {
    /// The account after reconciliation.
    pub account: Account,
    /// Created (or replayed) adjustment transaction; `None` for a zero-delta
    /// no-op.
    pub adjustment: Option<Transaction>,
    /// True when the Idempotency-Key had already been recorded.
    pub replayed: bool,
}

/// Exact-decimal aggregates over the complete ledger.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct LedgerAggregates {
    /// Credits inside the reference month (net-spend buckets only).
    pub month_income: Decimal,
    /// Debits inside the reference month (net-spend buckets only).
    pub month_expense: Decimal,
    /// Net outflow per spending bucket inside the reference month.
    pub bucket_totals: Vec<(IntentBucket, Decimal)>,
    /// Debits across the trailing runway window.
    pub window_expense: Decimal,
    /// Count of rows awaiting triage confirmation.
    pub pending_triage_count: i64,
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

/// Atomic payment input for a recurring schedule.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RecurringPayment {
    /// Account that receives/pays the movement.
    pub account_id: Uuid,
    /// Exact amount.
    pub amount: Decimal,
    /// Denomination (must match the account).
    pub currency: Currency,
    /// Ledger direction derived from schedule.direction.
    pub direction: Direction,
    /// Optional note copied onto the transaction.
    pub note: Option<String>,
    /// Next due date after this occurrence (`advance_due`).
    pub next_due_date: NaiveDate,
    /// Mandatory deduplication key.
    pub idempotency_key: String,
}

/// Result of paying one recurring occurrence.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RecurringPayOutcome {
    /// Updated schedule (advanced on first application; unchanged on replay).
    pub schedule: RecurringSchedule,
    /// Created (or replayed) transaction.
    pub transaction: Transaction,
    /// True when the Idempotency-Key had already been recorded.
    pub replayed: bool,
}

/// One `budgets` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Budget {
    /// Primary key.
    pub id: Uuid,
    /// Bucket the budget applies to.
    pub intent_bucket: Option<String>,
    /// Optional category scoped budget.
    pub primary_category_id: Option<Uuid>,
    /// Exact monthly limit.
    pub monthly_limit: Decimal,
    /// Denomination.
    pub currency: Currency,
    /// Creation timestamp.
    pub created_at: DateTime<Utc>,
    /// Last update timestamp.
    pub updated_at: DateTime<Utc>,
}

/// One `life_categories` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LifeCategory {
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

/// One client shortcut review event.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ShortcutEventRecord {
    /// Client event id (primary idempotency key).
    pub event_id: String,
    /// Event type, e.g. `review_action`.
    pub event_type: String,
    /// Action, e.g. `confirm` or `edit`.
    pub action: String,
    /// Target transaction id.
    pub transaction_id: Uuid,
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

    /// Updates the supplied fields atomically; currency changes are rejected
    /// with `currency_immutable` when ledger rows exist.
    async fn update(
        &self,
        user_id: Uuid,
        account_id: Uuid,
        update: &AccountUpdate,
    ) -> Result<Option<Account>, FinanceError>;

    /// Hard-deletes the account only when it has no transactions.
    async fn delete_if_empty(
        &self,
        user_id: Uuid,
        account_id: Uuid,
    ) -> Result<AccountDeleteOutcome, FinanceError>;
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

    /// Finds one tenanted transaction.
    async fn find(
        &self,
        user_id: Uuid,
        transaction_id: Uuid,
    ) -> Result<Option<Transaction>, FinanceError>;

    /// Lists this user's transactions, newest first.
    async fn list(&self, user_id: Uuid, limit: i64) -> Result<Vec<Transaction>, FinanceError>;

    /// Searches/filters with keyset pagination.
    async fn search(
        &self,
        user_id: Uuid,
        query: &TransactionQuery,
    ) -> Result<TransactionPage, FinanceError>;

    /// Applies a partial update and returns the stored row.
    async fn update(
        &self,
        user_id: Uuid,
        transaction_id: Uuid,
        update: &TransactionUpdate,
        now: DateTime<Utc>,
    ) -> Result<Option<Transaction>, FinanceError>;

    /// Deletes one transaction (optionally its paired leg) and reverses
    /// balance deltas atomically.
    async fn delete(
        &self,
        user_id: Uuid,
        transaction_id: Uuid,
        delete_pair: bool,
    ) -> Result<DeleteTransactionOutcome, FinanceError>;

    /// Creates both legs of an internal transfer atomically with idempotency.
    async fn create_transfer(
        &self,
        user_id: Uuid,
        new: &NewTransfer,
        occurred_at: DateTime<Utc>,
    ) -> Result<TransferOutcome, FinanceError>;

    /// Locks the account row, applies the exact delta as an auditable
    /// adjustment transaction and returns the updated account.
    async fn reconcile(
        &self,
        user_id: Uuid,
        account_id: Uuid,
        actual_balance: Decimal,
        note: Option<String>,
        idempotency_key: &str,
        now: DateTime<Utc>,
    ) -> Result<ReconcileOutcome, FinanceError>;

    /// Exact-decimal aggregates over every row (no limit).
    async fn summary_aggregates(
        &self,
        user_id: Uuid,
        currency: Currency,
        month_start: DateTime<Utc>,
        month_end: DateTime<Utc>,
        window_start: DateTime<Utc>,
    ) -> Result<LedgerAggregates, FinanceError>;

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

    /// Finds one schedule by id for this user.
    async fn find(
        &self,
        user_id: Uuid,
        schedule_id: Uuid,
    ) -> Result<Option<RecurringSchedule>, FinanceError>;

    /// Replaces the mutable fields of one schedule.
    async fn update(
        &self,
        user_id: Uuid,
        schedule: &RecurringSchedule,
    ) -> Result<Option<RecurringSchedule>, FinanceError>;

    /// Deletes one schedule; returns false when absent.
    async fn delete(&self, user_id: Uuid, schedule_id: Uuid) -> Result<bool, FinanceError>;

    /// Atomically records the payment transaction (with idempotency) and
    /// advances `next_due_date`.
    async fn pay(
        &self,
        user_id: Uuid,
        schedule_id: Uuid,
        payment: &RecurringPayment,
        occurred_at: DateTime<Utc>,
    ) -> Result<RecurringPayOutcome, FinanceError>;

    /// Counts active schedules due on or before `through`.
    async fn count_due(&self, user_id: Uuid, through: NaiveDate) -> Result<i64, FinanceError>;
}

/// Persistence port for `budgets`.
#[async_trait]
pub trait BudgetRepository: Send + Sync {
    /// Lists this user's budgets.
    async fn list(&self, user_id: Uuid) -> Result<Vec<Budget>, FinanceError>;

    /// Inserts or updates the bucket budget for this user.
    async fn upsert(
        &self,
        user_id: Uuid,
        intent_bucket: IntentBucket,
        monthly_limit: Decimal,
        currency: Currency,
    ) -> Result<Budget, FinanceError>;
}

/// Persistence port for `life_categories`.
#[async_trait]
pub trait CategoryRepository: Send + Sync {
    /// Lists this user's life categories.
    async fn list(&self, user_id: Uuid) -> Result<Vec<LifeCategory>, FinanceError>;

    /// True when `category_id` belongs to this user.
    async fn exists(&self, user_id: Uuid, category_id: Uuid) -> Result<bool, FinanceError>;
}

/// Persistence port for `finance_shortcut_events`.
#[async_trait]
pub trait ShortcutEventRepository: Send + Sync {
    /// Inserts the event once; returns false when this event id was already
    /// recorded for the user.
    async fn record_if_new(
        &self,
        user_id: Uuid,
        record: &ShortcutEventRecord,
    ) -> Result<bool, FinanceError>;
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
