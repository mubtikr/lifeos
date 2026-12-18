//! Capture pipeline, ledger, recurring, summary and metadata use cases
//! (TASK-203A + TASK-502 Phase 5 finance backlog).

use std::collections::{BTreeMap, HashMap, VecDeque};
use std::sync::{Arc, Mutex};
use std::time::{Duration as StdDuration, Instant};

use chrono::{DateTime, Datelike, Duration, Months, NaiveDate, Timelike, Utc};
use lifeos_domain::finance::impulse::is_impulse;
use lifeos_domain::finance::intent::IntentBucket;
use lifeos_domain::finance::ledger::Direction;
use lifeos_domain::finance::money::{Currency, Money};
use lifeos_domain::finance::parser::{is_subscription_merchant, parse_sms, Institution};
use lifeos_domain::finance::quick_add::{parse_quick_add, QuickAddError, WalletHint};
use lifeos_domain::finance::recurring::{self, Cadence};
use lifeos_domain::finance::text::normalize_for_search;
use lifeos_domain::finance::transfer_pair::{try_pair, TransferLeg, PAIR_WINDOW_MINUTES};
use rust_decimal::Decimal;
use uuid::Uuid;

use crate::laya::{LayaClassifier, LayaRoute, LayaSchema};

use super::error::FinanceError;
use super::ports::{
    Account, AccountDeleteOutcome, AccountRepository, AccountUpdate, Budget, BudgetRepository,
    CategoryRepository, FinanceEvent, FinanceEventPublisher, LedgerAggregates, LifeCategory,
    NewAccount, NewRecurringSchedule, NewTransaction, NewTransfer, ReconcileOutcome, RecordOutcome,
    RecurringPayOutcome, RecurringPayment, RecurringSchedule, RecurringScheduleRepository,
    ShortcutEventRecord, ShortcutEventRepository, Transaction, TransactionQuery,
    TransactionRepository, TransactionUpdate, TriageStatus,
};
use super::shortcuts::{find_template, ShortcutTemplate, SHORTCUT_TEMPLATES};
use super::summary::{BucketTotal, CurrencyBalance, FinanceSummary, MonthSummary, RunwaySummary};

/// Whitelisted account types (T-P5-01).
pub const ACCOUNT_TYPES: [&str; 6] = [
    "cash",
    "bank",
    "credit_card",
    "wallet",
    "investment",
    "business",
];

/// The five net-spend buckets shown in summaries/budgets.
pub const SPENDING_BUCKETS: [IntentBucket; 5] = [
    IntentBucket::EssentialNeed,
    IntentBucket::BusinessInvestment,
    IntentBucket::SelfGrowth,
    IntentBucket::CharityFamily,
    IntentBucket::LifestyleWant,
];

const LIQUID_ACCOUNT_TYPES: [&str; 3] = ["cash", "bank", "wallet"];
const MAX_NOTE_CHARS: usize = 500;
const MAX_NAME_CHARS: usize = 80;
const MAX_TEXT_FIELD_CHARS: usize = 200;
const MAX_BULK_TRIAGE_ITEMS: usize = 50;
const MAX_SHORTCUT_EVENTS: usize = 100;
const MAX_DRY_RUN_SMS_CHARS: usize = 4000;
const MAX_DRY_RUN_QUICK_ADD_CHARS: usize = 1000;
const DRY_RUN_LIMIT: usize = 120;
const DRY_RUN_WINDOW_SECS: u64 = 60;

/// The input form of one capture.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum CaptureInput {
    /// Raw Egyptian bank / InstaPay / Vodafone Cash SMS.
    Sms(String),
    /// Natural-language quick-add, e.g. `50 taxi cash`.
    QuickAdd {
        /// Verbatim quick-add sentence.
        text: String,
        /// Optional direction override (defaults to debit).
        direction: Option<Direction>,
    },
    /// Structured event from a native Shortcut.
    Structured(StructuredCapture),
}

/// Structured capture payload (Apple Pay / Shortcuts).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct StructuredCapture {
    /// Ledger direction.
    pub direction: Direction,
    /// Exact amount.
    pub amount: Decimal,
    /// Denomination.
    pub currency: Currency,
    /// Merchant display name.
    pub merchant: Option<String>,
    /// Counterparty handle/phone.
    pub counterparty: Option<String>,
    /// Intent bucket chosen by the caller.
    pub intent_bucket: Option<IntentBucket>,
    /// Optional primary life category.
    pub primary_category_id: Option<Uuid>,
    /// Optional free-form note.
    pub note: Option<String>,
    /// Optional occurrence timestamp.
    pub occurred_at: Option<DateTime<Utc>>,
}

/// One capture request.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CaptureCommand {
    /// Input form.
    pub input: CaptureInput,
    /// Explicit account override.
    pub account_id: Option<Uuid>,
    /// Explicit EGP-per-unit rate for cross-currency capture.
    pub fx_rate: Option<Decimal>,
}

/// Result of a capture.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum CaptureOutcome {
    /// A new transaction was recorded.
    Created(Transaction),
    /// The idempotency key had already been used; balance untouched.
    Replayed(Transaction),
}

impl CaptureOutcome {
    /// The stored transaction (new or replayed).
    #[must_use]
    pub fn transaction(&self) -> &Transaction {
        match self {
            Self::Created(transaction) | Self::Replayed(transaction) => transaction,
        }
    }

    /// True when this request was an idempotent replay.
    #[must_use]
    pub const fn replayed(&self) -> bool {
        matches!(self, Self::Replayed(_))
    }
}

/// Manual structured transaction create body (T-P5-03).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CreateTransactionCommand {
    /// Target account.
    pub account_id: Uuid,
    /// `debit` or `credit`.
    pub direction: Direction,
    /// Exact positive amount.
    pub amount: Decimal,
    /// Denomination.
    pub currency: Currency,
    /// Merchant display name.
    pub merchant: Option<String>,
    /// Counterparty handle.
    pub counterparty: Option<String>,
    /// Intent bucket.
    pub intent_bucket: Option<IntentBucket>,
    /// Primary life category.
    pub primary_category_id: Option<Uuid>,
    /// Free-form note (max 500 chars).
    pub note: Option<String>,
    /// Optional occurrence timestamp (defaults to now).
    pub occurred_at: Option<DateTime<Utc>>,
    /// Explicit EGP-per-unit rate for cross-currency capture.
    pub fx_rate: Option<Decimal>,
}

/// Paired transfer create body (T-P5-03).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TransferCommand {
    /// Source account.
    pub from_account_id: Uuid,
    /// Destination account.
    pub to_account_id: Uuid,
    /// Exact positive amount.
    pub amount: Decimal,
    /// Denomination (must match both accounts).
    pub currency: Currency,
    /// Optional note.
    pub note: Option<String>,
    /// Optional occurrence timestamp.
    pub occurred_at: Option<DateTime<Utc>>,
}

/// PATCH body for a recurring schedule (T-P5-05).
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct RecurringPatch {
    /// New title.
    pub title: Option<String>,
    /// New amount.
    pub amount: Option<Decimal>,
    /// New denomination.
    pub currency: Option<Currency>,
    /// New cadence.
    pub cadence: Option<Cadence>,
    /// New anchor date.
    pub anchor_date: Option<NaiveDate>,
    /// Explicit next due date.
    pub next_due_date: Option<NaiveDate>,
    /// New account link.
    pub account_id: Option<Uuid>,
    /// New alert lead hours.
    pub alert_lead_hours: Option<i16>,
    /// New active flag.
    pub active: Option<bool>,
}

/// Body for `POST /api/v1/finance/recurring/{id}/pay`.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct RecurringPayCommand {
    /// Optional account override.
    pub account_id: Option<Uuid>,
    /// Optional amount override.
    pub amount: Option<Decimal>,
    /// Optional occurrence timestamp.
    pub occurred_at: Option<DateTime<Utc>>,
    /// Optional note.
    pub note: Option<String>,
}

/// One item of the bulk triage confirmation request.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TriageConfirmItem {
    /// Target transaction.
    pub transaction_id: Uuid,
    /// Confirmed intent bucket.
    pub intent_bucket: IntentBucket,
    /// Optional note update.
    pub note: Option<String>,
    /// Optional primary category.
    pub primary_category_id: Option<Uuid>,
}

/// One failed bulk triage item.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TriageFailure {
    /// Target transaction.
    pub transaction_id: Uuid,
    /// Stable failure code.
    pub code: String,
}

/// Result of a bulk triage confirmation.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TriageBulkOutcome {
    /// Successfully confirmed transactions.
    pub confirmed: Vec<Transaction>,
    /// Per-item failures (tenancy-safe codes).
    pub failed: Vec<TriageFailure>,
}

/// Account guess preview for `POST /api/v1/finance/capture/dry-run`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DryRunPreview {
    /// Parsed direction.
    pub direction: Direction,
    /// Parsed exact amount.
    pub amount: Decimal,
    /// Parsed currency.
    pub currency: Currency,
    /// Parsed merchant.
    pub merchant: Option<String>,
    /// Parsed counterparty.
    pub counterparty: Option<String>,
    /// Parsed/classified intent.
    pub intent_bucket: Option<IntentBucket>,
    /// Effective triage status.
    pub triage_status: TriageStatus,
    /// Guessed account id.
    pub account_id: Option<Uuid>,
    /// Guessed account display name.
    pub account_name: Option<String>,
    /// `high`, `medium` or `none`.
    pub account_confidence: String,
    /// Matched institution wire name when known.
    pub institution: Option<String>,
    /// Non-fatal parse diagnostics (empty on success).
    pub parse_errors: Vec<String>,
}

/// One shortcut review event from the client.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ShortcutEventInput {
    /// Event id (primary idempotency key).
    pub id: Option<String>,
    /// Alternate event id.
    pub client_event_id: Option<String>,
    /// Event type (`review_action`).
    pub event_type: String,
    /// Action (`confirm` or `edit`).
    pub action: String,
    /// Target transaction id.
    pub transaction_id: Uuid,
    /// RFC 3339 event timestamp.
    pub occurred_at_iso: String,
}

/// Result of applying shortcut review events.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ShortcutEventsOutcome {
    /// Events applied to a transaction.
    pub applied: usize,
    /// Duplicate, unknown or invalid events.
    pub skipped: usize,
}

/// One entry of the 72-hour pre-charge alert window.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RecurringAlert {
    /// The schedule entering its window.
    pub schedule: RecurringSchedule,
    /// When the alert window opened.
    pub alert_opens_at: DateTime<Utc>,
    /// Whole hours until the charge (negative when overdue).
    pub hours_until_due: i64,
}

/// Finance use-case service shared by every HTTP handler.
pub struct FinanceService {
    accounts: Arc<dyn AccountRepository>,
    transactions: Arc<dyn TransactionRepository>,
    recurring: Arc<dyn RecurringScheduleRepository>,
    budgets: Arc<dyn BudgetRepository>,
    categories: Arc<dyn CategoryRepository>,
    shortcut_events: Arc<dyn ShortcutEventRepository>,
    events: Arc<dyn FinanceEventPublisher>,
    laya: Option<Arc<dyn LayaClassifier>>,
    dry_run_hits: Mutex<HashMap<Uuid, VecDeque<Instant>>>,
}

impl FinanceService {
    /// Builds the service from its ports.
    #[must_use]
    pub fn new(
        accounts: Arc<dyn AccountRepository>,
        transactions: Arc<dyn TransactionRepository>,
        recurring: Arc<dyn RecurringScheduleRepository>,
        budgets: Arc<dyn BudgetRepository>,
        categories: Arc<dyn CategoryRepository>,
        shortcut_events: Arc<dyn ShortcutEventRepository>,
        events: Arc<dyn FinanceEventPublisher>,
    ) -> Self {
        Self {
            accounts,
            transactions,
            recurring,
            budgets,
            categories,
            shortcut_events,
            events,
            laya: None,
            dry_run_hits: Mutex::new(HashMap::new()),
        }
    }

    /// Attaches the Laya multilingual fallback classifier (Doc 04 §2.1-3).
    #[must_use]
    pub fn with_laya(mut self, laya: Arc<dyn LayaClassifier>) -> Self {
        self.laya = Some(laya);
        self
    }

    /// Creates one multi-currency account.
    pub async fn create_account(
        &self,
        user_id: Uuid,
        new: &NewAccount,
    ) -> Result<Account, FinanceError> {
        let name = validate_name(&new.name, "account name", MAX_NAME_CHARS)?;
        let account_type = new.account_type.trim().to_ascii_lowercase();
        validate_account_type(&account_type)?;
        validate_non_negative_amount(new.opening_balance, "opening balance")?;
        let cleaned = NewAccount {
            name,
            account_type,
            currency: new.currency,
            opening_balance: new.opening_balance,
        };
        self.accounts.create(user_id, &cleaned).await
    }

    /// Lists this user's accounts.
    pub async fn list_accounts(&self, user_id: Uuid) -> Result<Vec<Account>, FinanceError> {
        self.accounts.list(user_id).await
    }

    /// PATCH an account (T-P5-01).
    pub async fn update_account(
        &self,
        user_id: Uuid,
        account_id: Uuid,
        update: &AccountUpdate,
    ) -> Result<Account, FinanceError> {
        let mut normalized = update.clone();
        if let Some(name) = update.name.as_deref() {
            normalized.name = Some(validate_name(name, "account name", MAX_NAME_CHARS)?);
        }
        if let Some(kind) = update.account_type.as_deref() {
            let lower = kind.trim().to_ascii_lowercase();
            validate_account_type(&lower)?;
            normalized.account_type = Some(lower);
        }
        self.accounts
            .update(user_id, account_id, &normalized)
            .await?
            .ok_or(FinanceError::NotFound("account"))
    }

    /// DELETE an account; refuses with `account_has_transactions` when linked.
    pub async fn delete_account(
        &self,
        user_id: Uuid,
        account_id: Uuid,
    ) -> Result<(), FinanceError> {
        match self.accounts.delete_if_empty(user_id, account_id).await? {
            AccountDeleteOutcome::Deleted => Ok(()),
            AccountDeleteOutcome::NotFound => Err(FinanceError::NotFound("account")),
            AccountDeleteOutcome::HasTransactions => Err(FinanceError::account_has_transactions()),
        }
    }

    /// Reconciles an account to an auditable actual balance (T-P5-01).
    pub async fn reconcile_account(
        &self,
        user_id: Uuid,
        account_id: Uuid,
        actual_balance: Decimal,
        note: Option<String>,
        idempotency_key: &str,
        now: DateTime<Utc>,
    ) -> Result<ReconcileOutcome, FinanceError> {
        let key = idempotency_key.trim();
        if key.is_empty() {
            return Err(FinanceError::Validation(
                "Idempotency-Key is required".to_owned(),
            ));
        }
        validate_non_negative_amount(actual_balance, "actual_balance")?;
        let note = validate_note(note)?;
        self.transactions
            .reconcile(user_id, account_id, actual_balance, note, key, now)
            .await
    }

    /// Lists this user's transactions, newest first (bounded).
    pub async fn list_transactions(
        &self,
        user_id: Uuid,
        limit: i64,
    ) -> Result<Vec<Transaction>, FinanceError> {
        self.transactions.list(user_id, limit.clamp(1, 500)).await
    }

    /// Counts this user's transactions waiting in the 1-tap triage queue.
    pub async fn pending_triage_count(&self, user_id: Uuid) -> Result<u64, FinanceError> {
        self.transactions.count_pending_triage(user_id).await
    }

    /// Searches/filters the ledger with opaque keyset pagination (T-P5-03).
    pub async fn search_transactions(
        &self,
        user_id: Uuid,
        mut query: TransactionQuery,
    ) -> Result<super::ports::TransactionPage, FinanceError> {
        query.limit = query.limit.clamp(1, 200);
        query.q = query.q.and_then(|raw| {
            let trimmed = raw.trim();
            if trimmed.is_empty() {
                None
            } else {
                Some(normalize_for_search(trimmed))
            }
        });
        if let (Some(from), Some(to)) = (query.from, query.to) {
            if from > to {
                return Err(FinanceError::Validation(
                    "from must not be after to".to_owned(),
                ));
            }
        }
        self.transactions.search(user_id, &query).await
    }

