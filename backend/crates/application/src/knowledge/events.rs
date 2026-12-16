//! Domain events published by Module 5 (Doc 07 §3.3 event names).

use chrono::NaiveDate;
use lifeos_domain::finance::money::Currency;
use rust_decimal::Decimal;

/// Events the knowledge module emits through its publisher port.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum KnowledgeEvent {
    /// `subscription.unused_warning`: a subscription renews within 5 days with
    /// near-zero 30-day usage (Doc 03 §5.2-15, AC 2).
    SubscriptionUnusedWarning {
        /// Subscription provider name.
        provider: String,
        /// Next renewal date that triggered the warning.
        renewal_date: NaiveDate,
        /// Per-cycle cost.
        cost: Decimal,
        /// Cost currency.
        currency: Currency,
        /// Exact per-year savings if cancelled (`cost × renewals/year`).
        annual_savings: Decimal,
    },
    /// `subscription.catalog_indexed`: the research job indexed included
    /// courses for one active subscription (Doc 03 §5.2-7).
    SubscriptionCatalogIndexed {
        /// Subscription provider name.
        provider: String,
        /// Number of catalog items indexed by this run.
        indexed_items: usize,
    },
}
