//! Internal transfer deduplication (Doc 03 §4.4-7, Doc 07 §4.1 fixture 22).
//!
//! A bank debit is paired with a wallet/InstaPay credit of the same exact
//! amount inside a 10-minute window, so the pair carries zero net spend impact.

use chrono::{DateTime, Utc};
use rust_decimal::Decimal;

use super::ledger::Direction;
use super::money::Currency;

/// Pairing window in minutes (task Full Implementation Context item 2).
pub const PAIR_WINDOW_MINUTES: i64 = 10;

/// One leg of a potential internal liquidity routing.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TransferLeg {
    /// Transaction id (string form; the domain owns no UUID type).
    pub transaction_id: String,
    /// Account id (string form).
    pub account_id: String,
    /// Direction of the movement.
    pub direction: Direction,
    /// Exact amount.
    pub amount: Decimal,
    /// Denomination.
    pub currency: Currency,
    /// When the bank/wallet reported it.
    pub occurred_at: DateTime<Utc>,
    /// True when the account is a mobile wallet (Vodafone Cash).
    pub is_wallet: bool,
    /// True when the leg arrived through InstaPay.
    pub is_instapay: bool,
}

/// A validated internal transfer pair.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TransferPair {
    /// The transaction that was captured first.
    pub first_transaction_id: String,
    /// The transaction that completed the pair.
    pub second_transaction_id: String,
    /// Exact shared amount.
    pub amount: Decimal,
    /// Shared denomination.
    pub currency: Currency,
}

/// Attempts to pair an incoming leg with an earlier candidate.
///
/// Doc 03 §4.4-7: only wallet / InstaPay routing qualifies, so two unrelated
/// equal-value payments do not collapse into a synthetic transfer.
#[must_use]
pub fn try_pair(candidate: &TransferLeg, incoming: &TransferLeg) -> Option<TransferPair> {
    if candidate.account_id == incoming.account_id {
        return None;
    }
    if candidate.direction == incoming.direction {
        return None;
    }
    if candidate.currency != incoming.currency || candidate.amount != incoming.amount {
        return None;
    }
    if !candidate.is_wallet
        && !candidate.is_instapay
        && !incoming.is_wallet
        && !incoming.is_instapay
    {
        return None;
    }
    let elapsed = candidate.occurred_at - incoming.occurred_at;
    if elapsed.num_minutes().abs() > PAIR_WINDOW_MINUTES {
        return None;
    }

    let (first, second) = if candidate.occurred_at <= incoming.occurred_at {
        (candidate, incoming)
    } else {
        (incoming, candidate)
    };
    Some(TransferPair {
        first_transaction_id: first.transaction_id.clone(),
        second_transaction_id: second.transaction_id.clone(),
        amount: candidate.amount,
        currency: candidate.currency,
    })
}

/// Zero net spend impact: the two legs are equal by construction, so their
/// exact amounts cancel (Doc 07 §4.1-22).
#[must_use]
pub fn net_spend_impact(_pair: &TransferPair) -> Decimal {
    Decimal::ZERO
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::str::FromStr;

    use chrono::TimeZone;

    use super::*;

    fn at(minute: u32) -> DateTime<Utc> {
        Utc.with_ymd_and_hms(2026, 12, 12, 14, minute, 0).unwrap()
    }

    fn leg(
        id: &str,
        account: &str,
        direction: Direction,
        amount: &str,
        minute: u32,
        wallet: bool,
    ) -> TransferLeg {
        TransferLeg {
            transaction_id: id.to_owned(),
            account_id: account.to_owned(),
            direction,
            amount: Decimal::from_str(amount).unwrap(),
            currency: Currency::Egp,
            occurred_at: at(minute),
            is_wallet: wallet,
            is_instapay: false,
        }
    }

    // Doc 07 §4.1 fixture 22: Bank Debit 2,000 + Vodafone Credit 2,000 within 10m.
    #[test]
    fn fixture_10_internal_self_transfer_pair_dedups() {
        let bank_debit = leg(
            "tx-bank",
            "account-bank",
            Direction::Debit,
            "2000.00",
            5,
            false,
        );
        let wallet_credit = leg(
            "tx-wallet",
            "account-wallet",
            Direction::Credit,
            "2000.00",
            12,
            true,
        );
        let pair = try_pair(&bank_debit, &wallet_credit).unwrap();
        assert_eq!(pair.first_transaction_id, "tx-bank");
        assert_eq!(pair.second_transaction_id, "tx-wallet");
        assert_eq!(pair.amount, Decimal::from_str("2000.00").unwrap());
        assert!(net_spend_impact(&pair).is_zero(), "0 net spending impact");
    }

    #[test]
    fn refuses_pairs_outside_the_ten_minute_window() {
        let bank_debit = leg(
            "tx-bank",
            "account-bank",
            Direction::Debit,
            "2000.00",
            0,
            false,
        );
        let late_credit = leg(
            "tx-wallet",
            "account-wallet",
            Direction::Credit,
            "2000.00",
            11,
            true,
        );
        assert!(try_pair(&bank_debit, &late_credit).is_none());
        let boundary_credit = leg(
            "tx-wallet",
            "account-wallet",
            Direction::Credit,
            "2000.00",
            10,
            true,
        );
        assert!(try_pair(&bank_debit, &boundary_credit).is_some());
    }

    #[test]
    fn refuses_mismatched_amounts_same_account_and_non_wallet_pairs() {
        let bank_debit = leg(
            "tx-bank",
            "account-bank",
            Direction::Debit,
            "2000.00",
            0,
            false,
        );
        let different_amount = leg(
            "tx-wallet",
            "account-wallet",
            Direction::Credit,
            "1999.99",
            2,
            true,
        );
        assert!(try_pair(&bank_debit, &different_amount).is_none());

        let same_account = leg(
            "tx-card",
            "account-bank",
            Direction::Credit,
            "2000.00",
            2,
            false,
        );
        assert!(try_pair(&bank_debit, &same_account).is_none());

        let non_wallet = leg(
            "tx-other",
            "account-other",
            Direction::Credit,
            "2000.00",
            2,
            false,
        );
        assert!(try_pair(&bank_debit, &non_wallet).is_none());
    }
}