    /// Creates one manual structured transaction (T-P5-03).
    pub async fn create_transaction(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
        command: &CreateTransactionCommand,
        now: DateTime<Utc>,
    ) -> Result<RecordOutcome, FinanceError> {
        let key = idempotency_key.trim();
        if key.is_empty() {
            return Err(FinanceError::Validation(
                "Idempotency-Key is required".to_owned(),
            ));
        }
        if let Some(existing) = self
            .transactions
            .find_by_idempotency_key(user_id, key)
            .await?
        {
            return Ok(RecordOutcome {
                transaction: existing,
                created: false,
            });
        }
        validate_positive_amount(command.amount, "amount")?;
        let account = self
            .accounts
            .find(user_id, command.account_id)
            .await?
            .ok_or(FinanceError::NotFound("account"))?;
        let occurred_at = validate_occurred_at(command.occurred_at, now)?;
        let note = validate_note(command.note.clone())?;
        if let Some(category_id) = command.primary_category_id {
            if !self.categories.exists(user_id, category_id).await? {
                return Err(FinanceError::NotFound("category"));
            }
        }
        let (egp_equivalent, balance_amount) =
            capture_amounts(command.amount, command.currency, &account, command.fx_rate)?;
        let impulse_flag = is_impulse(command.intent_bucket, command.direction, occurred_at);
        let new = NewTransaction {
            account_id: account.id,
            direction: command.direction,
            amount: command.amount,
            currency: command.currency,
            balance_amount,
            egp_equivalent,
            intent_bucket: command.intent_bucket,
            merchant: command.merchant.clone(),
            counterparty: command.counterparty.clone(),
            primary_category_id: command.primary_category_id,
            note,
            raw_source: None,
            source: "manual".to_owned(),
            triage_status: TriageStatus::Confirmed,
            impulse_flag,
            idempotency_key: key.to_owned(),
        };
        let outcome = self.transactions.record(user_id, &new, occurred_at).await?;
        if outcome.created {
            self.events
                .publish(
                    user_id,
                    FinanceEvent::TransactionCaptured {
                        transaction_id: outcome.transaction.id,
                        direction: outcome.transaction.direction,
                        amount: outcome.transaction.amount,
                        currency: outcome.transaction.currency,
                        intent_bucket: outcome.transaction.intent_bucket,
                    },
                )
                .await;
        }
        Ok(outcome)
    }

    /// PATCH one transaction (T-P5-03).
    pub async fn update_transaction(
        &self,
        user_id: Uuid,
        transaction_id: Uuid,
        patch: &TransactionUpdate,
        now: DateTime<Utc>,
    ) -> Result<Transaction, FinanceError> {
        let existing = self
            .transactions
            .find(user_id, transaction_id)
            .await?
            .ok_or(FinanceError::NotFound("transaction"))?;
        let mut patch = patch.clone();
        if let Some(raw) = patch.note.take() {
            patch.note = Some(match raw {
                Some(text) => validate_optional_text(&text, "note", MAX_NOTE_CHARS)?,
                None => None,
            });
        }
        if let Some(raw) = patch.merchant.take() {
            patch.merchant = Some(match raw {
                Some(text) => validate_optional_text(&text, "merchant", MAX_TEXT_FIELD_CHARS)?,
                None => None,
            });
        }
        if let Some(raw) = patch.counterparty.take() {
            patch.counterparty = Some(match raw {
                Some(text) => validate_optional_text(&text, "counterparty", MAX_TEXT_FIELD_CHARS)?,
                None => None,
            });
        }
        if let Some(Some(category_id)) = patch.primary_category_id {
            if !self.categories.exists(user_id, category_id).await? {
                return Err(FinanceError::NotFound("category"));
            }
        }
        if let Some(bucket) = patch.intent_bucket {
            if existing.transfer_pair_id.is_some() && bucket != Some(IntentBucket::InternalTransfer)
            {
                return Err(FinanceError::transfer_leg_immutable());
            }
        }
        let supplied_bucket_or_category = matches!(patch.intent_bucket, Some(Some(_)))
            || matches!(patch.primary_category_id, Some(Some(_)));
        if patch.triage_status.is_none() && supplied_bucket_or_category {
            patch.triage_status = Some(TriageStatus::Confirmed);
        }
        if let Some(bucket) = patch.intent_bucket {
            patch.impulse_flag = Some(is_impulse(bucket, existing.direction, existing.created_at));
        }
        self.transactions
            .update(user_id, transaction_id, &patch, now)
            .await?
            .ok_or(FinanceError::NotFound("transaction"))
    }

    /// Deletes one transaction (and optionally its paired leg).
    pub async fn delete_transaction(
        &self,
        user_id: Uuid,
        transaction_id: Uuid,
        delete_pair: bool,
    ) -> Result<(), FinanceError> {
        match self
            .transactions
            .delete(user_id, transaction_id, delete_pair)
            .await?
        {
            super::ports::DeleteTransactionOutcome::Deleted => Ok(()),
            super::ports::DeleteTransactionOutcome::NotFound => {
                Err(FinanceError::NotFound("transaction"))
            }
        }
    }

    /// Bulk triage confirmation (T-P5-03) — idempotent per item with partial
    /// failures reported by stable code.
    pub async fn confirm_triage_bulk(
        &self,
        user_id: Uuid,
        items: Vec<TriageConfirmItem>,
        now: DateTime<Utc>,
    ) -> Result<TriageBulkOutcome, FinanceError> {
        if items.len() > MAX_BULK_TRIAGE_ITEMS {
            return Err(FinanceError::Validation(
                "at most 50 triage items per request".to_owned(),
            ));
        }
        let mut confirmed = Vec::with_capacity(items.len());
        let mut failed = Vec::new();
        for item in items {
            let patch = TransactionUpdate {
                intent_bucket: Some(Some(item.intent_bucket)),
                primary_category_id: item.primary_category_id.map(Some),
                note: item.note.map(Some),
                triage_status: Some(TriageStatus::Confirmed),
                ..TransactionUpdate::default()
            };
            match self
                .update_transaction(user_id, item.transaction_id, &patch, now)
                .await
            {
                Ok(transaction) => confirmed.push(transaction),
                Err(error) => failed.push(TriageFailure {
                    transaction_id: item.transaction_id,
                    code: error.code().to_owned(),
                }),
            }
        }
        Ok(TriageBulkOutcome { confirmed, failed })
    }

    /// Creates an atomic paired internal transfer (T-P5-03).
    pub async fn create_transfer(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
        command: &TransferCommand,
        now: DateTime<Utc>,
    ) -> Result<super::ports::TransferOutcome, FinanceError> {
        let key = idempotency_key.trim();
        if key.is_empty() {
            return Err(FinanceError::Validation(
                "Idempotency-Key is required".to_owned(),
            ));
        }
        validate_positive_amount(command.amount, "amount")?;
        if command.from_account_id == command.to_account_id {
            return Err(FinanceError::Validation(
                "from_account_id and to_account_id must differ".to_owned(),
            ));
        }
        let note = validate_note(command.note.clone())?;
        let occurred_at = validate_occurred_at(command.occurred_at, now)?;
        let from = self
            .accounts
            .find(user_id, command.from_account_id)
            .await?
            .ok_or(FinanceError::NotFound("account"))?;
        let to = self
            .accounts
            .find(user_id, command.to_account_id)
            .await?
            .ok_or(FinanceError::NotFound("account"))?;
        if from.currency != command.currency {
            return Err(FinanceError::CurrencyMismatch {
                amount: command.currency,
                account: from.currency,
            });
        }
        if to.currency != command.currency {
            return Err(FinanceError::CurrencyMismatch {
                amount: command.currency,
                account: to.currency,
            });
        }
        let new = NewTransfer {
            from_account_id: from.id,
            to_account_id: to.id,
            amount: command.amount,
            currency: command.currency,
            note,
            merchant_out: Some(to.name.clone()),
            merchant_in: Some(from.name.clone()),
            idempotency_key: key.to_owned(),
        };
        let outcome = self
            .transactions
            .create_transfer(user_id, &new, occurred_at)
            .await?;
        if outcome.created {
            for leg in [&outcome.out, &outcome.r#in] {
                self.events
                    .publish(
                        user_id,
                        FinanceEvent::TransactionCaptured {
                            transaction_id: leg.id,
                            direction: leg.direction,
                            amount: leg.amount,
                            currency: leg.currency,
                            intent_bucket: leg.intent_bucket,
                        },
                    )
                    .await;
            }
        }
        Ok(outcome)
    }

    /// Captures one transaction from SMS, quick-add or structured input.
    pub async fn capture(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
        command: CaptureCommand,
        now: DateTime<Utc>,
    ) -> Result<CaptureOutcome, FinanceError> {
        let idempotency_key = idempotency_key.trim();
        if idempotency_key.is_empty() {
            return Err(FinanceError::Validation(
                "Idempotency-Key is required".to_owned(),
            ));
        }
        if let Some(existing) = self
            .transactions
            .find_by_idempotency_key(user_id, idempotency_key)
            .await?
        {
            return Ok(CaptureOutcome::Replayed(existing));
        }

        let draft = self.build_draft(user_id, &command.input, now).await?;
        let account = self
            .resolve_account(
                user_id,
                command.account_id.or(draft.account_hint),
                draft.institution,
                draft.wallet_hint,
            )
            .await?;
        let occurred_at = validate_occurred_at(draft.occurred_at, now)?;
        let (egp_equivalent, balance_amount) =
            capture_amounts(draft.amount, draft.currency, &account, command.fx_rate)?;
        let impulse_flag = is_impulse(draft.intent, draft.direction, occurred_at);
        let triage_status = if impulse_flag && draft.triage == TriageStatus::Auto {
            TriageStatus::PendingReview
        } else {
            draft.triage
        };
        let new = NewTransaction {
            account_id: account.id,
            direction: draft.direction,
            amount: draft.amount,
            currency: draft.currency,
            balance_amount,
            egp_equivalent,
            intent_bucket: draft.intent,
            merchant: draft.merchant.clone(),
            counterparty: draft.counterparty.clone(),
            primary_category_id: draft.primary_category_id,
            note: draft.note.clone(),
            raw_source: draft.raw_source.clone(),
            source: "capture".to_owned(),
            triage_status,
            impulse_flag,
            idempotency_key: idempotency_key.to_owned(),
        };
        let outcome = self.transactions.record(user_id, &new, occurred_at).await?;
        if !outcome.created {
            return Ok(CaptureOutcome::Replayed(outcome.transaction));
        }

        let transaction = self
            .pair_if_possible(user_id, outcome.transaction, &account, &draft, occurred_at)
            .await?;
        self.emit_events(user_id, &transaction, occurred_at).await;
        Ok(CaptureOutcome::Created(transaction))
    }

    /// `POST /api/v1/finance/capture/dry-run`: parsed preview, zero writes.
    pub async fn dry_run_capture(
        &self,
        user_id: Uuid,
        command: CaptureCommand,
        now: DateTime<Utc>,
    ) -> Result<DryRunPreview, FinanceError> {
        match &command.input {
            CaptureInput::Sms(raw) => {
                let trimmed = raw.trim();
                if trimmed.is_empty() {
                    return Err(FinanceError::Validation(
                        "raw_text must not be empty".to_owned(),
                    ));
                }
                if trimmed.chars().count() > MAX_DRY_RUN_SMS_CHARS {
                    return Err(FinanceError::Validation(
                        "raw_text exceeds 4000 characters".to_owned(),
                    ));
                }
            }
            CaptureInput::QuickAdd { text, .. } => {
                let trimmed = text.trim();
                if trimmed.is_empty() {
                    return Err(FinanceError::Validation(
                        "text must not be empty".to_owned(),
                    ));
                }
                if trimmed.chars().count() > MAX_DRY_RUN_QUICK_ADD_CHARS {
                    return Err(FinanceError::Validation(
                        "text exceeds 1000 characters".to_owned(),
                    ));
                }
            }
            CaptureInput::Structured(_) => {}
        }
        self.check_dry_run_rate(user_id)?;
        let draft = self.build_draft(user_id, &command.input, now).await?;
        let occurred_at = validate_occurred_at(draft.occurred_at, now)?;
        let impulse_flag = is_impulse(draft.intent, draft.direction, occurred_at);
        let triage_status = if impulse_flag && draft.triage == TriageStatus::Auto {
            TriageStatus::PendingReview
        } else {
            draft.triage
        };
        let (account_id, account_name, account_confidence) =
            if let Some(account_id) = command.account_id {
                let account = self
                    .accounts
                    .find(user_id, account_id)
                    .await?
                    .ok_or(FinanceError::NotFound("account"))?;
                (Some(account.id), Some(account.name), "high")
            } else {
                let accounts = self.accounts.list(user_id).await?;
                if accounts.is_empty() {
                    (None, None, "none")
                } else {
                    let (picked, confidence) =
                        pick_account(&accounts, draft.institution, draft.wallet_hint);
                    match picked {
                        Some(account) => (Some(account.id), Some(account.name), confidence),
                        None => (None, None, "none"),
                    }
                }
            };
        let institution = if draft.institution == Institution::Unknown {
            None
        } else {
            Some(draft.institution.as_str().to_owned())
        };
        Ok(DryRunPreview {
            direction: draft.direction,
            amount: draft.amount,
            currency: draft.currency,
            merchant: draft.merchant,
            counterparty: draft.counterparty,
            intent_bucket: draft.intent,
            triage_status,
            account_id,
            account_name,
            account_confidence: account_confidence.to_owned(),
            institution,
            parse_errors: Vec::new(),
        })
    }

    fn check_dry_run_rate(&self, user_id: Uuid) -> Result<(), FinanceError> {
        let now = Instant::now();
        let mut hits = self
            .dry_run_hits
            .lock()
            .map_err(|_| FinanceError::store("dry-run limiter mutex poisoned"))?;
        let entry = hits.entry(user_id).or_default();
        while entry.front().is_some_and(|first| {
            now.duration_since(*first) >= StdDuration::from_secs(DRY_RUN_WINDOW_SECS)
        }) {
            entry.pop_front();
        }
        if entry.len() >= DRY_RUN_LIMIT {
            return Err(FinanceError::RateLimited);
        }
        entry.push_back(now);
        Ok(())
    }

    async fn pair_if_possible(
        &self,
        user_id: Uuid,
        mut transaction: Transaction,
        account: &Account,
        draft: &CaptureDraft,
        occurred_at: DateTime<Utc>,
    ) -> Result<Transaction, FinanceError> {
        let Some(candidate) = self
            .transactions
            .find_transfer_candidate(
                user_id,
                account.id,
                draft.direction.opposite(),
                draft.amount,
                occurred_at - Duration::minutes(PAIR_WINDOW_MINUTES),
            )
            .await?
        else {
            return Ok(transaction);
        };
        let candidate_leg = TransferLeg {
            transaction_id: candidate.id.to_string(),
            account_id: candidate.account_id.to_string(),
            direction: candidate.direction,
            amount: candidate.amount,
            currency: candidate.currency,
            occurred_at: candidate.created_at,
            is_wallet: candidate.account_type.eq_ignore_ascii_case("wallet"),
            is_instapay: is_instapay_transaction(&candidate),
        };
        let incoming_leg = TransferLeg {
            transaction_id: transaction.id.to_string(),
            account_id: transaction.account_id.to_string(),
            direction: transaction.direction,
            amount: transaction.amount,
            currency: transaction.currency,
            occurred_at: transaction.created_at,
            is_wallet: account.account_type.eq_ignore_ascii_case("wallet"),
            is_instapay: draft.is_instapay,
        };
        if try_pair(&candidate_leg, &incoming_leg).is_some() {
            self.transactions
                .link_pair(user_id, candidate.id, transaction.id)
                .await?;
            transaction.intent_bucket = Some(IntentBucket::InternalTransfer);
            transaction.transfer_pair_id = Some(candidate.id);
        }
        Ok(transaction)
    }

    async fn emit_events(
        &self,
        user_id: Uuid,
        transaction: &Transaction,
        occurred_at: DateTime<Utc>,
    ) {
        self.events
            .publish(
                user_id,
                FinanceEvent::TransactionCaptured {
                    transaction_id: transaction.id,
                    direction: transaction.direction,
                    amount: transaction.amount,
                    currency: transaction.currency,
                    intent_bucket: transaction.intent_bucket,
                },
            )
            .await;
        let Some(merchant) = transaction.merchant.clone() else {
            return;
        };
        let repeated = self
            .transactions
            .count_similar(
                user_id,
                &merchant,
                transaction.amount,
                transaction.currency,
                occurred_at - Duration::days(31),
                transaction.id,
            )
            .await
            .unwrap_or(0);
        if is_subscription_merchant(&merchant) || repeated > 0 {
            self.events
                .publish(
                    user_id,
                    FinanceEvent::SubscriptionDetected {
                        merchant,
                        amount: transaction.amount,
                        currency: transaction.currency,
                    },
                )
                .await;
        }
    }

    /// Creates one recurring income/bill schedule with its 72h alert lead.
    pub async fn create_recurring(
        &self,
        user_id: Uuid,
        new: &NewRecurringSchedule,
        now: DateTime<Utc>,
    ) -> Result<RecurringSchedule, FinanceError> {
        let title = new.title.trim();
        if title.is_empty() {
            return Err(FinanceError::Validation("title is required".to_owned()));
        }
        if !matches!(new.direction.as_str(), "income" | "bill") {
            return Err(FinanceError::Validation(
                "direction must be income or bill".to_owned(),
            ));
        }
        validate_positive_amount(new.amount, "amount")?;
        if new.alert_lead_hours <= 0 {
            return Err(FinanceError::Validation(
                "alert_lead_hours must be positive".to_owned(),
            ));
        }
        if let Some(account_id) = new.account_id {
            // Tenancy: a schedule may only reference this user's account.
            self.accounts
                .find(user_id, account_id)
                .await?
                .ok_or(FinanceError::NotFound("account"))?;
        }
        let mut new = new.clone();
        new.title = title.to_owned();
        new.next_due_date = resolve_next_due(new.anchor_date, new.cadence, now.date_naive());
        self.recurring.create(user_id, &new).await
    }

