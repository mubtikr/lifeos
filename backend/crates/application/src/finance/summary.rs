//! Ledger summaries (Doc 03 §4.4): Debt/IOU isolation and zero net spend for
//! paired internal transfers.

use lifeos_domain::finance::intent::IntentBucket;
use lifeos_domain::finance::money::Currency;
use rust_decimal::Decimal;

use super::ports::Transaction;

/// Net spend in one currency.
///
/// Internal transfers (`internal_transfer`) and loans/IOUs
/// (`debt_reimbursable`) are excluded — Doc 03 §4.4-7/8 and Doc 07 §4.1-22.
/// Rows without a bucket count as spend (conservative until triage confirms).
#[must_use]
pub fn net_spend(transactions: &[Transaction], currency: Currency) -> Decimal {
    transactions
        .iter()
        .filter(|transaction| transaction.currency == currency)
        .filter(|transaction| {
            transaction
                .intent_bucket
                .is_none_or(IntentBucket::is_net_spend)
        })
        .fold(Decimal::ZERO, |total, transaction| {
            total + transaction.direction.signed_delta(transaction.amount)
        })
}

/// Exact balance per currency for the summary.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CurrencyBalance {
    /// ISO currency.
    pub currency: Currency,
    /// Sum of all account balances in that currency.
    pub balance: Decimal,
}

/// Reference-month income/expense/net totals.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MonthSummary {
    /// Credits in the reference month.
    pub income: Decimal,
    /// Debits in the reference month (positive magnitude).
    pub expense: Decimal,
    /// `income - expense`.
    pub net: Decimal,
}

/// One intent bucket's outflow inside the reference month.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BucketTotal {
    /// Spending bucket.
    pub bucket: IntentBucket,
    /// Net outflow in the requested currency.
    pub total: Decimal,
    /// Share of bucket outflow in basis points (`0..=10000`).
    pub share_bps: i64,
}

/// Runway calculation over liquid reserves and trailing overhead.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RunwaySummary {
    /// Runway in tenths of a month (`30` = 3.0 months); `0` when no overhead.
    pub months_tenths: i64,
    /// Sum of liquid account balances (cash/bank/wallet) in the currency.
    pub liquid_reserves: Decimal,
    /// Average monthly expense over the window.
    pub monthly_overhead: Decimal,
    /// Number of months in the trailing window.
    pub window_months: u32,
    /// False when the window has zero expense (runway is undefined).
    pub has_overhead: bool,
}

/// `GET /api/v1/finance/summary` aggregate body.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FinanceSummary {
    /// Requested currency.
    pub currency: Currency,
    /// Total balance in the requested currency.
    pub total_balance: Decimal,
    /// Per-currency balances across every account (multi-currency isolation).
    pub balances_by_currency: Vec<CurrencyBalance>,
    /// Reference month totals.
    pub month: MonthSummary,
    /// Outflow per spending bucket in the reference month.
    pub bucket_totals: Vec<BucketTotal>,
    /// Trailing runway estimate.
    pub runway: RunwaySummary,
    /// Count of transactions awaiting triage confirmation.
    pub pending_triage_count: i64,
    /// Count of active recurring schedules due through the month end.
    pub bills_due_count: i64,
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::str::FromStr;

    use chrono::Utc;
    use lifeos_domain::finance::ledger::Direction;
    use uuid::Uuid;

    use super::*;
    use crate::finance::ports::TriageStatus;

    fn transaction(
        direction: Direction,
        amount: &str,
        intent: Option<IntentBucket>,
    ) -> Transaction {
        let amount = Decimal::from_str(amount).unwrap();
        Transaction {
            id: Uuid::new_v4(),
            account_id: Uuid::new_v4(),
            account_name: "Main".to_owned(),
            account_type: "bank".to_owned(),
            direction,
            amount,
            currency: Currency::Egp,
            balance_amount: amount,
            egp_equivalent: None,
            intent_bucket: intent,
            merchant: None,
            counterparty: None,
            primary_category_id: None,
            note: None,
            raw_source: None,
            source: "capture".to_owned(),
            triage_status: TriageStatus::Auto,
            impulse_flag: false,
            transfer_pair_id: None,
            created_at: Utc::now(),
            updated_at: Utc::now(),
        }
    }

    #[test]
    fn excludes_internal_transfers_and_debt_from_net_spend() {
        let rows = vec![
            transaction(
                Direction::Debit,
                "450.00",
                Some(IntentBucket::LifestyleWant),
            ),
            transaction(Direction::Credit, "25000.00", None), // salary counts
            transaction(
                Direction::Debit,
                "2000.00",
                Some(IntentBucket::InternalTransfer),
            ),
            transaction(
                Direction::Credit,
                "2000.00",
                Some(IntentBucket::InternalTransfer),
            ),
            transaction(
                Direction::Debit,
                "5000.00",
                Some(IntentBucket::DebtReimbursable),
            ),
        ];
        // -450 + 25000 = 24550; transfers and the IOU are isolated.
        assert_eq!(
            net_spend(&rows, Currency::Egp),
            Decimal::from_str("24550.00").unwrap()
        );
    }

    #[test]
    fn ignores_other_currencies() {
        let mut usd = transaction(Direction::Debit, "10.00", None);
        usd.currency = Currency::Usd;
        assert_eq!(net_spend(&[usd], Currency::Egp), Decimal::ZERO);
    }
}
