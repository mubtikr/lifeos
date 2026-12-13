//! Ledger summaries (Doc 03 §4.4): Debt/IOU isolation and zero net spend for
//! paired internal transfers.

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
                .is_none_or(lifeos_domain::finance::intent::IntentBucket::is_net_spend)
        })
        .fold(Decimal::ZERO, |total, transaction| {
            total + transaction.direction.signed_delta(transaction.amount)
        })
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::str::FromStr;

    use chrono::Utc;
    use lifeos_domain::finance::intent::IntentBucket;
    use lifeos_domain::finance::ledger::Direction;
    use uuid::Uuid;

    use super::*;
    use crate::finance::ports::TriageStatus;

    fn transaction(
        direction: Direction,
        amount: &str,
        intent: Option<IntentBucket>,
    ) -> Transaction {
        Transaction {
            id: Uuid::new_v4(),
            account_id: Uuid::new_v4(),
            account_type: "bank".to_owned(),
            direction,
            amount: Decimal::from_str(amount).unwrap(),
            currency: Currency::Egp,
            egp_equivalent: None,
            intent_bucket: intent,
            merchant: None,
            counterparty: None,
            raw_source: None,
            triage_status: TriageStatus::Auto,
            impulse_flag: false,
            transfer_pair_id: None,
            created_at: Utc::now(),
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