    /// Lists recurring schedules, optionally filtered by `active`.
    pub async fn list_recurring(
        &self,
        user_id: Uuid,
        active: Option<bool>,
    ) -> Result<Vec<RecurringSchedule>, FinanceError> {
        let schedules = self.recurring.list(user_id).await?;
        Ok(schedules
            .into_iter()
            .filter(|schedule| active.is_none_or(|wanted| schedule.active == wanted))
            .collect())
    }

    /// PATCH one recurring schedule (T-P5-05).
    pub async fn update_recurring(
        &self,
        user_id: Uuid,
        schedule_id: Uuid,
        patch: &RecurringPatch,
        now: DateTime<Utc>,
    ) -> Result<RecurringSchedule, FinanceError> {
        let existing = self
            .recurring
            .find(user_id, schedule_id)
            .await?
            .ok_or(FinanceError::NotFound("recurring_schedule"))?;
        let mut updated = existing.clone();
        if let Some(title) = patch.title.as_deref() {
            let trimmed = title.trim();
            if trimmed.is_empty() {
                return Err(FinanceError::Validation("title is required".to_owned()));
            }
            updated.title = trimmed.to_owned();
        }
        if let Some(amount) = patch.amount {
            validate_positive_amount(amount, "amount")?;
            updated.amount = amount;
        }
        if let Some(currency) = patch.currency {
            updated.currency = currency;
        }
        let cadence_changed = patch
            .cadence
            .is_some_and(|cadence| cadence != existing.cadence);
        if let Some(cadence) = patch.cadence {
            updated.cadence = cadence;
        }
        let anchor_changed = patch
            .anchor_date
            .is_some_and(|anchor| anchor != existing.anchor_date);
        if let Some(anchor) = patch.anchor_date {
            updated.anchor_date = anchor;
        }
        if let Some(next_due_date) = patch.next_due_date {
            updated.next_due_date = next_due_date;
        } else if cadence_changed || anchor_changed {
            updated.next_due_date =
                resolve_next_due(updated.anchor_date, updated.cadence, now.date_naive());
        }
        if let Some(account_id) = patch.account_id {
            self.accounts
                .find(user_id, account_id)
                .await?
                .ok_or(FinanceError::NotFound("account"))?;
            updated.account_id = Some(account_id);
        }
        if let Some(alert_lead_hours) = patch.alert_lead_hours {
            if alert_lead_hours <= 0 {
                return Err(FinanceError::Validation(
                    "alert_lead_hours must be positive".to_owned(),
                ));
            }
            updated.alert_lead_hours = alert_lead_hours;
        }
        if let Some(active) = patch.active {
            updated.active = active;
        }
        self.recurring
            .update(user_id, &updated)
            .await?
            .ok_or(FinanceError::NotFound("recurring_schedule"))
    }

    /// DELETE one recurring schedule.
    pub async fn delete_recurring(
        &self,
        user_id: Uuid,
        schedule_id: Uuid,
    ) -> Result<(), FinanceError> {
        if self.recurring.delete(user_id, schedule_id).await? {
            Ok(())
        } else {
            Err(FinanceError::NotFound("recurring_schedule"))
        }
    }

    /// Pays one recurring occurrence atomically and advances the schedule.
    pub async fn pay_recurring(
        &self,
        user_id: Uuid,
        schedule_id: Uuid,
        idempotency_key: &str,
        command: &RecurringPayCommand,
        now: DateTime<Utc>,
    ) -> Result<RecurringPayOutcome, FinanceError> {
        let key = idempotency_key.trim();
        if key.is_empty() {
            return Err(FinanceError::Validation(
                "Idempotency-Key is required".to_owned(),
            ));
        }
        let schedule = self
            .recurring
            .find(user_id, schedule_id)
            .await?
            .ok_or(FinanceError::NotFound("recurring_schedule"))?;
        let amount = command.amount.unwrap_or(schedule.amount);
        validate_positive_amount(amount, "amount")?;
        let note = validate_note(command.note.clone())?;
        let occurred_at = validate_occurred_at(command.occurred_at, now)?;
        let account_id = match command.account_id.or(schedule.account_id) {
            Some(account_id) => account_id,
            None => {
                self.resolve_account(user_id, None, Institution::Unknown, WalletHint::Default)
                    .await?
                    .id
            }
        };
        let account = self
            .accounts
            .find(user_id, account_id)
            .await?
            .ok_or(FinanceError::NotFound("account"))?;
        if account.currency != schedule.currency {
            return Err(FinanceError::CurrencyMismatch {
                amount: schedule.currency,
                account: account.currency,
            });
        }
        let direction = if schedule.direction == "income" {
            Direction::Credit
        } else {
            Direction::Debit
        };
        let next_due_date = recurring::advance_due(schedule.next_due_date, schedule.cadence);
        let payment = RecurringPayment {
            account_id: account.id,
            amount,
            currency: schedule.currency,
            direction,
            note,
            next_due_date,
            idempotency_key: key.to_owned(),
        };
        let outcome = self
            .recurring
            .pay(user_id, schedule_id, &payment, occurred_at)
            .await?;
        if !outcome.replayed {
            self.events
                .publish(
                    user_id,
                    FinanceEvent::TransactionCaptured {
                        transaction_id: outcome.transaction.id,
                        direction: outcome.transaction.direction,
                        amount: outcome.transaction.amount,
                        currency: outcome.transaction.currency,
                        intent_bucket: outcome.transaction.intent_bucket,
                    },
                )
                .await;
        }
        Ok(outcome)
    }

    /// Schedules whose 72h pre-charge window contains `now`.
    pub async fn recurring_alerts(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<Vec<RecurringAlert>, FinanceError> {
        let schedules = self.recurring.list(user_id).await?;
        let mut alerts = Vec::new();
        for schedule in schedules {
            if !schedule.active {
                continue;
            }
            if !recurring::is_alert_due(schedule.next_due_date, schedule.alert_lead_hours, now) {
                continue;
            }
            let Some(opens) =
                recurring::alert_opens_at(schedule.next_due_date, schedule.alert_lead_hours)
            else {
                continue;
            };
            alerts.push(RecurringAlert {
                hours_until_due: recurring::hours_until_due(schedule.next_due_date, now),
                alert_opens_at: opens,
                schedule,
            });
        }
        Ok(alerts)
    }

    /// Exact-decimal summary for one currency/reference month (T-P5-05).
    #[allow(clippy::too_many_lines)] // single linear summary: window → balances → aggregates → buckets → runway
    pub async fn summary(
        &self,
        user_id: Uuid,
        currency: Currency,
        month: Option<NaiveDate>,
        runway_months: u32,
    ) -> Result<FinanceSummary, FinanceError> {
        if runway_months == 0 || runway_months > 24 {
            return Err(FinanceError::Validation(
                "runway_months must be between 1 and 24".to_owned(),
            ));
        }
        let today = Utc::now().date_naive();
        let default_month =
            NaiveDate::from_ymd_opt(today.year(), today.month(), 1).unwrap_or(today);
        let month_start_date = month
            .map(|date| {
                NaiveDate::from_ymd_opt(date.year(), date.month(), 1)
                    .ok_or_else(|| FinanceError::Validation("invalid month".to_owned()))
            })
            .transpose()?
            .unwrap_or(default_month);
        let month_start = month_start_date
            .and_hms_opt(0, 0, 0)
            .map(|naive| naive.and_utc())
            .ok_or_else(|| FinanceError::Validation("invalid month start".to_owned()))?;
        let next_month_date = month_start_date
            .checked_add_months(Months::new(1))
            .ok_or_else(|| FinanceError::Validation("invalid month end".to_owned()))?;
        let month_end = next_month_date
            .and_hms_opt(0, 0, 0)
            .map(|naive| naive.and_utc())
            .ok_or_else(|| FinanceError::Validation("invalid month end".to_owned()))?;
        let window_start_date = month_start_date
            .checked_sub_months(Months::new(runway_months - 1))
            .ok_or_else(|| FinanceError::Validation("invalid runway window".to_owned()))?;
        let window_start = window_start_date
            .and_hms_opt(0, 0, 0)
            .map(|naive| naive.and_utc())
            .ok_or_else(|| FinanceError::Validation("invalid runway window".to_owned()))?;

        let accounts = self.accounts.list(user_id).await?;
        let mut balances: BTreeMap<String, Decimal> = BTreeMap::new();
        let mut liquid_reserves = Decimal::ZERO;
        for account in &accounts {
            let entry = balances
                .entry(account.currency.as_char3().to_owned())
                .or_insert(Decimal::ZERO);
            *entry += account.balance;
            if account.currency == currency
                && LIQUID_ACCOUNT_TYPES
                    .iter()
                    .any(|kind| account.account_type.eq_ignore_ascii_case(kind))
            {
                liquid_reserves += account.balance;
            }
        }
        let balances_by_currency: Vec<CurrencyBalance> = balances
            .into_iter()
            .filter_map(|(code, balance)| {
                Currency::parse_char3(&code)
                    .ok()
                    .map(|parsed| CurrencyBalance {
                        currency: parsed,
                        balance,
                    })
            })
            .collect();
        let total_balance = balances_by_currency
            .iter()
            .find(|entry| entry.currency == currency)
            .map_or(Decimal::ZERO, |entry| entry.balance);

        let aggregates: LedgerAggregates = self
            .transactions
            .summary_aggregates(user_id, currency, month_start, month_end, window_start)
            .await?;
        let mut bucket_map: HashMap<IntentBucket, Decimal> =
            aggregates.bucket_totals.into_iter().collect();
        let raw_totals: Vec<(IntentBucket, Decimal)> = SPENDING_BUCKETS
            .iter()
            .map(|bucket| (*bucket, bucket_map.remove(bucket).unwrap_or(Decimal::ZERO)))
            .collect();
        let grand_total: Decimal = raw_totals
            .iter()
            .map(|(_, total)| {
                if *total > Decimal::ZERO {
                    *total
                } else {
                    Decimal::ZERO
                }
            })
            .sum();
        let bucket_totals: Vec<BucketTotal> = raw_totals
            .into_iter()
            .map(|(bucket, total)| {
                let share_bps = if grand_total > Decimal::ZERO && total > Decimal::ZERO {
                    ((total * Decimal::from(10_000_i64)) / grand_total)
                        .round()
                        .to_string()
                        .parse::<i64>()
                        .ok()
                        .unwrap_or(0)
                } else {
                    0
                };
                BucketTotal {
                    bucket,
                    total,
                    share_bps,
                }
            })
            .collect();

        let monthly_overhead = if aggregates.window_expense > Decimal::ZERO {
            (aggregates.window_expense / Decimal::from(i64::from(runway_months))).round_dp(4)
        } else {
            Decimal::ZERO
        };
        let has_overhead = monthly_overhead > Decimal::ZERO;
        let months_tenths = if has_overhead && liquid_reserves > Decimal::ZERO {
            ((liquid_reserves * Decimal::from(10_i64)) / monthly_overhead)
                .round()
                .to_string()
                .parse::<i64>()
                .ok()
                .unwrap_or(0)
        } else {
            0
        };
        let last_day = month_end
            .date_naive()
            .pred_opt()
            .unwrap_or(month_start_date);
        let bills_due_count = self.recurring.count_due(user_id, last_day).await?;

        Ok(FinanceSummary {
            currency,
            total_balance,
            balances_by_currency,
            month: MonthSummary {
                income: aggregates.month_income,
                expense: aggregates.month_expense,
                net: aggregates.month_income - aggregates.month_expense,
            },
            bucket_totals,
            runway: RunwaySummary {
                months_tenths,
                liquid_reserves,
                monthly_overhead,
                window_months: runway_months,
                has_overhead,
            },
            pending_triage_count: aggregates.pending_triage_count,
            bills_due_count,
        })
    }

    /// Lists this user's budgets.
    pub async fn list_budgets(&self, user_id: Uuid) -> Result<Vec<Budget>, FinanceError> {
        self.budgets.list(user_id).await
    }

    /// Upserts one bucket budget.
    pub async fn put_budget(
        &self,
        user_id: Uuid,
        intent_bucket: IntentBucket,
        monthly_limit: Decimal,
        currency: Currency,
    ) -> Result<Budget, FinanceError> {
        if !intent_bucket.is_net_spend() {
            return Err(FinanceError::Validation(
                "budgets require a spending intent bucket".to_owned(),
            ));
        }
        validate_positive_amount(monthly_limit, "monthly_limit")?;
        self.budgets
            .upsert(user_id, intent_bucket, monthly_limit, currency)
            .await
    }

    /// Lists this user's life categories.
    pub async fn list_categories(&self, user_id: Uuid) -> Result<Vec<LifeCategory>, FinanceError> {
        self.categories.list(user_id).await
    }

    /// Allowlisted shortcut templates (parity with the client JSON files).
    #[must_use]
    pub fn shortcut_templates(&self) -> &'static [ShortcutTemplate] {
        SHORTCUT_TEMPLATES
    }

    /// Returns one allowlisted shortcut template.
    #[must_use]
    pub fn shortcut_template(&self, template_type: &str) -> Option<&'static ShortcutTemplate> {
        find_template(template_type)
    }

    /// Applies client review events idempotently per event id.
    pub async fn apply_shortcut_events(
        &self,
        user_id: Uuid,
        events: Vec<ShortcutEventInput>,
        now: DateTime<Utc>,
    ) -> Result<ShortcutEventsOutcome, FinanceError> {
        if events.len() > MAX_SHORTCUT_EVENTS {
            return Err(FinanceError::Validation(
                "at most 100 shortcut events per request".to_owned(),
            ));
        }
        let mut applied = 0_usize;
        let mut skipped = 0_usize;
        for event in events {
            let event_id = event
                .id
                .as_deref()
                .or(event.client_event_id.as_deref())
                .map(str::trim)
                .filter(|value| !value.is_empty())
                .map_or_else(
                    || {
                        format!(
                            "auto:{}:{}:{}:{}",
                            event.event_type,
                            event.action,
                            event.transaction_id,
                            event.occurred_at_iso
                        )
                    },
                    str::to_owned,
                );
            let occurred_ok = DateTime::parse_from_rfc3339(event.occurred_at_iso.trim()).is_ok();
            if event_id.chars().count() > MAX_TEXT_FIELD_CHARS || !occurred_ok {
                skipped += 1;
                continue;
            }
            let record = ShortcutEventRecord {
                event_id,
                event_type: event.event_type.clone(),
                action: event.action.clone(),
                transaction_id: event.transaction_id,
            };
            if !self.shortcut_events.record_if_new(user_id, &record).await? {
                skipped += 1;
                continue;
            }
            if self.apply_review_action(user_id, &event, now).await? {
                applied += 1;
            } else {
                skipped += 1;
            }
        }
        Ok(ShortcutEventsOutcome { applied, skipped })
    }

    async fn apply_review_action(
        &self,
        user_id: Uuid,
        event: &ShortcutEventInput,
        now: DateTime<Utc>,
    ) -> Result<bool, FinanceError> {
        if event.event_type != "review_action" {
            return Ok(false);
        }
        let Some(transaction) = self
            .transactions
            .find(user_id, event.transaction_id)
            .await?
        else {
            return Ok(false);
        };
        let status = match event.action.as_str() {
            "confirm" => {
                if transaction.intent_bucket.is_none() {
                    return Ok(false);
                }
                TriageStatus::Confirmed
            }
            "edit" => TriageStatus::PendingReview,
            _ => return Ok(false),
        };
        let patch = TransactionUpdate {
            triage_status: Some(status),
            ..TransactionUpdate::default()
        };
        Ok(self
            .transactions
            .update(user_id, event.transaction_id, &patch, now)
            .await?
            .is_some())
    }

    #[allow(clippy::too_many_lines)] // one per-source draft builder: SMS / quick-add / structured
    async fn build_draft(
        &self,
        user_id: Uuid,
        input: &CaptureInput,
        now: DateTime<Utc>,
    ) -> Result<CaptureDraft, FinanceError> {
        match input {
            CaptureInput::Sms(raw) => {
                let parsed = parse_sms(raw)
                    .map_err(|error| FinanceError::UnparseableSms(error.to_string()))?;
                let mut intent = parsed
                    .merchant
                    .as_deref()
                    .and_then(lifeos_domain::finance::parser::intent_hint);
                let mut triage = if intent.is_some() && !parsed.is_instapay_transfer {
                    TriageStatus::Auto
                } else {
                    TriageStatus::PendingReview
                };
                if intent.is_none() {
                    if let Some((bucket, route)) = self
                        .laya_bucket(raw, parsed.merchant.as_deref(), parsed.amount, now)
                        .await
                    {
                        intent = Some(bucket);
                        if route == LayaRoute::Auto {
                            triage = TriageStatus::Auto;
                        }
                    }
                }
                Ok(CaptureDraft {
                    direction: parsed.direction,
                    amount: parsed.amount,
                    currency: parsed.currency,
                    merchant: parsed.merchant,
                    counterparty: parsed.counterparty,
                    intent,
                    triage,
                    raw_source: Some(raw.clone()),
                    institution: parsed.institution,
                    wallet_hint: WalletHint::Default,
                    account_hint: None,
                    is_instapay: parsed.is_instapay_transfer,
                    note: None,
                    primary_category_id: None,
                    occurred_at: None,
                })
            }
            CaptureInput::QuickAdd { text, direction } => {
                let parsed =
                    parse_quick_add(text, Currency::default_egp()).map_err(
                        |error| match error {
                            QuickAddError::ZeroAmount => FinanceError::Validation(
                                "amount must be greater than zero".to_owned(),
                            ),
                            other => FinanceError::UnparseableSms(other.to_string()),
                        },
                    )?;
                let triage = if parsed.intent_hint.is_some() {
                    TriageStatus::Auto
                } else {
                    TriageStatus::PendingReview
                };
                Ok(CaptureDraft {
                    direction: direction.unwrap_or(Direction::Debit),
                    amount: parsed.amount,
                    currency: parsed.currency,
                    merchant: Some(parsed.merchant),
                    counterparty: None,
                    intent: parsed.intent_hint,
                    triage,
                    raw_source: Some(text.clone()),
                    institution: Institution::Unknown,
                    wallet_hint: parsed.wallet,
                    account_hint: None,
                    is_instapay: false,
                    note: None,
                    primary_category_id: None,
                    occurred_at: None,
                })
            }
            CaptureInput::Structured(structured) => {
                validate_positive_amount(structured.amount, "amount")?;
                let note = validate_note(structured.note.clone())?;
                let occurred_at = match structured.occurred_at {
                    Some(value) => Some(validate_occurred_at(Some(value), now)?),
                    None => None,
                };
                if let Some(category_id) = structured.primary_category_id {
                    if !self.categories.exists(user_id, category_id).await? {
                        return Err(FinanceError::NotFound("category"));
                    }
                }
                Ok(CaptureDraft {
                    direction: structured.direction,
                    amount: structured.amount,
                    currency: structured.currency,
                    merchant: structured.merchant.clone(),
                    counterparty: structured.counterparty.clone(),
                    intent: structured.intent_bucket,
                    triage: TriageStatus::Confirmed,
                    raw_source: None,
                    institution: Institution::Unknown,
                    wallet_hint: WalletHint::Default,
                    account_hint: None,
                    is_instapay: false,
                    note,
                    primary_category_id: structured.primary_category_id,
                    occurred_at,
                })
            }
        }
    }

    /// Local Laya System 1 fallback only: it runs on the self-hosted box, never
    /// on a cloud System 2 endpoint, so the raw SMS never leaves the deployment
    /// (Doc 04 §1, Doc 06 Gate 5).
    async fn laya_bucket(
        &self,
        raw: &str,
        merchant: Option<&str>,
        amount: Decimal,
        now: DateTime<Utc>,
    ) -> Option<(IntentBucket, LayaRoute)> {
        let laya = self.laya.as_ref()?;
        let state = serde_json::json!({
            "raw_sms_or_wallet_event": raw,
            "merchant": merchant,
            "amount_egp": amount.to_string(),
            "hour_of_day": now.hour(),
            "energy_readiness": 50,
            "daily_drift_minutes": 0,
            "active_season": serde_json::Value::Null,
        });
        let decision = laya
            .classify(LayaSchema::FinanceTriage, &state)
            .await
            .ok()?;
        let bucket = decision
            .choice
            .get("bucket")
            .and_then(|value| IntentBucket::parse(value))?;
        Some((bucket, decision.route))
    }

    async fn resolve_account(
        &self,
        user_id: Uuid,
        explicit: Option<Uuid>,
        institution: Institution,
        wallet_hint: WalletHint,
    ) -> Result<Account, FinanceError> {
        if let Some(account_id) = explicit {
            return self
                .accounts
                .find(user_id, account_id)
                .await?
                .ok_or(FinanceError::NotFound("account"));
        }
        let accounts = self.accounts.list(user_id).await?;
        if accounts.is_empty() {
            return Err(FinanceError::AccountUnresolved(
                "no accounts exist for this user".to_owned(),
            ));
        }
        let (picked, _) = pick_account(&accounts, institution, wallet_hint);
        picked.ok_or_else(|| {
            FinanceError::AccountUnresolved("no EGP account to default to".to_owned())
        })
    }
}

