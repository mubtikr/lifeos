//! Read-only Module 4 Finance source for the Zakat Lunar Hawl Calculator
//! (TASK-401, Doc 03 §4.3-10 / §4.5-12, Doc 06 §2.3-4).
//!
//! Reads exact `NUMERIC(18,4)` columns into `rust_decimal::Decimal`:
//! * liquid cash = the sum of EGP `accounts.balance` rows for the user (the
//!   calculator's nisab and due amounts are EGP-denominated, so foreign
//!   currency accounts are excluded rather than mis-summed across currencies);
//! * semi-liquid = the sum of `assets.market_value_median` for
//!   `liquid_cash` / `semi_liquid` liquidity tiers (Doc 03 §4.5-12).

use async_trait::async_trait;
use lifeos_application::spiritual_relations::ports::ZakatSourcePort;
use lifeos_application::spiritual_relations::SpiritualError;
use lifeos_domain::spiritual_relations::{ZakatableAssets, ZAKATABLE_LIQUIDITY_TIERS};
use rust_decimal::Decimal;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed zakatable-assets reader, tenanted on `user_id`.
pub struct PgZakatSourceRepository {
    pool: PgPool,
}

impl PgZakatSourceRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl ZakatSourcePort for PgZakatSourceRepository {
    async fn zakatable_assets(&self, user_id: Uuid) -> Result<ZakatableAssets, SpiritualError> {
        let liquid_cash: Decimal = sqlx::query_scalar(
            "SELECT COALESCE(SUM(balance), 0::numeric) FROM accounts \
             WHERE user_id = $1::uuid AND currency = 'EGP'",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        let tiers: Vec<String> = ZAKATABLE_LIQUIDITY_TIERS
            .iter()
            .map(|tier| (*tier).to_owned())
            .collect();
        let semi_liquid: Decimal = sqlx::query_scalar(
            "SELECT COALESCE(SUM(market_value_median), 0::numeric) FROM assets \
             WHERE user_id = $1::uuid AND liquidity_tier = ANY($2::text[])",
        )
        .bind(user_id)
        .bind(&tiers)
        .fetch_one(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        Ok(ZakatableAssets::new(liquid_cash, semi_liquid))
    }
}
