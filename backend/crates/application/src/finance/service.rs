//! Capture pipeline and recurring scheduler use cases (task Full
//! Implementation Context items 1–3).

use std::sync::Arc;

use chrono::{DateTime, Duration, NaiveDate, Timelike, Utc};
use lifeos_domain::finance::intent::IntentBucket;
use lifeos_domain::finance::ledger::Direction;
use lifeos_domain::finance::money::{Currency, Money};
use lifeos_domain::finance::parser::{is_subscription_merchant, parse_sms, Institution};
use lifeos_domain::finance::quick_add::{parse_quick_add, WalletHint};
use lifeos_domain::finance::recurring::{self, Cadence};
use lifeos_domain::finance::transfer_pair::{try_pair, TransferLeg, PAIR_WINDOW_MINUTES};
use rust_decimal::Decimal;
use uuid::Uuid;

use crate::laya::{LayaClassifier, LayaRoute, LayaSchema};

use super::error::FinanceError;
use super::ports::{
    Account, AccountRepository, FinanceEvent, FinanceEventPublisher, NewAccount,
    NewRecurringSchedule, NewTransaction, RecurringSchedule, RecurringScheduleRepository,
    Transaction, TransactionRepository, TriageStatus,
};

/// The input form of one capture.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum CaptureInput {
    /// Raw Egyptian bank / InstaPay / Vodafone Cash SMS.
    Sms(String),
    /// Natural-language quick-add, e.g. `50 taxi cash`.
    QuickAdd(String),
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
    events: Arc<dyn FinanceEventPublisher>,
    laya: Option<Arc<dyn LayaClassifier>>,
}

impl FinanceService {
    /// Builds the service from its ports.
    #[must_use]
    pub const fn new(
        accounts: Arc<dyn AccountRepository>,
        transactions: Arc<dyn TransactionRepository>,
        recurring: Arc<dyn RecurringScheduleRepository>,
        events: Arc<dyn FinanceEventPublisher>,
    ) -> Self {
        Self {
            accounts,
            transactions,
            recurring,
            events,
            laya: None,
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
        if new.name.trim().is_empty() {
            return Err(FinanceError::Validation(
                "account name is required".to_owned(),
            ));
        }
        if new.account_type.trim().is_empty() {
            return Err(FinanceError::Validation(
                "account_type is required".to_owned(),
            ));
        }
        if new.opening_balance < Decimal::ZERO {
            return Err(FinanceError::Validation(
                "opening balance must be non-negative".to_owned(),
            ));
        }
        self.accounts.create(user_id, new).await
    }

    /// Lists this user's accounts.
    pub async fn list_accounts(&self, user_id: Uuid) -> Result<Vec<Account>, FinanceError> {
        self.accounts.list(user_id).await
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

        let draft = self.build_draft(&command.input, now).await?;
        let account = self
            .resolve_account(
                user_id,
                command.account_id.or(draft.account_hint),
                draft.institution,
                draft.wallet_hint,
            )
            .await?;
        let (egp_equivalent, balance_amount) = capture_amounts(&draft, &account, command.fx_rate)?;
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
            raw_source: draft.raw_source.clone(),
            triage_status: draft.triage,
            impulse_flag: false,
            idempotency_key: idempotency_key.to_owned(),
        };
        let outcome = self.transactions.record(user_id, &new, now).await?;
        if !outcome.created {
            return Ok(CaptureOutcome::Replayed(outcome.transaction));
        }

        let transaction = self
            .pair_if_possible(user_id, outcome.transaction, &account, &draft, now)
            .await?;
        self.emit_events(user_id, &transaction, now).await;
        Ok(CaptureOutcome::Created(transaction))
    }