/// Picks the best account guess and its confidence (`high`/`medium`/`none`).
fn pick_account(
    accounts: &[Account],
    institution: Institution,
    wallet_hint: WalletHint,
) -> (Option<Account>, &'static str) {
    let by_type = |wanted: &[&str]| {
        accounts
            .iter()
            .find(|account| {
                wanted
                    .iter()
                    .any(|kind| account.account_type.eq_ignore_ascii_case(kind))
            })
            .cloned()
    };
    let hinted = match wallet_hint {
        WalletHint::Cash => by_type(&["cash"]),
        WalletHint::Card => by_type(&["credit_card", "card"]),
        WalletHint::Bank => by_type(&["bank"]),
        WalletHint::Default => None,
    };
    if let Some(account) = hinted {
        return (Some(account), "high");
    }
    let by_institution = match institution {
        Institution::VodafoneCash => accounts
            .iter()
            .find(|account| {
                account.account_type.eq_ignore_ascii_case("wallet")
                    || account.name.to_lowercase().contains("vodafone")
            })
            .cloned()
            .or_else(|| by_type(&["wallet"])),
        Institution::Instapay => by_type(&["bank"]).or_else(|| by_type(&["wallet"])),
        Institution::BanqueMisr | Institution::Cib | Institution::Nbe | Institution::Qnb => {
            accounts
                .iter()
                .find(|account| account_matches_institution(account, institution))
                .cloned()
                .or_else(|| by_type(&["bank"]))
        }
        Institution::Unknown => None,
    };
    if let Some(account) = by_institution {
        return (Some(account), "high");
    }
    if let Some(account) = accounts
        .iter()
        .find(|account| account.currency == Currency::Egp)
        .cloned()
    {
        return (Some(account), "medium");
    }
    (None, "none")
}

fn validate_account_type(account_type: &str) -> Result<(), FinanceError> {
    if ACCOUNT_TYPES.contains(&account_type) {
        Ok(())
    } else {
        Err(FinanceError::Validation(
            "account_type must be cash, bank, credit_card, wallet, investment or business"
                .to_owned(),
        ))
    }
}

fn validate_name(raw: &str, field: &str, max_chars: usize) -> Result<String, FinanceError> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Err(FinanceError::Validation(format!("{field} is required")));
    }
    if trimmed.chars().count() > max_chars {
        return Err(FinanceError::Validation(format!(
            "{field} must be at most {max_chars} characters"
        )));
    }
    Ok(trimmed.to_owned())
}

fn validate_note(note: Option<String>) -> Result<Option<String>, FinanceError> {
    match note {
        Some(raw) => validate_optional_text(&raw, "note", MAX_NOTE_CHARS),
        None => Ok(None),
    }
}

fn validate_optional_text(
    raw: &str,
    field: &str,
    max_chars: usize,
) -> Result<Option<String>, FinanceError> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Ok(None);
    }
    if trimmed.chars().count() > max_chars {
        return Err(FinanceError::Validation(format!(
            "{field} must be at most {max_chars} characters"
        )));
    }
    Ok(Some(trimmed.to_owned()))
}

fn validate_scale(amount: Decimal, field: &str) -> Result<(), FinanceError> {
    if amount.scale() > 4 {
        return Err(FinanceError::Validation(format!(
            "{field} supports at most 4 decimal places"
        )));
    }
    Ok(())
}

fn validate_positive_amount(amount: Decimal, field: &str) -> Result<(), FinanceError> {
    validate_scale(amount, field)?;
    if amount <= Decimal::ZERO {
        return Err(FinanceError::Validation(format!(
            "{field} must be greater than zero"
        )));
    }
    Ok(())
}

fn validate_non_negative_amount(amount: Decimal, field: &str) -> Result<(), FinanceError> {
    validate_scale(amount, field)?;
    if amount < Decimal::ZERO {
        return Err(FinanceError::Validation(format!(
            "{field} must be non-negative"
        )));
    }
    Ok(())
}

fn validate_occurred_at(
    occurred_at: Option<DateTime<Utc>>,
    now: DateTime<Utc>,
) -> Result<DateTime<Utc>, FinanceError> {
    let Some(when) = occurred_at else {
        return Ok(now);
    };
    if when > now + Duration::hours(24) {
        return Err(FinanceError::Validation(
            "occurred_at cannot be more than 24 hours in the future".to_owned(),
        ));
    }
    if when.timestamp() < 946_684_800 {
        return Err(FinanceError::Validation(
            "occurred_at is too far in the past".to_owned(),
        ));
    }
    Ok(when)
}

/// True when a stored row came through InstaPay (audit source or handle).
fn is_instapay_transaction(transaction: &Transaction) -> bool {
    let raw = transaction
        .raw_source
        .as_deref()
        .unwrap_or_default()
        .to_lowercase();
    raw.contains("instapay")
        || raw.contains("انستاباي")
        || raw.contains("إنستاباي")
        || transaction
            .counterparty
            .as_deref()
            .is_some_and(|handle| handle.to_lowercase().contains("@instapay"))
}

/// Exact EGP equivalent (explicit rate only) and the exact balance delta in
/// the account currency (Doc 03 §4.3, D6).
fn capture_amounts(
    amount: Decimal,
    currency: Currency,
    account: &Account,
    fx_rate: Option<Decimal>,
) -> Result<(Option<Decimal>, Decimal), FinanceError> {
    let money = Money::new(amount, currency);
    let egp_equivalent = match (fx_rate, currency) {
        (Some(rate), currency) if currency != Currency::Egp => Some(
            money
                .to_egp(rate)
                .map_err(|error| FinanceError::Validation(format!("invalid fx_rate: {error}")))?
                .amount,
        ),
        _ => None,
    };
    if currency == account.currency {
        return Ok((egp_equivalent, amount));
    }
    if account.currency == Currency::Egp {
        return egp_equivalent.map(|amount| (egp_equivalent, amount)).ok_or(
            FinanceError::CurrencyMismatch {
                amount: currency,
                account: account.currency,
            },
        );
    }
    Err(FinanceError::CurrencyMismatch {
        amount: currency,
        account: account.currency,
    })
}

fn account_matches_institution(account: &Account, institution: Institution) -> bool {
    let name = account.name.to_lowercase();
    match institution {
        Institution::BanqueMisr => name.contains("banque misr") || name.contains("misr"),
        Institution::Cib => name.contains("cib"),
        Institution::Nbe => {
            name.contains("nbe") || name.contains("national") || name.contains("ahli")
        }
        Institution::Qnb => name.contains("qnb"),
        Institution::Instapay | Institution::VodafoneCash | Institution::Unknown => false,
    }
}

fn resolve_next_due(anchor: NaiveDate, cadence: Cadence, today: NaiveDate) -> NaiveDate {
    recurring::next_due(anchor, cadence, today)
        .or_else(|| (anchor >= today).then_some(anchor))
        .unwrap_or(today)
}

#[derive(Clone)]
struct CaptureDraft {
    direction: Direction,
    amount: Decimal,
    currency: Currency,
    merchant: Option<String>,
    counterparty: Option<String>,
    intent: Option<IntentBucket>,
    triage: TriageStatus,
    raw_source: Option<String>,
    institution: Institution,
    wallet_hint: WalletHint,
    account_hint: Option<Uuid>,
    is_instapay: bool,
    note: Option<String>,
    primary_category_id: Option<Uuid>,
    occurred_at: Option<DateTime<Utc>>,
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::collections::{HashMap, HashSet};
    use std::str::FromStr;
    use std::sync::Mutex;

    use async_trait::async_trait;
    use chrono::TimeZone;
    use lifeos_domain::finance::recurring::Cadence;

    use super::*;
    use crate::finance::ports::{DeleteTransactionOutcome, RecordOutcome, TransactionPage};
    use crate::laya::{LayaDecision, LayaError};

    #[derive(Default)]
    struct Fake {
        accounts: Mutex<Vec<Account>>,
        account_owners: Mutex<HashMap<Uuid, Uuid>>,
        transactions: Mutex<Vec<Transaction>>,
        tx_owners: Mutex<HashMap<Uuid, Uuid>>,
        keys: Mutex<HashMap<(Uuid, String), Uuid>>,
        events: Mutex<Vec<FinanceEvent>>,
        schedules: Mutex<Vec<RecurringSchedule>>,
        schedule_owners: Mutex<HashMap<Uuid, Uuid>>,
        budgets: Mutex<Vec<Budget>>,
        budget_owners: Mutex<HashMap<Uuid, Uuid>>,
        categories: Mutex<Vec<LifeCategory>>,
        category_owners: Mutex<HashMap<Uuid, Uuid>>,
        shortcut_events: Mutex<HashSet<(Uuid, String)>>,
    }

    impl Fake {
        fn seed_account(&self, name: &str, kind: &str, currency: Currency) -> Uuid {
            self.seed_account_for(user(), name, kind, currency)
        }

        fn seed_account_for(
            &self,
            owner: Uuid,
            name: &str,
            kind: &str,
            currency: Currency,
        ) -> Uuid {
            let account = Account {
                id: Uuid::new_v4(),
                name: name.to_owned(),
                account_type: kind.to_owned(),
                currency,
                balance: Decimal::ZERO,
                created_at: now(),
            };
            self.account_owners
                .lock()
                .unwrap()
                .insert(account.id, owner);
            self.accounts.lock().unwrap().push(account.clone());
            account.id
        }

        fn seed_category(&self, owner: Uuid, name: &str) -> Uuid {
            let category = LifeCategory {
                id: Uuid::new_v4(),
                pillar_id: Uuid::new_v4(),
                parent_category_id: None,
                name: name.to_owned(),
                slug: name.to_lowercase(),
                icon_key: None,
                color_override_hex: None,
                is_pinned_hub: false,
            };
            self.category_owners
                .lock()
                .unwrap()
                .insert(category.id, owner);
            self.categories.lock().unwrap().push(category.clone());
            category.id
        }

        fn balance(&self, id: Uuid) -> Decimal {
            self.accounts
                .lock()
                .unwrap()
                .iter()
                .find(|account| account.id == id)
                .map(|account| account.balance)
                .unwrap_or_default()
        }

        fn set_balance(&self, id: Uuid, balance: Decimal) {
            if let Some(account) = self
                .accounts
                .lock()
                .unwrap()
                .iter_mut()
                .find(|account| account.id == id)
            {
                account.balance = balance;
            }
        }

        fn events(&self) -> Vec<FinanceEvent> {
            self.events.lock().unwrap().clone()
        }

        fn transactions(&self) -> Vec<Transaction> {
            self.transactions.lock().unwrap().clone()
        }

        fn transactions_for(&self, owner: Uuid) -> Vec<Transaction> {
            let owners = self.tx_owners.lock().unwrap().clone();
            self.transactions
                .lock()
                .unwrap()
                .iter()
                .filter(|tx| owners.get(&tx.id) == Some(&owner))
                .cloned()
                .collect()
        }

        fn account_snapshot(&self, id: Uuid) -> Option<Account> {
            self.accounts
                .lock()
                .unwrap()
                .iter()
                .find(|account| account.id == id)
                .cloned()
        }

        fn record_tx(
            &self,
            owner: Uuid,
            new: &NewTransaction,
            occurred_at: DateTime<Utc>,
        ) -> Transaction {
            let account = self.account_snapshot(new.account_id).unwrap_or(Account {
                id: new.account_id,
                name: "Account".to_owned(),
                account_type: "bank".to_owned(),
                currency: new.currency,
                balance: Decimal::ZERO,
                created_at: occurred_at,
            });
            let transaction = Transaction {
                id: Uuid::new_v4(),
                account_id: new.account_id,
                account_name: account.name.clone(),
                account_type: account.account_type.clone(),
                direction: new.direction,
                amount: new.amount,
                currency: new.currency,
                balance_amount: new.balance_amount,
                egp_equivalent: new.egp_equivalent,
                intent_bucket: new.intent_bucket,
                merchant: new.merchant.clone(),
                counterparty: new.counterparty.clone(),
                primary_category_id: new.primary_category_id,
                note: new.note.clone(),
                raw_source: new.raw_source.clone(),
                source: new.source.clone(),
                triage_status: new.triage_status,
                impulse_flag: new.impulse_flag,
                transfer_pair_id: None,
                created_at: occurred_at,
                updated_at: occurred_at,
            };
            self.tx_owners.lock().unwrap().insert(transaction.id, owner);
            self.transactions.lock().unwrap().push(transaction.clone());
            if let Some(account) = self
                .accounts
                .lock()
                .unwrap()
                .iter_mut()
                .find(|account| account.id == new.account_id)
            {
                account.balance += new.direction.signed_delta(new.balance_amount);
            }
            transaction
        }

        fn push_adjustment(
            &self,
            owner: Uuid,
            account: &Account,
            direction: Direction,
            amount: Decimal,
            note: Option<String>,
            key: &str,
            now: DateTime<Utc>,
        ) -> Transaction {
            let new = NewTransaction {
                account_id: account.id,
                direction,
                amount,
                currency: account.currency,
                balance_amount: amount,
                egp_equivalent: None,
                intent_bucket: None,
                merchant: Some("Balance adjustment".to_owned()),
                counterparty: None,
                primary_category_id: None,
                note,
                raw_source: None,
                source: "adjustment".to_owned(),
                triage_status: TriageStatus::Confirmed,
                impulse_flag: false,
                idempotency_key: key.to_owned(),
            };
            let tx = self.record_tx(owner, &new, now);
            self.keys
                .lock()
                .unwrap()
                .insert((owner, key.to_owned()), tx.id);
            tx
        }
    }

    fn now() -> DateTime<Utc> {
        Utc.with_ymd_and_hms(2026, 12, 12, 14, 0, 0).unwrap()
    }

    fn decimal(value: &str) -> Decimal {
        Decimal::from_str(value).unwrap()
    }

    #[async_trait]
    impl AccountRepository for Fake {
        async fn create(&self, user_id: Uuid, new: &NewAccount) -> Result<Account, FinanceError> {
            let account = Account {
                id: Uuid::new_v4(),
                name: new.name.clone(),
                account_type: new.account_type.clone(),
                currency: new.currency,
                balance: new.opening_balance,
                created_at: now(),
            };
            self.account_owners
                .lock()
                .unwrap()
                .insert(account.id, user_id);
            self.accounts.lock().unwrap().push(account.clone());
            Ok(account)
        }

        async fn list(&self, user_id: Uuid) -> Result<Vec<Account>, FinanceError> {
            let owners = self.account_owners.lock().unwrap().clone();
            Ok(self
                .accounts
                .lock()
                .unwrap()
                .iter()
                .filter(|account| owners.get(&account.id) == Some(&user_id))
                .cloned()
                .collect())
        }

        async fn find(
            &self,
            user_id: Uuid,
            account_id: Uuid,
        ) -> Result<Option<Account>, FinanceError> {
            if self.account_owners.lock().unwrap().get(&account_id) != Some(&user_id) {
                return Ok(None);
            }
            Ok(self.account_snapshot(account_id))
        }

        async fn update(
            &self,
            user_id: Uuid,
            account_id: Uuid,
            update: &AccountUpdate,
        ) -> Result<Option<Account>, FinanceError> {
            if self.account_owners.lock().unwrap().get(&account_id) != Some(&user_id) {
                return Ok(None);
            }
            let has_transactions =
                {
                    let owners = self.tx_owners.lock().unwrap().clone();
                    self.transactions.lock().unwrap().iter().any(|tx| {
                        tx.account_id == account_id && owners.get(&tx.id) == Some(&user_id)
                    })
                };
            if let Some(currency) = update.currency {
                let current = self.account_snapshot(account_id).unwrap();
                if current.currency != currency && has_transactions {
                    return Err(FinanceError::currency_immutable());
                }
            }
            let mut accounts = self.accounts.lock().unwrap();
            let account = accounts.iter_mut().find(|a| a.id == account_id).unwrap();
            if let Some(name) = &update.name {
                account.name = name.clone();
            }
            if let Some(kind) = &update.account_type {
                account.account_type = kind.clone();
            }
            if let Some(currency) = update.currency {
                account.currency = currency;
            }
            Ok(Some(account.clone()))
        }

        async fn delete_if_empty(
            &self,
            user_id: Uuid,
            account_id: Uuid,
        ) -> Result<AccountDeleteOutcome, FinanceError> {
            if self.account_owners.lock().unwrap().get(&account_id) != Some(&user_id) {
                return Ok(AccountDeleteOutcome::NotFound);
            }
            let has_transactions =
                {
                    let owners = self.tx_owners.lock().unwrap().clone();
                    self.transactions.lock().unwrap().iter().any(|tx| {
                        tx.account_id == account_id && owners.get(&tx.id) == Some(&user_id)
                    })
                };
            if has_transactions {
                return Ok(AccountDeleteOutcome::HasTransactions);
            }
            self.accounts
                .lock()
                .unwrap()
                .retain(|account| account.id != account_id);
            self.account_owners.lock().unwrap().remove(&account_id);
            Ok(AccountDeleteOutcome::Deleted)
        }
    }

    #[async_trait]
    impl TransactionRepository for Fake {
        async fn record(
            &self,
            user_id: Uuid,
            new: &NewTransaction,
            occurred_at: DateTime<Utc>,
        ) -> Result<RecordOutcome, FinanceError> {
            if let Some(existing) = self
                .find_by_idempotency_key(user_id, &new.idempotency_key)
                .await?
            {
                return Ok(RecordOutcome {
                    transaction: existing,
                    created: false,
                });
            }
            if self.account_owners.lock().unwrap().get(&new.account_id) != Some(&user_id) {
                return Err(FinanceError::NotFound("account"));
            }
            let transaction = self.record_tx(user_id, new, occurred_at);
            self.keys
                .lock()
                .unwrap()
                .insert((user_id, new.idempotency_key.clone()), transaction.id);
            Ok(RecordOutcome {
                transaction,
                created: true,
            })
        }

        async fn find_by_idempotency_key(
            &self,
            user_id: Uuid,
            idempotency_key: &str,
        ) -> Result<Option<Transaction>, FinanceError> {
            let ids = self.keys.lock().unwrap().clone();
            let Some(id) = ids.get(&(user_id, idempotency_key.to_owned())) else {
                return Ok(None);
            };
            Ok(self
                .transactions
                .lock()
                .unwrap()
                .iter()
                .find(|transaction| &transaction.id == id)
                .cloned())
        }

        async fn find(
            &self,
            user_id: Uuid,
            transaction_id: Uuid,
        ) -> Result<Option<Transaction>, FinanceError> {
            if self.tx_owners.lock().unwrap().get(&transaction_id) != Some(&user_id) {
                return Ok(None);
            }
            Ok(self
                .transactions
                .lock()
                .unwrap()
                .iter()
                .find(|transaction| transaction.id == transaction_id)
                .cloned())
        }

        async fn list(&self, user_id: Uuid, limit: i64) -> Result<Vec<Transaction>, FinanceError> {
            let mut items = self.transactions_for(user_id);
            items.sort_by(|a, b| {
                b.created_at
                    .cmp(&a.created_at)
                    .then_with(|| b.id.cmp(&a.id))
            });
            items.truncate(usize::try_from(limit.max(0)).unwrap_or(0));
            Ok(items)
        }

        async fn search(
            &self,
            user_id: Uuid,
            query: &TransactionQuery,
        ) -> Result<TransactionPage, FinanceError> {
            let mut items: Vec<Transaction> = self
                .transactions_for(user_id)
                .into_iter()
                .filter(|tx| {
                    let q_ok = query.q.as_ref().is_none_or(|q| {
                        let haystack = normalize_for_search(&format!(
                            "{} {} {} {} {}",
                            tx.merchant.as_deref().unwrap_or_default(),
                            tx.counterparty.as_deref().unwrap_or_default(),
                            tx.note.as_deref().unwrap_or_default(),
                            tx.amount,
                            tx.account_name
                        ));
                        haystack.contains(q.as_str())
                    });
                    q_ok && query.account_id.is_none_or(|id| tx.account_id == id)
                        && query
                            .intent_bucket
                            .is_none_or(|b| tx.intent_bucket == Some(b))
                        && query.triage_status.is_none_or(|s| tx.triage_status == s)
                        && query.direction.is_none_or(|d| tx.direction == d)
                        && query.from.is_none_or(|from| tx.created_at >= from)
                        && query.to.is_none_or(|to| tx.created_at < to)
                        && query
                            .category_id
                            .is_none_or(|id| tx.primary_category_id == Some(id))
                        && query.cursor.is_none_or(|(at, id)| {
                            tx.created_at < at || (tx.created_at == at && tx.id < id)
                        })
                })
                .collect();
            items.sort_by(|a, b| {
                b.created_at
                    .cmp(&a.created_at)
                    .then_with(|| b.id.cmp(&a.id))
            });
            let limit = usize::try_from(query.limit.max(1)).unwrap_or(50);
            let next_cursor = if items.len() > limit {
                items.truncate(limit);
                items.last().map(|tx| (tx.created_at, tx.id))
            } else {
                None
            };
            Ok(TransactionPage { items, next_cursor })
        }

        async fn update(
            &self,
            user_id: Uuid,
            transaction_id: Uuid,
            update: &TransactionUpdate,
            now: DateTime<Utc>,
        ) -> Result<Option<Transaction>, FinanceError> {
            if self.tx_owners.lock().unwrap().get(&transaction_id) != Some(&user_id) {
                return Ok(None);
            }
            let mut transactions = self.transactions.lock().unwrap();
            let Some(tx) = transactions.iter_mut().find(|tx| tx.id == transaction_id) else {
                return Ok(None);
            };
            if let Some(bucket) = update.intent_bucket {
                tx.intent_bucket = bucket;
            }
            if let Some(category) = update.primary_category_id {
                tx.primary_category_id = category;
            }
            if let Some(merchant) = &update.merchant {
                tx.merchant = merchant.clone();
            }
            if let Some(counterparty) = &update.counterparty {
                tx.counterparty = counterparty.clone();
            }
            if let Some(note) = &update.note {
                tx.note = note.clone();
            }
            if let Some(status) = update.triage_status {
                tx.triage_status = status;
            }
            if let Some(flag) = update.impulse_flag {
                tx.impulse_flag = flag;
            }
            tx.updated_at = now;
            Ok(Some(tx.clone()))
        }

        async fn delete(
            &self,
            user_id: Uuid,
            transaction_id: Uuid,
            delete_pair: bool,
        ) -> Result<DeleteTransactionOutcome, FinanceError> {
            let target = match TransactionRepository::find(self, user_id, transaction_id).await? {
                Some(tx) => tx,
                None => return Ok(DeleteTransactionOutcome::NotFound),
            };
            let mut to_delete = vec![target.clone()];
            if let Some(partner_id) = target.transfer_pair_id {
                let partner = TransactionRepository::find(self, user_id, partner_id).await?;
                if let Some(partner) = partner {
                    if delete_pair {
                        to_delete.push(partner);
                    } else if let Some(row) = self
                        .transactions
                        .lock()
                        .unwrap()
                        .iter_mut()
                        .find(|tx| tx.id == partner.id)
                    {
                        row.transfer_pair_id = None;
                        row.intent_bucket = None;
                        row.updated_at = now();
                    }
                }
            }
            for tx in &to_delete {
                if let Some(account) = self
                    .accounts
                    .lock()
                    .unwrap()
                    .iter_mut()
                    .find(|account| account.id == tx.account_id)
                {
                    account.balance -= tx.direction.signed_delta(tx.balance_amount);
                }
            }
            let ids: HashSet<Uuid> = to_delete.iter().map(|tx| tx.id).collect();
            self.transactions
                .lock()
                .unwrap()
                .retain(|tx| !ids.contains(&tx.id));
            for id in ids {
                self.tx_owners.lock().unwrap().remove(&id);
            }
            Ok(DeleteTransactionOutcome::Deleted)
        }

        async fn create_transfer(
            &self,
            user_id: Uuid,
            new: &NewTransfer,
            occurred_at: DateTime<Utc>,
        ) -> Result<super::super::ports::TransferOutcome, FinanceError> {
            if let Some(existing) = self
                .find_by_idempotency_key(user_id, &new.idempotency_key)
                .await?
            {
                let partner = match existing.transfer_pair_id {
                    Some(id) => TransactionRepository::find(self, user_id, id)
                        .await?
                        .unwrap_or_else(|| existing.clone()),
                    None => existing.clone(),
                };
                let (out, r#in) = if existing.direction == Direction::Debit {
                    (existing, partner)
                } else {
                    (partner, existing)
                };
                return Ok(super::super::ports::TransferOutcome {
                    out,
                    r#in,
                    created: false,
                });
            }
            let from = AccountRepository::find(self, user_id, new.from_account_id)
                .await?
                .ok_or(FinanceError::NotFound("account"))?;
            let to = AccountRepository::find(self, user_id, new.to_account_id)
                .await?
                .ok_or(FinanceError::NotFound("account"))?;
            let out_new = NewTransaction {
                account_id: from.id,
                direction: Direction::Debit,
                amount: new.amount,
                currency: new.currency,
                balance_amount: new.amount,
                egp_equivalent: None,
                intent_bucket: Some(IntentBucket::InternalTransfer),
                merchant: new.merchant_out.clone(),
                counterparty: None,
                primary_category_id: None,
                note: new.note.clone(),
                raw_source: None,
                source: "transfer".to_owned(),
                triage_status: TriageStatus::Confirmed,
                impulse_flag: false,
                idempotency_key: new.idempotency_key.clone(),
            };
            let mut out = self.record_tx(user_id, &out_new, occurred_at);
            self.keys
                .lock()
                .unwrap()
                .insert((user_id, new.idempotency_key.clone()), out.id);
            let in_new = NewTransaction {
                account_id: to.id,
                direction: Direction::Credit,
                amount: new.amount,
                currency: new.currency,
                balance_amount: new.amount,
                egp_equivalent: None,
                intent_bucket: Some(IntentBucket::InternalTransfer),
                merchant: new.merchant_in.clone(),
                counterparty: None,
                primary_category_id: None,
                note: new.note.clone(),
                raw_source: None,
                source: "transfer".to_owned(),
                triage_status: TriageStatus::Confirmed,
                impulse_flag: false,
                idempotency_key: format!("{}#in", new.idempotency_key),
            };
            let mut r#in = self.record_tx(user_id, &in_new, occurred_at);
            {
                let mut txs = self.transactions.lock().unwrap();
                for tx in txs.iter_mut() {
                    if tx.id == out.id {
                        tx.transfer_pair_id = Some(r#in.id);
                    }
                    if tx.id == r#in.id {
                        tx.transfer_pair_id = Some(out.id);
                    }
                }
            }
            out.transfer_pair_id = Some(r#in.id);
            r#in.transfer_pair_id = Some(out.id);
            Ok(super::super::ports::TransferOutcome {
                out,
                r#in,
                created: true,
            })
        }

        async fn reconcile(
            &self,
            user_id: Uuid,
            account_id: Uuid,
            actual_balance: Decimal,
            note: Option<String>,
            idempotency_key: &str,
            now: DateTime<Utc>,
        ) -> Result<ReconcileOutcome, FinanceError> {
            let Some(account) = AccountRepository::find(self, user_id, account_id).await? else {
                return Err(FinanceError::NotFound("account"));
            };
            if let Some(existing) = self
                .find_by_idempotency_key(user_id, idempotency_key)
                .await?
            {
                if existing.account_id != account_id {
                    return Err(FinanceError::idempotency_conflict());
                }
                return Ok(ReconcileOutcome {
                    account,
                    adjustment: Some(existing),
                    replayed: true,
                });
            }
            let delta = actual_balance - account.balance;
            if delta.is_zero() {
                return Ok(ReconcileOutcome {
                    account,
                    adjustment: None,
                    replayed: false,
                });
            }
            let direction = if delta > Decimal::ZERO {
                Direction::Credit
            } else {
                Direction::Debit
            };
            let adjustment = self.push_adjustment(
                user_id,
                &account,
                direction,
                delta.abs(),
                note,
                idempotency_key,
                now,
            );
            self.set_balance(account_id, actual_balance);
            Ok(ReconcileOutcome {
                account: self.account_snapshot(account_id).unwrap(),
                adjustment: Some(adjustment),
                replayed: false,
            })
        }

        async fn summary_aggregates(
            &self,
            user_id: Uuid,
            currency: Currency,
            month_start: DateTime<Utc>,
            month_end: DateTime<Utc>,
            window_start: DateTime<Utc>,
        ) -> Result<LedgerAggregates, FinanceError> {
            let mut aggregates = LedgerAggregates::default();
            let mut buckets: HashMap<IntentBucket, Decimal> = HashMap::new();
            for tx in self.transactions_for(user_id) {
                if tx.triage_status == TriageStatus::PendingReview {
                    aggregates.pending_triage_count += 1;
                }
                if tx.currency != currency {
                    continue;
                }
                if tx.source == "adjustment"
                    || tx.source == "transfer"
                    || matches!(
                        tx.intent_bucket,
                        Some(IntentBucket::InternalTransfer | IntentBucket::DebtReimbursable)
                    )
                {
                    continue;
                }
                let in_month = tx.created_at >= month_start && tx.created_at < month_end;
                if in_month {
                    match tx.direction {
                        Direction::Credit => aggregates.month_income += tx.amount,
                        Direction::Debit => aggregates.month_expense += tx.amount,
                    }
                    if let Some(bucket) = tx.intent_bucket {
                        if SPENDING_BUCKETS.contains(&bucket) {
                            let signed = match tx.direction {
                                Direction::Debit => tx.amount,
                                Direction::Credit => -tx.amount,
                            };
                            *buckets.entry(bucket).or_insert(Decimal::ZERO) += signed;
                        }
                    }
                }
                if tx.direction == Direction::Debit
                    && tx.created_at >= window_start
                    && tx.created_at < month_end
                {
                    aggregates.window_expense += tx.amount;
                }
            }
            aggregates.bucket_totals = buckets.into_iter().collect();
            Ok(aggregates)
        }

        async fn find_transfer_candidate(
            &self,
            user_id: Uuid,
            account_id: Uuid,
            direction: Direction,
            amount: Decimal,
            since: DateTime<Utc>,
        ) -> Result<Option<Transaction>, FinanceError> {
            Ok(self
                .transactions_for(user_id)
                .into_iter()
                .filter(|transaction| {
                    transaction.account_id != account_id
                        && transaction.direction == direction
                        && transaction.amount == amount
                        && transaction.created_at >= since
                        && transaction.transfer_pair_id.is_none()
                        && transaction.source != "manual"
                })
                .next_back())
        }

        async fn link_pair(
            &self,
            user_id: Uuid,
            first: Uuid,
            second: Uuid,
        ) -> Result<(), FinanceError> {
            if self.tx_owners.lock().unwrap().get(&first) != Some(&user_id) {
                return Ok(());
            }
            let mut transactions = self.transactions.lock().unwrap();
            for transaction in transactions.iter_mut() {
                if transaction.id == first {
                    transaction.transfer_pair_id = Some(second);
                    transaction.intent_bucket = Some(IntentBucket::InternalTransfer);
                }
                if transaction.id == second {
                    transaction.transfer_pair_id = Some(first);
                    transaction.intent_bucket = Some(IntentBucket::InternalTransfer);
                }
            }
            Ok(())
        }

        async fn count_pending_triage(&self, _user_id: Uuid) -> Result<u64, FinanceError> {
            let count = self
                .transactions
                .lock()
                .unwrap()
                .iter()
                .filter(|transaction| transaction.triage_status == TriageStatus::PendingReview)
                .count();
            Ok(u64::try_from(count).unwrap_or(u64::MAX))
        }

        async fn count_similar(
            &self,
            user_id: Uuid,
            merchant: &str,
            amount: Decimal,
            currency: Currency,
            since: DateTime<Utc>,
            exclude: Uuid,
        ) -> Result<i64, FinanceError> {
            let count = self
                .transactions_for(user_id)
                .iter()
                .filter(|transaction| {
                    transaction.id != exclude
                        && transaction.merchant.as_deref() == Some(merchant)
                        && transaction.amount == amount
                        && transaction.currency == currency
                        && transaction.created_at >= since
                })
                .count();
            Ok(i64::try_from(count).unwrap_or(i64::MAX))
        }
    }