    async fn pair_if_possible(
        &self,
        user_id: Uuid,
        mut transaction: Transaction,
        account: &Account,
        draft: &CaptureDraft,
        now: DateTime<Utc>,
    ) -> Result<Transaction, FinanceError> {
        let Some(candidate) = self
            .transactions
            .find_transfer_candidate(
                user_id,
                account.id,
                draft.direction.opposite(),
                draft.amount,
                now - Duration::minutes(PAIR_WINDOW_MINUTES),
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
            // The channel is not a stored column; InstaPay is recoverable from
            // the audit source / handle so a Bank <-> InstaPay pair links in
            // either capture order (Doc 03 §4.4-7).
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

    async fn emit_events(&self, user_id: Uuid, transaction: &Transaction, now: DateTime<Utc>) {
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
                now - Duration::days(31),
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
        if new.title.trim().is_empty() {
            return Err(FinanceError::Validation("title is required".to_owned()));
        }
        if !matches!(new.direction.as_str(), "income" | "bill") {
            return Err(FinanceError::Validation(
                "direction must be income or bill".to_owned(),
            ));
        }
        if new.amount <= Decimal::ZERO {
            return Err(FinanceError::Validation(
                "amount must be positive".to_owned(),
            ));
        }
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
        new.next_due_date = resolve_next_due(new.anchor_date, new.cadence, now.date_naive());
        self.recurring.create(user_id, &new).await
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

    async fn build_draft(
        &self,
        input: &CaptureInput,
        now: DateTime<Utc>,
    ) -> Result<CaptureDraft, FinanceError> {
        match input {
            CaptureInput::Sms(raw) => {
                let parsed = parse_sms(raw)
                    .map_err(|_| FinanceError::UnparseableSms(raw.trim().to_owned()))?;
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
                    if let Some(classified) = self
                        .laya_bucket(raw, parsed.merchant.as_deref(), parsed.amount, now)
                        .await
                    {
                        intent = Some(classified.0);
                        if classified.1 == LayaRoute::Auto {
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
                })
            }
            CaptureInput::QuickAdd(text) => {
                let parsed = parse_quick_add(text, Currency::default_egp())
                    .map_err(|error| FinanceError::UnparseableSms(error.to_string()))?;
                let triage = if parsed.intent_hint.is_some() {
                    TriageStatus::Auto
                } else {
                    TriageStatus::PendingReview
                };
                Ok(CaptureDraft {
                    direction: Direction::Debit,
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
                })
            }
            CaptureInput::Structured(structured) => {
                if structured.amount < Decimal::ZERO {
                    return Err(FinanceError::Validation(
                        "amount must be non-negative".to_owned(),
                    ));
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
        let resolved = hinted
            .or_else(|| match institution {
                Institution::VodafoneCash => accounts
                    .iter()
                    .find(|account| {
                        account.account_type.eq_ignore_ascii_case("wallet")
                            || account.name.to_lowercase().contains("vodafone")
                    })
                    .cloned()
                    .or_else(|| by_type(&["wallet"])),
                Institution::Instapay => by_type(&["bank"]).or_else(|| by_type(&["wallet"])),
                Institution::BanqueMisr
                | Institution::Cib
                | Institution::Nbe
                | Institution::Qnb => accounts
                    .iter()
                    .find(|account| account_matches_institution(account, institution))
                    .cloned()
                    .or_else(|| by_type(&["bank"])),
                Institution::Unknown => None,
            })
            .or_else(|| {
                accounts
                    .iter()
                    .find(|account| account.currency == Currency::Egp)
                    .cloned()
            });
        resolved.ok_or_else(|| {
            FinanceError::AccountUnresolved("no EGP account to default to".to_owned())
        })
    }
}

/// Exact EGP equivalent (explicit rate only) and the exact balance delta in
/// the account currency (Doc 03 §4.3, D6).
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

fn capture_amounts(
    draft: &CaptureDraft,
    account: &Account,
    fx_rate: Option<Decimal>,
) -> Result<(Option<Decimal>, Decimal), FinanceError> {
    let money = Money::new(draft.amount, draft.currency);
    let egp_equivalent = match (fx_rate, draft.currency) {
        (Some(rate), currency) if currency != Currency::Egp => Some(
            money
                .to_egp(rate)
                .map_err(|error| FinanceError::Validation(format!("invalid fx_rate: {error}")))?
                .amount,
        ),
        _ => None,
    };
    if draft.currency == account.currency {
        return Ok((egp_equivalent, draft.amount));
    }
    if account.currency == Currency::Egp {
        return egp_equivalent.map(|amount| (egp_equivalent, amount)).ok_or(
            FinanceError::CurrencyMismatch {
                amount: draft.currency,
                account: account.currency,
            },
        );
    }
    Err(FinanceError::CurrencyMismatch {
        amount: draft.currency,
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
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::collections::HashMap;
    use std::str::FromStr;
    use std::sync::Mutex;

    use async_trait::async_trait;
    use chrono::TimeZone;
    use lifeos_domain::finance::recurring::Cadence;

    use super::*;
    use crate::finance::ports::RecordOutcome;
    use crate::laya::{LayaDecision, LayaError};

    #[derive(Default)]
    struct Fake {
        accounts: Mutex<Vec<Account>>,
        transactions: Mutex<Vec<Transaction>>,
        keys: Mutex<HashMap<String, Uuid>>,
        events: Mutex<Vec<FinanceEvent>>,
        schedules: Mutex<Vec<RecurringSchedule>>,
    }

    impl Fake {
        fn seed_account(&self, name: &str, kind: &str, currency: Currency) -> Uuid {
            let account = Account {
                id: Uuid::new_v4(),
                name: name.to_owned(),
                account_type: kind.to_owned(),
                currency,
                balance: Decimal::ZERO,
                created_at: now(),
            };
            self.accounts.lock().unwrap().push(account.clone());
            account.id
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

        fn events(&self) -> Vec<FinanceEvent> {
            self.events.lock().unwrap().clone()
        }

        fn transactions(&self) -> Vec<Transaction> {
            self.transactions.lock().unwrap().clone()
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
            let _ = user_id;
            let account = Account {
                id: Uuid::new_v4(),
                name: new.name.clone(),
                account_type: new.account_type.clone(),
                currency: new.currency,
                balance: new.opening_balance,
                created_at: now(),
            };
            self.accounts.lock().unwrap().push(account.clone());
            Ok(account)
        }

        async fn list(&self, _user_id: Uuid) -> Result<Vec<Account>, FinanceError> {
            Ok(self.accounts.lock().unwrap().clone())
        }

        async fn find(
            &self,
            _user_id: Uuid,
            account_id: Uuid,
        ) -> Result<Option<Account>, FinanceError> {
            Ok(self
                .accounts
                .lock()
                .unwrap()
                .iter()
                .find(|account| account.id == account_id)
                .cloned())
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
            let _ = user_id;
            if let Some(existing) = self
                .find_by_idempotency_key(user_id, &new.idempotency_key)
                .await?
            {
                return Ok(RecordOutcome {
                    transaction: existing,
                    created: false,
                });
            }
            let account_type = self
                .accounts
                .lock()
                .unwrap()
                .iter()
                .find(|account| account.id == new.account_id)
                .map_or_else(|| "bank".to_owned(), |account| account.account_type.clone());
            let transaction = Transaction {
                id: Uuid::new_v4(),
                account_id: new.account_id,
                account_type,
                direction: new.direction,
                amount: new.amount,
                currency: new.currency,
                egp_equivalent: new.egp_equivalent,
                intent_bucket: new.intent_bucket,
                merchant: new.merchant.clone(),
                counterparty: new.counterparty.clone(),
                raw_source: new.raw_source.clone(),
                triage_status: new.triage_status,
                impulse_flag: new.impulse_flag,
                transfer_pair_id: None,
                created_at: occurred_at,
            };
            self.transactions.lock().unwrap().push(transaction.clone());
            self.keys
                .lock()
                .unwrap()
                .insert(new.idempotency_key.clone(), transaction.id);
            if let Some(account) = self
                .accounts
                .lock()
                .unwrap()
                .iter_mut()
                .find(|account| account.id == new.account_id)
            {
                account.balance += new.direction.signed_delta(new.balance_amount);
            }
            Ok(RecordOutcome {
                transaction,
                created: true,
            })
        }

        async fn find_by_idempotency_key(
            &self,
            _user_id: Uuid,
            idempotency_key: &str,
        ) -> Result<Option<Transaction>, FinanceError> {
            let ids = self.keys.lock().unwrap().clone();
            let Some(id) = ids.get(idempotency_key) else {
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

        async fn list(
            &self,
            _user_id: Uuid,
            _limit: i64,
        ) -> Result<Vec<Transaction>, FinanceError> {
            Ok(self.transactions.lock().unwrap().clone())
        }

        async fn find_transfer_candidate(
            &self,
            _user_id: Uuid,
            account_id: Uuid,
            direction: Direction,
            amount: Decimal,
            since: DateTime<Utc>,
        ) -> Result<Option<Transaction>, FinanceError> {
            Ok(self
                .transactions
                .lock()
                .unwrap()
                .iter()
                .rfind(|transaction| {
                    transaction.account_id != account_id
                        && transaction.direction == direction
                        && transaction.amount == amount
                        && transaction.created_at >= since
                        && transaction.transfer_pair_id.is_none()
                })
                .cloned())
        }

        async fn link_pair(
            &self,
            _user_id: Uuid,
            first: Uuid,
            second: Uuid,
        ) -> Result<(), FinanceError> {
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
            _user_id: Uuid,
            merchant: &str,
            amount: Decimal,
            currency: Currency,
            since: DateTime<Utc>,
            exclude: Uuid,
        ) -> Result<i64, FinanceError> {
            let count = self
                .transactions
                .lock()
                .unwrap()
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
            _user_id: Uuid,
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
            self.schedules.lock().unwrap().push(schedule.clone());
            Ok(schedule)
        }

        async fn list(&self, _user_id: Uuid) -> Result<Vec<RecurringSchedule>, FinanceError> {
            Ok(self.schedules.lock().unwrap().clone())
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
        FinanceService::new(fake.clone(), fake.clone(), fake.clone(), fake.clone())
    }

    fn user() -> Uuid {
        Uuid::parse_str("11111111-1111-1111-1111-111111111111").unwrap()
    }

    fn capture_sms(text: &str) -> CaptureCommand {
        CaptureCommand {
            input: CaptureInput::Sms(text.to_owned()),
            account_id: None,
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
            input: CaptureInput::Structured(StructuredCapture {
                direction: Direction::Debit,
                amount: decimal("10.00"),
                currency: Currency::Usd,
                merchant: Some("SHOP".to_owned()),
                counterparty: None,
                intent_bucket: Some(IntentBucket::LifestyleWant),
            }),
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
            input: CaptureInput::Structured(StructuredCapture {
                direction: Direction::Debit,
                amount: decimal("10.00"),
                currency: Currency::Usd,
                merchant: Some("OPENCODE.AI".to_owned()),
                counterparty: None,
                intent_bucket: Some(IntentBucket::BusinessInvestment),
            }),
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
                account_type: "bank".to_owned(),
                direction: Direction::Debit,
                amount: decimal("10.00"),
                currency: Currency::Egp,
                egp_equivalent: None,
                intent_bucket: None,
                merchant: Some(format!("m{index}")),
                counterparty: None,
                raw_source: None,
                triage_status: triage,
                impulse_flag: false,
                transfer_pair_id: None,
                created_at: now(),
            });
        }
        assert_eq!(svc.pending_triage_count(uid).await.unwrap(), 2);
    }
}