    #[async_trait]
    impl RecurringScheduleRepository for Fake {
        async fn create(
            &self,
            user_id: Uuid,
            new: &NewRecurringSchedule,
        ) -> Result<RecurringSchedule, FinanceError> {
            let schedule = RecurringSchedule {
                id: Uuid::new_v4(),
                direction: new.direction.clone(),
                title: new.title.clone(),
                amount: new.amount,
                currency: new.currency,
                account_id: new.account_id,
                cadence: new.cadence,
                anchor_date: new.anchor_date,
                next_due_date: new.next_due_date,
                alert_lead_hours: new.alert_lead_hours,
                active: true,
            };
            self.schedule_owners
                .lock()
                .unwrap()
                .insert(schedule.id, user_id);
            self.schedules.lock().unwrap().push(schedule.clone());
            Ok(schedule)
        }

        async fn list(&self, user_id: Uuid) -> Result<Vec<RecurringSchedule>, FinanceError> {
            let owners = self.schedule_owners.lock().unwrap().clone();
            Ok(self
                .schedules
                .lock()
                .unwrap()
                .iter()
                .filter(|schedule| owners.get(&schedule.id) == Some(&user_id))
                .cloned()
                .collect())
        }

        async fn find(
            &self,
            user_id: Uuid,
            schedule_id: Uuid,
        ) -> Result<Option<RecurringSchedule>, FinanceError> {
            if self.schedule_owners.lock().unwrap().get(&schedule_id) != Some(&user_id) {
                return Ok(None);
            }
            Ok(self
                .schedules
                .lock()
                .unwrap()
                .iter()
                .find(|schedule| schedule.id == schedule_id)
                .cloned())
        }

        async fn update(
            &self,
            user_id: Uuid,
            schedule: &RecurringSchedule,
        ) -> Result<Option<RecurringSchedule>, FinanceError> {
            if self.schedule_owners.lock().unwrap().get(&schedule.id) != Some(&user_id) {
                return Ok(None);
            }
            let mut schedules = self.schedules.lock().unwrap();
            let Some(row) = schedules.iter_mut().find(|row| row.id == schedule.id) else {
                return Ok(None);
            };
            *row = schedule.clone();
            Ok(Some(row.clone()))
        }

        async fn delete(&self, user_id: Uuid, schedule_id: Uuid) -> Result<bool, FinanceError> {
            if self.schedule_owners.lock().unwrap().get(&schedule_id) != Some(&user_id) {
                return Ok(false);
            }
            let before = self.schedules.lock().unwrap().len();
            self.schedules
                .lock()
                .unwrap()
                .retain(|schedule| schedule.id != schedule_id);
            self.schedule_owners.lock().unwrap().remove(&schedule_id);
            Ok(self.schedules.lock().unwrap().len() < before)
        }

        async fn pay(
            &self,
            user_id: Uuid,
            schedule_id: Uuid,
            payment: &RecurringPayment,
            occurred_at: DateTime<Utc>,
        ) -> Result<RecurringPayOutcome, FinanceError> {
            let schedule = RecurringScheduleRepository::find(self, user_id, schedule_id)
                .await?
                .ok_or(FinanceError::NotFound("recurring_schedule"))?;
            if let Some(existing) = self
                .find_by_idempotency_key(user_id, &payment.idempotency_key)
                .await?
            {
                return Ok(RecurringPayOutcome {
                    schedule,
                    transaction: existing,
                    replayed: true,
                });
            }
            if self.account_owners.lock().unwrap().get(&payment.account_id) != Some(&user_id) {
                return Err(FinanceError::NotFound("account"));
            }
            let new = NewTransaction {
                account_id: payment.account_id,
                direction: payment.direction,
                amount: payment.amount,
                currency: payment.currency,
                balance_amount: payment.amount,
                egp_equivalent: None,
                intent_bucket: None,
                merchant: Some(schedule.title.clone()),
                counterparty: None,
                primary_category_id: None,
                note: payment.note.clone(),
                raw_source: None,
                source: "recurring".to_owned(),
                triage_status: TriageStatus::Confirmed,
                impulse_flag: false,
                idempotency_key: payment.idempotency_key.clone(),
            };
            let transaction = self.record_tx(user_id, &new, occurred_at);
            self.keys
                .lock()
                .unwrap()
                .insert((user_id, payment.idempotency_key.clone()), transaction.id);
            let mut updated = schedule.clone();
            updated.next_due_date = payment.next_due_date;
            {
                let mut schedules = self.schedules.lock().unwrap();
                if let Some(row) = schedules.iter_mut().find(|row| row.id == schedule_id) {
                    *row = updated.clone();
                }
            }
            Ok(RecurringPayOutcome {
                schedule: updated,
                transaction,
                replayed: false,
            })
        }

        async fn count_due(&self, user_id: Uuid, through: NaiveDate) -> Result<i64, FinanceError> {
            let count = RecurringScheduleRepository::list(self, user_id)
                .await?
                .into_iter()
                .filter(|schedule| schedule.active && schedule.next_due_date <= through)
                .count();
            Ok(i64::try_from(count).unwrap_or(i64::MAX))
        }
    }

    #[async_trait]
    impl BudgetRepository for Fake {
        async fn list(&self, user_id: Uuid) -> Result<Vec<Budget>, FinanceError> {
            let owners = self.budget_owners.lock().unwrap().clone();
            Ok(self
                .budgets
                .lock()
                .unwrap()
                .iter()
                .filter(|budget| owners.get(&budget.id) == Some(&user_id))
                .cloned()
                .collect())
        }

        async fn upsert(
            &self,
            user_id: Uuid,
            intent_bucket: IntentBucket,
            monthly_limit: Decimal,
            currency: Currency,
        ) -> Result<Budget, FinanceError> {
            let bucket = intent_bucket.as_str().to_owned();
            let mut budgets = self.budgets.lock().unwrap();
            if let Some(existing) = budgets.iter_mut().find(|budget| {
                budget.intent_bucket.as_deref() == Some(bucket.as_str())
                    && self.budget_owners.lock().unwrap().get(&budget.id) == Some(&user_id)
            }) {
                existing.monthly_limit = monthly_limit;
                existing.currency = currency;
                existing.updated_at = now();
                return Ok(existing.clone());
            }
            let budget = Budget {
                id: Uuid::new_v4(),
                intent_bucket: Some(bucket),
                primary_category_id: None,
                monthly_limit,
                currency,
                created_at: now(),
                updated_at: now(),
            };
            self.budget_owners
                .lock()
                .unwrap()
                .insert(budget.id, user_id);
            budgets.push(budget.clone());
            Ok(budget)
        }
    }

    #[async_trait]
    impl CategoryRepository for Fake {
        async fn list(&self, user_id: Uuid) -> Result<Vec<LifeCategory>, FinanceError> {
            let owners = self.category_owners.lock().unwrap().clone();
            Ok(self
                .categories
                .lock()
                .unwrap()
                .iter()
                .filter(|category| owners.get(&category.id) == Some(&user_id))
                .cloned()
                .collect())
        }

        async fn exists(&self, user_id: Uuid, category_id: Uuid) -> Result<bool, FinanceError> {
            Ok(self.category_owners.lock().unwrap().get(&category_id) == Some(&user_id))
        }
    }

    #[async_trait]
    impl ShortcutEventRepository for Fake {
        async fn record_if_new(
            &self,
            user_id: Uuid,
            record: &ShortcutEventRecord,
        ) -> Result<bool, FinanceError> {
            Ok(self
                .shortcut_events
                .lock()
                .unwrap()
                .insert((user_id, record.event_id.clone())))
        }
    }

    #[async_trait]
    impl FinanceEventPublisher for Fake {
        async fn publish(&self, _user_id: Uuid, event: FinanceEvent) {
            self.events.lock().unwrap().push(event);
        }
    }

    struct FakeLaya;

    #[async_trait]
    impl LayaClassifier for FakeLaya {
        async fn classify(
            &self,
            _schema: LayaSchema,
            _state: &serde_json::Value,
        ) -> Result<LayaDecision, LayaError> {
            let mut choice = std::collections::BTreeMap::new();
            choice.insert("bucket".to_owned(), "charity_family".to_owned());
            Ok(LayaDecision {
                choice,
                route: LayaRoute::Auto,
                ..LayaDecision::default()
            })
        }
    }

    fn service(fake: &Arc<Fake>) -> FinanceService {
        FinanceService::new(
            fake.clone(),
            fake.clone(),
            fake.clone(),
            fake.clone(),
            fake.clone(),
            fake.clone(),
            fake.clone(),
        )
    }

    fn user() -> Uuid {
        Uuid::parse_str("11111111-1111-1111-1111-111111111111").unwrap()
    }

    fn other_user() -> Uuid {
        Uuid::parse_str("22222222-2222-2222-2222-222222222222").unwrap()
    }

    fn capture_sms(text: &str) -> CaptureCommand {
        CaptureCommand {
            input: CaptureInput::Sms(text.to_owned()),
            account_id: None,
            fx_rate: None,
        }
    }

    fn structured_capture(
        direction: Direction,
        amount: &str,
        currency: Currency,
        merchant: Option<&str>,
        intent_bucket: Option<IntentBucket>,
    ) -> StructuredCapture {
        StructuredCapture {
            direction,
            amount: decimal(amount),
            currency,
            merchant: merchant.map(str::to_owned),
            counterparty: None,
            intent_bucket,
            primary_category_id: None,
            note: None,
            occurred_at: None,
        }
    }

    fn manual(
        account_id: Uuid,
        direction: Direction,
        amount: &str,
        intent_bucket: Option<IntentBucket>,
        merchant: Option<&str>,
        occurred_at: DateTime<Utc>,
    ) -> CreateTransactionCommand {
        CreateTransactionCommand {
            account_id,
            direction,
            amount: decimal(amount),
            currency: Currency::Egp,
            merchant: merchant.map(str::to_owned),
            counterparty: None,
            intent_bucket,
            primary_category_id: None,
            note: None,
            occurred_at: Some(occurred_at),
            fx_rate: None,
        }
    }

    #[tokio::test]
    async fn captures_fixture_01_with_exact_decimal_and_auto_triage() {
        let fake = Arc::new(Fake::default());
        let bank = fake.seed_account("Main Bank", "bank", Currency::Egp);
        let outcome = service(&fake)
            .capture(
                user(),
                "key-1",
                capture_sms(
                    "تم خصم مبلغ 450.00 ج.م من بطاقتك المنتهية بـ 4821 لدى ZAYED COFFEE الرصيد المتاح 12,350.50 ج.م",
                ),
                now(),
            )
            .await
            .unwrap();
        let transaction = outcome.transaction();
        assert!(!outcome.replayed());
        assert_eq!(transaction.amount, decimal("450.00"));
        assert_eq!(transaction.currency, Currency::Egp);
        assert_eq!(transaction.direction, Direction::Debit);
        assert_eq!(transaction.merchant.as_deref(), Some("ZAYED COFFEE"));
        assert_eq!(transaction.intent_bucket, Some(IntentBucket::LifestyleWant));
        assert_eq!(transaction.triage_status, TriageStatus::Auto);
        assert!(!transaction.impulse_flag);
        assert_eq!(fake.balance(bank), decimal("-450.00"));
        assert!(matches!(
            fake.events().first(),
            Some(FinanceEvent::TransactionCaptured { .. })
        ));
    }

    #[tokio::test]
    async fn duplicate_idempotency_key_adjusts_balance_exactly_once() {
        let fake = Arc::new(Fake::default());
        let bank = fake.seed_account("Main Bank", "bank", Currency::Egp);
        let svc = service(&fake);
        let first = svc
            .capture(
                user(),
                "same-key",
                capture_sms("تم سحب مبلغ 800 جم من حسابكم"),
                now(),
            )
            .await
            .unwrap();
        assert!(!first.replayed());
        let second = svc
            .capture(
                user(),
                "same-key",
                capture_sms("تم سحب مبلغ 800 جم من حسابكم"),
                now(),
            )
            .await
            .unwrap();
        assert!(second.replayed());
        assert_eq!(first.transaction().id, second.transaction().id);
        assert_eq!(fake.transactions().len(), 1, "one row only");
        assert_eq!(
            fake.balance(bank),
            decimal("-800.00"),
            "balance adjusted once"
        );
    }

    #[tokio::test]
    async fn refuses_unparseable_sms_and_currency_mismatch() {
        let fake = Arc::new(Fake::default());
        let _ = fake.seed_account("Main Bank", "bank", Currency::Egp);
        let svc = service(&fake);
        assert!(matches!(
            svc.capture(user(), "k1", capture_sms("hello there"), now())
                .await,
            Err(FinanceError::UnparseableSms(_))
        ));

        let usd_account = fake.seed_account("USD Wallet", "wallet", Currency::Usd);
        let command = CaptureCommand {
            input: CaptureInput::Structured(structured_capture(
                Direction::Debit,
                "10.00",
                Currency::Usd,
                Some("SHOP"),
                Some(IntentBucket::LifestyleWant),
            )),
            account_id: None,
            fx_rate: None,
        };
        // USD account exists but a USD amount defaults to the EGP bank.
        assert!(matches!(
            svc.capture(user(), "k2", command, now()).await,
            Err(FinanceError::CurrencyMismatch { .. })
        ));

        // Explicit account + explicit rate succeeds and stores the exact EGP leg.
        let command = CaptureCommand {
            input: CaptureInput::Structured(structured_capture(
                Direction::Debit,
                "10.00",
                Currency::Usd,
                Some("OPENCODE.AI"),
                Some(IntentBucket::BusinessInvestment),
            )),
            account_id: Some(usd_account),
            fx_rate: Some(decimal("48.55")),
        };
        let outcome = svc.capture(user(), "k3", command, now()).await.unwrap();
        assert_eq!(
            outcome.transaction().egp_equivalent,
            Some(decimal("485.500"))
        );
    }

    #[tokio::test]
    async fn laya_fallback_classifies_intent_when_regex_abstains() {
        let fake = Arc::new(Fake::default());
        let _ = fake.seed_account("Main Bank", "bank", Currency::Egp);
        let svc = service(&fake).with_laya(Arc::new(FakeLaya));
        let outcome = svc
            .capture(
                user(),
                "laya-1",
                capture_sms("تم خصم مبلغ 100 جنيه لدى SOME SHOP"),
                now(),
            )
            .await
            .unwrap();
        assert_eq!(
            outcome.transaction().intent_bucket,
            Some(IntentBucket::CharityFamily)
        );
        assert_eq!(outcome.transaction().triage_status, TriageStatus::Auto);
    }

    #[tokio::test]
    async fn emits_subscription_detected_for_saas_merchant() {
        let fake = Arc::new(Fake::default());
        let usd = fake.seed_account("USD Card", "credit_card", Currency::Usd);
        let command = CaptureCommand {
            input: CaptureInput::Sms("Card 4821 charged USD 10.00 at OPENCODE.AI".to_owned()),
            account_id: Some(usd),
            fx_rate: None,
        };
        service(&fake)
            .capture(user(), "saas-1", command, now())
            .await
            .unwrap();
        assert!(fake.events().iter().any(|event| matches!(
            event,
            FinanceEvent::SubscriptionDetected { merchant, .. } if merchant == "OPENCODE.AI"
        )));
    }

    #[tokio::test]
    async fn pairs_bank_debit_with_wallet_credit_as_internal_transfer() {
        let fake = Arc::new(Fake::default());
        let bank = fake.seed_account("Main Bank", "bank", Currency::Egp);
        let wallet = fake.seed_account("Vodafone Cash", "wallet", Currency::Egp);
        let svc = service(&fake);
        let structured = |direction: Direction, account: Uuid| CaptureCommand {
            input: CaptureInput::Structured(StructuredCapture {
                direction,
                amount: decimal("2000.00"),
                currency: Currency::Egp,
                merchant: Some("Vodafone Cash".to_owned()),
                counterparty: Some("01012345678".to_owned()),
                intent_bucket: None,
                primary_category_id: None,
                note: None,
                occurred_at: None,
            }),
            account_id: Some(account),
            fx_rate: None,
        };
        svc.capture(
            user(),
            "pair-bank",
            structured(Direction::Debit, bank),
            now(),
        )
        .await
        .unwrap();
        let second = svc
            .capture(
                user(),
                "pair-wallet",
                structured(Direction::Credit, wallet),
                now() + Duration::minutes(4),
            )
            .await
            .unwrap();
        let transaction = second.transaction();
        assert_eq!(
            transaction.intent_bucket,
            Some(IntentBucket::InternalTransfer),
            "wallet credit is paired"
        );
        assert!(transaction.transfer_pair_id.is_some());
        let rows = fake.transactions();
        assert_eq!(rows.len(), 2);
        assert!(rows.iter().all(|row| row.transfer_pair_id.is_some()));
    }

    #[tokio::test]
    async fn instapay_credit_captured_first_still_pairs_a_later_bank_debit() {
        let fake = Arc::new(Fake::default());
        let bank_a = fake.seed_account("Bank A", "bank", Currency::Egp);
        let bank_b = fake.seed_account("Bank B", "bank", Currency::Egp);
        let svc = service(&fake);
        // InstaPay incoming is captured first (fixture 18 wording).
        let credit = svc
            .capture(
                user(),
                "insta-credit",
                capture_sms("انستاباي: تم ايداع مبلغ 3,200.00 جنيه من mohamed@instapay في حسابك"),
                now(),
            )
            .await
            .unwrap();
        assert_eq!(credit.transaction().account_id, bank_a);
        // A later same-amount bank debit must pair by the InstaPay audit source.
        let command = CaptureCommand {
            input: CaptureInput::Structured(StructuredCapture {
                direction: Direction::Debit,
                amount: decimal("3200.00"),
                currency: Currency::Egp,
                merchant: Some("InstaPay transfer".to_owned()),
                counterparty: Some("mohamed@instapay".to_owned()),
                intent_bucket: None,
                primary_category_id: None,
                note: None,
                occurred_at: None,
            }),
            account_id: Some(bank_b),
            fx_rate: None,
        };
        let debit = svc
            .capture(user(), "insta-debit", command, now() + Duration::minutes(3))
            .await
            .unwrap();
        assert_eq!(
            debit.transaction().intent_bucket,
            Some(IntentBucket::InternalTransfer),
            "Bank <-> InstaPay pairs in either capture order"
        );
        assert_eq!(
            debit.transaction().transfer_pair_id,
            Some(credit.transaction().id)
        );
    }

    #[tokio::test]
    async fn recurring_schedule_lands_in_the_72h_window() {
        let fake = Arc::new(Fake::default());
        let svc = service(&fake);
        let schedule = svc
            .create_recurring(
                user(),
                &NewRecurringSchedule {
                    direction: "bill".to_owned(),
                    title: "Rent".to_owned(),
                    amount: decimal("8000.00"),
                    currency: Currency::Egp,
                    account_id: None,
                    cadence: Cadence::Monthly,
                    anchor_date: NaiveDate::from_ymd_opt(2026, 10, 14).unwrap(),
                    alert_lead_hours: 72,
                    next_due_date: NaiveDate::from_ymd_opt(2026, 10, 14).unwrap(),
                },
                now(),
            )
            .await
            .unwrap();
        assert_eq!(
            schedule.next_due_date,
            NaiveDate::from_ymd_opt(2026, 12, 14).unwrap(),
            "monthly from anchor, after today"
        );
        let alerts = svc.recurring_alerts(user(), now()).await.unwrap();
        assert_eq!(alerts.len(), 1);
        assert_eq!(alerts[0].hours_until_due, 34);
        let later = now() + Duration::days(10);
        let none_due = svc.recurring_alerts(user(), later).await.unwrap();
        assert!(
            none_due.is_empty(),
            "nothing is due in ten days: {none_due:?}"
        );
    }

    #[tokio::test]
    async fn pending_triage_count_counts_only_pending_review_rows() {
        let fake = Arc::new(Fake::default());
        let svc = service(&fake);
        let uid = user();
        assert_eq!(svc.pending_triage_count(uid).await.unwrap(), 0);
        for (index, triage) in [
            TriageStatus::PendingReview,
            TriageStatus::Auto,
            TriageStatus::PendingReview,
        ]
        .into_iter()
        .enumerate()
        {
            fake.transactions.lock().unwrap().push(Transaction {
                id: Uuid::new_v4(),
                account_id: Uuid::new_v4(),
                account_name: "Bank".to_owned(),
                account_type: "bank".to_owned(),
                direction: Direction::Debit,
                amount: decimal("10.00"),
                currency: Currency::Egp,
                balance_amount: decimal("10.00"),
                egp_equivalent: None,
                intent_bucket: None,
                merchant: Some(format!("m{index}")),
                counterparty: None,
                primary_category_id: None,
                note: None,
                raw_source: None,
                source: "capture".to_owned(),
                triage_status: triage,
                impulse_flag: false,
                transfer_pair_id: None,
                created_at: now(),
                updated_at: now(),
            });
        }
        assert_eq!(svc.pending_triage_count(uid).await.unwrap(), 2);
    }

    #[tokio::test]
    async fn quick_add_arabic_digits_and_keywords_capture_egyptian_taxi() {
        let fake = Arc::new(Fake::default());
        let cash = fake.seed_account("Cash", "cash", Currency::Egp);
        let outcome = service(&fake)
            .capture(
                user(),
                "quick-1",
                CaptureCommand {
                    input: CaptureInput::QuickAdd {
                        text: "٥٠ تاكسي كاش".to_owned(),
                        direction: None,
                    },
                    account_id: None,
                    fx_rate: None,
                },
                now(),
            )
            .await
            .unwrap();
        let tx = outcome.transaction();
        assert_eq!(tx.amount, decimal("50"));
        assert_eq!(tx.currency, Currency::Egp);
        assert_eq!(tx.merchant.as_deref(), Some("تاكسي"));
        assert_eq!(tx.intent_bucket, Some(IntentBucket::EssentialNeed));
        assert_eq!(tx.direction, Direction::Debit);
        assert_eq!(fake.balance(cash), decimal("-50"));
    }

    #[tokio::test]
    async fn quick_add_zero_amount_is_rejected() {
        let fake = Arc::new(Fake::default());
        let _ = fake.seed_account("Cash", "cash", Currency::Egp);
        let err = service(&fake)
            .capture(
                user(),
                "quick-zero",
                CaptureCommand {
                    input: CaptureInput::QuickAdd {
                        text: "0 قهوة".to_owned(),
                        direction: None,
                    },
                    account_id: None,
                    fx_rate: None,
                },
                now(),
            )
            .await
            .unwrap_err();
        assert!(matches!(err, FinanceError::Validation(_)));
        assert!(fake.transactions().is_empty());
    }

    #[tokio::test]
    async fn dry_run_parses_arabic_quick_add_without_writing() {
        let fake = Arc::new(Fake::default());
        let cash = fake.seed_account("Cash Wallet", "cash", Currency::Egp);
        let preview = service(&fake)
            .dry_run_capture(
                user(),
                CaptureCommand {
                    input: CaptureInput::QuickAdd {
                        text: "٥٠ تاكسي كاش".to_owned(),
                        direction: None,
                    },
                    account_id: None,
                    fx_rate: None,
                },
                now(),
            )
            .await
            .unwrap();
        assert_eq!(preview.direction, Direction::Debit);
        assert_eq!(preview.amount, decimal("50"));
        assert_eq!(preview.currency, Currency::Egp);
        assert_eq!(preview.merchant.as_deref(), Some("تاكسي"));
        assert_eq!(preview.intent_bucket, Some(IntentBucket::EssentialNeed));
        assert_eq!(preview.triage_status, TriageStatus::Auto);
        assert_eq!(preview.account_id, Some(cash));
        assert_eq!(preview.account_name.as_deref(), Some("Cash Wallet"));
        assert_eq!(preview.account_confidence, "high");
        assert!(preview.parse_errors.is_empty());
        assert!(fake.transactions().is_empty());
        assert_eq!(fake.balance(cash), Decimal::ZERO);

        let bad = service(&fake)
            .dry_run_capture(user(), capture_sms("not a bank message"), now())
            .await;
        assert!(matches!(bad, Err(FinanceError::UnparseableSms(reason)) if !reason.is_empty()));
    }

    #[tokio::test]
    async fn account_patch_delete_and_reconcile_flow() {
        let fake = Arc::new(Fake::default());
        let svc = service(&fake);
        let account = svc
            .create_account(
                user(),
                &NewAccount {
                    name: "  Main Bank  ".to_owned(),
                    account_type: "BANK".to_owned(),
                    currency: Currency::Egp,
                    opening_balance: decimal("100.00"),
                },
            )
            .await
            .unwrap();
        assert_eq!(account.name, "Main Bank");
        assert_eq!(account.account_type, "bank");

        let renamed = svc
            .update_account(
                user(),
                account.id,
                &AccountUpdate {
                    name: Some("Salary Bank".to_owned()),
                    account_type: Some("wallet".to_owned()),
                    currency: None,
                },
            )
            .await
            .unwrap();
        assert_eq!(renamed.name, "Salary Bank");
        assert_eq!(renamed.account_type, "wallet");

        assert!(matches!(
            svc.update_account(
                user(),
                account.id,
                &AccountUpdate {
                    account_type: Some("crypto".to_owned()),
                    ..AccountUpdate::default()
                }
            )
            .await,
            Err(FinanceError::Validation(_))
        ));

        let rec = svc
            .reconcile_account(
                user(),
                account.id,
                decimal("250.00"),
                Some("counted cash".to_owned()),
                "rec-1",
                now(),
            )
            .await
            .unwrap();
        assert!(!rec.replayed);
        assert_eq!(rec.account.balance, decimal("250.00"));
        let adjustment = rec.adjustment.unwrap();
        assert_eq!(adjustment.direction, Direction::Credit);
        assert_eq!(adjustment.amount, decimal("150.00"));
        assert_eq!(adjustment.merchant.as_deref(), Some("Balance adjustment"));
        assert_eq!(adjustment.source, "adjustment");
        assert_eq!(adjustment.triage_status, TriageStatus::Confirmed);

        let replay = svc
            .reconcile_account(user(), account.id, decimal("250.00"), None, "rec-1", now())
            .await
            .unwrap();
        assert!(replay.replayed);
        assert_eq!(replay.adjustment.unwrap().id, adjustment.id);
        assert_eq!(fake.balance(account.id), decimal("250.00"));

        let noop = svc
            .reconcile_account(user(), account.id, decimal("250.00"), None, "rec-2", now())
            .await
            .unwrap();
        assert!(!noop.replayed);
        assert!(noop.adjustment.is_none());
        assert_eq!(fake.transactions().len(), 1);

        assert!(matches!(
            svc.reconcile_account(user(), account.id, decimal("-1"), None, "rec-3", now())
                .await,
            Err(FinanceError::Validation(_))
        ));

        assert!(matches!(
            svc.update_account(
                user(),
                account.id,
                &AccountUpdate {
                    currency: Some(Currency::Usd),
                    ..AccountUpdate::default()
                }
            )
            .await,
            Err(FinanceError::Unprocessable {
                code: "currency_immutable",
                ..
            })
        ));

        assert!(matches!(
            svc.delete_account(user(), account.id).await,
            Err(FinanceError::Conflict {
                code: "account_has_transactions",
                ..
            })
        ));
        assert!(matches!(
            svc.delete_account(other_user(), account.id).await,
            Err(FinanceError::NotFound(_))
        ));

        let empty = fake.seed_account("Empty", "cash", Currency::Egp);
        svc.delete_account(user(), empty).await.unwrap();
        assert!(matches!(
            svc.delete_account(user(), empty).await,
            Err(FinanceError::NotFound(_))
        ));
    }

    #[tokio::test]
    async fn manual_transaction_create_patch_delete_and_impulse() {
        let fake = Arc::new(Fake::default());
        let svc = service(&fake);
        let bank = fake.seed_account("Bank", "bank", Currency::Egp);
        let category = fake.seed_category(user(), "Coffee");
        let late = Utc.with_ymd_and_hms(2026, 12, 12, 21, 30, 0).unwrap(); // 23:30 Cairo
        let command = CreateTransactionCommand {
            account_id: bank,
            direction: Direction::Debit,
            amount: decimal("120.00"),
            currency: Currency::Egp,
            merchant: Some("Cafe".to_owned()),
            counterparty: None,
            intent_bucket: Some(IntentBucket::LifestyleWant),
            primary_category_id: Some(category),
            note: Some("late coffee".to_owned()),
            occurred_at: Some(late),
            fx_rate: None,
        };
        let outcome = svc
            .create_transaction(user(), "manual-1", &command, now())
            .await
            .unwrap();
        assert!(outcome.created);
        let tx = outcome.transaction.clone();
        assert!(tx.impulse_flag, "23:30 Cairo lifestyle_want is impulse");
        assert_eq!(tx.source, "manual");
        assert_eq!(tx.primary_category_id, Some(category));
        assert_eq!(tx.note.as_deref(), Some("late coffee"));
        assert_eq!(fake.balance(bank), decimal("-120.00"));

        let replay = svc
            .create_transaction(user(), "manual-1", &command, now())
            .await
            .unwrap();
        assert!(!replay.created);
        assert_eq!(replay.transaction.id, tx.id);
        assert_eq!(fake.balance(bank), decimal("-120.00"));

        let patched = svc
            .update_transaction(
                user(),
                tx.id,
                &TransactionUpdate {
                    intent_bucket: Some(Some(IntentBucket::EssentialNeed)),
                    note: Some(None),
                    ..TransactionUpdate::default()
                },
                now(),
            )
            .await
            .unwrap();
        assert_eq!(patched.intent_bucket, Some(IntentBucket::EssentialNeed));
        assert_eq!(patched.triage_status, TriageStatus::Confirmed);
        assert!(!patched.impulse_flag, "essential_need is never impulse");
        assert!(patched.note.is_none());

        let cleared = svc
            .update_transaction(
                user(),
                tx.id,
                &TransactionUpdate {
                    primary_category_id: Some(None),
                    triage_status: Some(TriageStatus::PendingReview),
                    ..TransactionUpdate::default()
                },
                now(),
            )
            .await
            .unwrap();
        assert!(cleared.primary_category_id.is_none());
        assert_eq!(cleared.triage_status, TriageStatus::PendingReview);

        assert!(matches!(
            svc.update_transaction(other_user(), tx.id, &TransactionUpdate::default(), now())
                .await,
            Err(FinanceError::NotFound(_))
        ));

        svc.delete_transaction(user(), tx.id, false).await.unwrap();
        assert_eq!(fake.balance(bank), Decimal::ZERO);
        assert!(matches!(
            svc.delete_transaction(user(), tx.id, false).await,
            Err(FinanceError::NotFound(_))
        ));
    }

    #[tokio::test]
    async fn bulk_triage_confirms_owned_and_reports_failures() {
        let fake = Arc::new(Fake::default());
        let bank = fake.seed_account("Bank", "bank", Currency::Egp);
        let svc = service(&fake);
        let first = svc
            .create_transaction(
                user(),
                "t-1",
                &manual(
                    bank,
                    Direction::Debit,
                    "40",
                    Some(IntentBucket::LifestyleWant),
                    Some("Coffee"),
                    now(),
                ),
                now(),
            )
            .await
            .unwrap()
            .transaction;
        let missing = Uuid::new_v4();
        let outcome = svc
            .confirm_triage_bulk(
                user(),
                vec![
                    TriageConfirmItem {
                        transaction_id: first.id,
                        intent_bucket: IntentBucket::EssentialNeed,
                        note: Some("taxi".to_owned()),
                        primary_category_id: None,
                    },
                    TriageConfirmItem {
                        transaction_id: missing,
                        intent_bucket: IntentBucket::EssentialNeed,
                        note: None,
                        primary_category_id: None,
                    },
                ],
                now(),
            )
            .await
            .unwrap();
        assert_eq!(outcome.confirmed.len(), 1);
        assert_eq!(
            outcome.confirmed[0].intent_bucket,
            Some(IntentBucket::EssentialNeed)
        );
        assert_eq!(outcome.confirmed[0].triage_status, TriageStatus::Confirmed);
        assert_eq!(outcome.failed.len(), 1);
        assert_eq!(outcome.failed[0].transaction_id, missing);
        assert_eq!(outcome.failed[0].code, "not_found");
    }

    #[tokio::test]
    async fn transfer_creates_pair_atomically_and_delete_reverses_balances() {
        let fake = Arc::new(Fake::default());
        let from = fake.seed_account("Bank", "bank", Currency::Egp);
        let to = fake.seed_account("Cash", "cash", Currency::Egp);
        let svc = service(&fake);
        let command = TransferCommand {
            from_account_id: from,
            to_account_id: to,
            amount: decimal("500.00"),
            currency: Currency::Egp,
            note: Some("ATM".to_owned()),
            occurred_at: None,
        };
        let outcome = svc
            .create_transfer(user(), "tr-1", &command, now())
            .await
            .unwrap();
        assert!(outcome.created);
        assert_eq!(outcome.out.direction, Direction::Debit);
        assert_eq!(outcome.r#in.direction, Direction::Credit);
        assert_eq!(
            outcome.out.intent_bucket,
            Some(IntentBucket::InternalTransfer)
        );
        assert_eq!(outcome.r#in.transfer_pair_id, Some(outcome.out.id));
        assert_eq!(fake.balance(from), decimal("-500.00"));
        assert_eq!(fake.balance(to), decimal("500.00"));

        let replay = svc
            .create_transfer(user(), "tr-1", &command, now())
            .await
            .unwrap();
        assert!(!replay.created);
        assert_eq!(replay.out.id, outcome.out.id);
        assert_eq!(replay.r#in.id, outcome.r#in.id);
        assert_eq!(fake.transactions().len(), 2);

        assert!(matches!(
            svc.update_transaction(
                user(),
                outcome.out.id,
                &TransactionUpdate {
                    intent_bucket: Some(Some(IntentBucket::EssentialNeed)),
                    ..TransactionUpdate::default()
                },
                now()
            )
            .await,
            Err(FinanceError::Unprocessable {
                code: "transfer_leg_immutable",
                ..
            })
        ));

        svc.delete_transaction(user(), outcome.out.id, true)
            .await
            .unwrap();
        assert!(fake.transactions().is_empty());
        assert_eq!(fake.balance(from), Decimal::ZERO);
        assert_eq!(fake.balance(to), Decimal::ZERO);

        let second = svc
            .create_transfer(user(), "tr-2", &command, now())
            .await
            .unwrap();
        svc.delete_transaction(user(), second.out.id, false)
            .await
            .unwrap();
        assert_eq!(fake.transactions().len(), 1);
        assert_eq!(fake.balance(from), Decimal::ZERO);
        assert_eq!(fake.balance(to), decimal("500.00"));
        let survivor = fake.transactions().pop().unwrap();
        assert!(survivor.transfer_pair_id.is_none());
        assert!(survivor.intent_bucket.is_none());

        let cash = fake.seed_account("USD", "bank", Currency::Usd);
        let mismatch = TransferCommand {
            from_account_id: from,
            to_account_id: cash,
            amount: decimal("10.00"),
            currency: Currency::Egp,
            note: None,
            occurred_at: None,
        };
        assert!(matches!(
            svc.create_transfer(user(), "tr-3", &mismatch, now()).await,
            Err(FinanceError::CurrencyMismatch { .. })
        ));
    }

    #[tokio::test]
    async fn search_transactions_clamps_limit_and_validates_range() {
        let fake = Arc::new(Fake::default());
        let bank = fake.seed_account("Bank", "bank", Currency::Egp);
        let svc = service(&fake);
        let category = fake.seed_category(user(), "Coffee");
        let mut created = Vec::new();
        for (index, merchant) in ["Zayed Coffee", "Taxi", "قهوة"].iter().enumerate() {
            let mut cmd = manual(
                bank,
                Direction::Debit,
                "50",
                Some(IntentBucket::LifestyleWant),
                Some(merchant),
                now() - Duration::minutes(i64::try_from(index).unwrap()),
            );
            cmd.primary_category_id = Some(category);
            created.push(
                svc.create_transaction(user(), &format!("s-{index}"), &cmd, now())
                    .await
                    .unwrap()
                    .transaction,
            );
        }
        let page = svc
            .search_transactions(
                user(),
                TransactionQuery {
                    q: Some("  COFFEE ".to_owned()),
                    limit: 999,
                    ..TransactionQuery::default()
                },
            )
            .await
            .unwrap();
        assert_eq!(page.items.len(), 1);
        assert_eq!(page.items[0].id, created[0].id);

        let page = svc
            .search_transactions(
                user(),
                TransactionQuery {
                    q: Some("قهوه".to_owned()),
                    limit: 1,
                    ..TransactionQuery::default()
                },
            )
            .await
            .unwrap();
        assert_eq!(page.items.len(), 1);
        assert_eq!(page.items[0].id, created[2].id);

        let page = svc
            .search_transactions(
                user(),
                TransactionQuery {
                    limit: 2,
                    ..TransactionQuery::default()
                },
            )
            .await
            .unwrap();
        assert_eq!(page.items.len(), 2);
        let cursor = page.next_cursor.unwrap();
        let next = svc
            .search_transactions(
                user(),
                TransactionQuery {
                    cursor: Some(cursor),
                    limit: 2,
                    ..TransactionQuery::default()
                },
            )
            .await
            .unwrap();
        assert_eq!(next.items.len(), 1);
        assert!(next.next_cursor.is_none());

        let error = svc
            .search_transactions(
                user(),
                TransactionQuery {
                    from: Some(now()),
                    to: Some(now() - Duration::days(1)),
                    ..TransactionQuery::default()
                },
            )
            .await
            .unwrap_err();
        assert!(matches!(error, FinanceError::Validation(_)));
    }

    #[tokio::test]
    async fn recurring_update_pay_replay_and_delete() {
        let fake = Arc::new(Fake::default());
        let bank = fake.seed_account("Bank", "bank", Currency::Egp);
        let svc = service(&fake);
        let schedule = svc
            .create_recurring(
                user(),
                &NewRecurringSchedule {
                    direction: "bill".to_owned(),
                    title: "Internet".to_owned(),
                    amount: decimal("600.00"),
                    currency: Currency::Egp,
                    account_id: Some(bank),
                    cadence: Cadence::Monthly,
                    anchor_date: NaiveDate::from_ymd_opt(2026, 12, 15).unwrap(),
                    alert_lead_hours: 72,
                    next_due_date: NaiveDate::from_ymd_opt(2026, 12, 15).unwrap(),
                },
                now(),
            )
            .await
            .unwrap();
        assert_eq!(
            schedule.next_due_date,
            NaiveDate::from_ymd_opt(2026, 12, 15).unwrap()
        );

        let patched = svc
            .update_recurring(
                user(),
                schedule.id,
                &RecurringPatch {
                    title: Some("Home Internet".to_owned()),
                    amount: Some(decimal("650.00")),
                    cadence: Some(Cadence::Weekly),
                    ..RecurringPatch::default()
                },
                now(),
            )
            .await
            .unwrap();
        assert_eq!(patched.title, "Home Internet");
        assert_eq!(patched.cadence, Cadence::Weekly);
        assert_eq!(
            patched.next_due_date,
            NaiveDate::from_ymd_opt(2026, 12, 15).unwrap()
        );

        let paid = svc
            .pay_recurring(
                user(),
                schedule.id,
                "pay-1",
                &RecurringPayCommand::default(),
                now(),
            )
            .await
            .unwrap();
        assert!(!paid.replayed);
        assert_eq!(paid.transaction.amount, decimal("650.00"));
        assert_eq!(paid.transaction.direction, Direction::Debit);
        assert_eq!(
            paid.schedule.next_due_date,
            NaiveDate::from_ymd_opt(2026, 12, 22).unwrap()
        );
        assert_eq!(fake.balance(bank), decimal("-650.00"));

        let replay = svc
            .pay_recurring(
                user(),
                schedule.id,
                "pay-1",
                &RecurringPayCommand::default(),
                now(),
            )
            .await
            .unwrap();
        assert!(replay.replayed);
        assert_eq!(replay.transaction.id, paid.transaction.id);
        assert_eq!(replay.schedule.next_due_date, paid.schedule.next_due_date);
        assert_eq!(fake.balance(bank), decimal("-650.00"));
        assert_eq!(fake.transactions().len(), 1);

        let override_pay = svc
            .pay_recurring(
                user(),
                schedule.id,
                "pay-2",
                &RecurringPayCommand {
                    account_id: Some(bank),
                    amount: Some(decimal("100.00")),
                    occurred_at: None,
                    note: Some("partial".to_owned()),
                },
                now(),
            )
            .await
            .unwrap();
        assert_eq!(override_pay.transaction.amount, decimal("100.00"));
        assert_eq!(
            override_pay.schedule.next_due_date,
            NaiveDate::from_ymd_opt(2026, 12, 29).unwrap()
        );

        assert!(matches!(
            svc.pay_recurring(
                other_user(),
                schedule.id,
                "pay-x",
                &RecurringPayCommand::default(),
                now()
            )
            .await,
            Err(FinanceError::NotFound(_))
        ));
        assert!(matches!(
            svc.update_recurring(other_user(), schedule.id, &RecurringPatch::default(), now())
                .await,
            Err(FinanceError::NotFound(_))
        ));

        let inactive = svc
            .update_recurring(
                user(),
                schedule.id,
                &RecurringPatch {
                    active: Some(false),
                    ..RecurringPatch::default()
                },
                now(),
            )
            .await
            .unwrap();
        assert!(!inactive.active);
        assert!(svc
            .list_recurring(user(), Some(true))
            .await
            .unwrap()
            .is_empty());
        assert_eq!(
            svc.list_recurring(user(), Some(false)).await.unwrap().len(),
            1
        );

        svc.delete_recurring(user(), schedule.id).await.unwrap();
        assert!(matches!(
            svc.delete_recurring(user(), schedule.id).await,
            Err(FinanceError::NotFound(_))
        ));
    }

    #[tokio::test]
    async fn summary_returns_exact_decimals_and_excludes_transfers_and_adjustments() {
        let fake = Arc::new(Fake::default());
        let bank = fake.seed_account("Bank", "bank", Currency::Egp);
        let cash = fake.seed_account("Cash", "cash", Currency::Egp);
        let _usd = fake.seed_account("USD Bank", "bank", Currency::Usd);
        fake.set_balance(bank, decimal("1000.00"));
        let svc = service(&fake);
        let month = NaiveDate::from_ymd_opt(2026, 12, 1).unwrap();
        svc.create_transaction(
            user(),
            "sum-income",
            &manual(
                bank,
                Direction::Credit,
                "3000.00",
                None,
                Some("Salary"),
                Utc.with_ymd_and_hms(2026, 12, 1, 10, 0, 0).unwrap(),
            ),
            now(),
        )
        .await
        .unwrap();
        svc.create_transaction(
            user(),
            "sum-coffee",
            &manual(
                bank,
                Direction::Debit,
                "450.00",
                Some(IntentBucket::LifestyleWant),
                Some("Coffee"),
                Utc.with_ymd_and_hms(2026, 12, 5, 10, 0, 0).unwrap(),
            ),
            now(),
        )
        .await
        .unwrap();
        svc.create_transaction(
            user(),
            "sum-taxi",
            &manual(
                bank,
                Direction::Debit,
                "200.00",
                Some(IntentBucket::EssentialNeed),
                Some("Taxi"),
                Utc.with_ymd_and_hms(2026, 11, 20, 10, 0, 0).unwrap(),
            ),
            now(),
        )
        .await
        .unwrap();
        svc.create_transfer(
            user(),
            "sum-transfer",
            &TransferCommand {
                from_account_id: bank,
                to_account_id: cash,
                amount: decimal("500.00"),
                currency: Currency::Egp,
                note: None,
                occurred_at: Some(Utc.with_ymd_and_hms(2026, 12, 6, 10, 0, 0).unwrap()),
            },
            now(),
        )
        .await
        .unwrap();

        let summary = svc
            .summary(user(), Currency::Egp, Some(month), 3)
            .await
            .unwrap();
        assert_eq!(summary.currency, Currency::Egp);
        assert_eq!(summary.total_balance, decimal("3350.00"));
        assert_eq!(summary.balances_by_currency.len(), 2);
        assert_eq!(summary.month.income, decimal("3000.00"));
        assert_eq!(summary.month.expense, decimal("450.00"));
        assert_eq!(summary.month.net, decimal("2550.00"));
        assert_eq!(summary.bucket_totals.len(), 5);
        let lifestyle = summary
            .bucket_totals
            .iter()
            .find(|b| b.bucket == IntentBucket::LifestyleWant)
            .unwrap();
        assert_eq!(lifestyle.total, decimal("450.00"));
        assert_eq!(lifestyle.share_bps, 10_000);
        let essential = summary
            .bucket_totals
            .iter()
            .find(|b| b.bucket == IntentBucket::EssentialNeed)
            .unwrap();
        assert_eq!(essential.total, Decimal::ZERO);
        assert_eq!(summary.runway.liquid_reserves, decimal("3350.00"));
        assert_eq!(summary.runway.monthly_overhead, decimal("216.6667"));
        assert_eq!(summary.runway.months_tenths, 155);
        assert!(summary.runway.has_overhead);
        assert_eq!(summary.runway.window_months, 3);
        assert_eq!(summary.pending_triage_count, 0);

        let empty_user = other_user();
        let empty = svc
            .summary(empty_user, Currency::Usd, Some(month), 3)
            .await
            .unwrap();
        assert_eq!(empty.total_balance, Decimal::ZERO);
        assert!(empty.balances_by_currency.is_empty());
        assert_eq!(empty.month.net, Decimal::ZERO);
        assert_eq!(empty.runway.months_tenths, 0);
        assert!(!empty.runway.has_overhead);
        assert_eq!(empty.bucket_totals.len(), 5);

        assert!(matches!(
            svc.summary(user(), Currency::Egp, Some(month), 0).await,
            Err(FinanceError::Validation(_))
        ));
    }

    #[tokio::test]
    async fn budgets_categories_and_shortcut_events() {
        let fake = Arc::new(Fake::default());
        let svc = service(&fake);
        let budget = svc
            .put_budget(
                user(),
                IntentBucket::LifestyleWant,
                decimal("1500.00"),
                Currency::Egp,
            )
            .await
            .unwrap();
        assert_eq!(budget.intent_bucket.as_deref(), Some("lifestyle_want"));
        let budget = svc
            .put_budget(
                user(),
                IntentBucket::LifestyleWant,
                decimal("1800.00"),
                Currency::Egp,
            )
            .await
            .unwrap();
        assert_eq!(budget.monthly_limit, decimal("1800.00"));
        assert_eq!(svc.list_budgets(user()).await.unwrap().len(), 1);
        assert!(matches!(
            svc.put_budget(
                user(),
                IntentBucket::InternalTransfer,
                decimal("10"),
                Currency::Egp
            )
            .await,
            Err(FinanceError::Validation(_))
        ));

        let _category = fake.seed_category(user(), "Coffee");
        assert_eq!(svc.list_categories(user()).await.unwrap().len(), 1);
        assert!(svc.list_categories(other_user()).await.unwrap().is_empty());

        let bank = fake.seed_account("Bank", "bank", Currency::Egp);
        let tx = svc
            .create_transaction(
                user(),
                "ev-tx",
                &manual(
                    bank,
                    Direction::Debit,
                    "50",
                    Some(IntentBucket::LifestyleWant),
                    Some("Coffee"),
                    now(),
                ),
                now(),
            )
            .await
            .unwrap()
            .transaction;
        let event = |id: &str, action: &str, transaction_id: Uuid| ShortcutEventInput {
            id: Some(id.to_owned()),
            client_event_id: None,
            event_type: "review_action".to_owned(),
            action: action.to_owned(),
            transaction_id,
            occurred_at_iso: "2026-12-12T12:00:00Z".to_owned(),
        };
        let outcome = svc
            .apply_shortcut_events(
                user(),
                vec![
                    event("e1", "confirm", tx.id),
                    event("e1", "confirm", tx.id),
                    event("e2", "edit", tx.id),
                    event("e3", "confirm", Uuid::new_v4()),
                    ShortcutEventInput {
                        id: None,
                        client_event_id: None,
                        event_type: "review_action".to_owned(),
                        action: "confirm".to_owned(),
                        transaction_id: tx.id,
                        occurred_at_iso: "not-a-date".to_owned(),
                    },
                ],
                now(),
            )
            .await
            .unwrap();
        assert_eq!(outcome.applied, 2);
        assert_eq!(outcome.skipped, 3);
        let updated = svc
            .search_transactions(
                user(),
                TransactionQuery {
                    q: None,
                    limit: 10,
                    ..TransactionQuery::default()
                },
            )
            .await
            .unwrap()
            .items
            .into_iter()
            .find(|row| row.id == tx.id)
            .unwrap();
        assert_eq!(updated.triage_status, TriageStatus::PendingReview);
        assert!(updated.intent_bucket.is_some());

        let templates = svc.shortcut_templates();
        assert_eq!(templates.len(), 6);
        assert!(templates.iter().any(|t| t.template_type == "qnb"));
        assert!(svc.shortcut_template("qnb").is_some());
        assert!(svc.shortcut_template("unknown_bank").is_none());
    }
}
