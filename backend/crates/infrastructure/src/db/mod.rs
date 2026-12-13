//! Unified Context Graph schema inventory helpers (Doc 07 §2, Doc 04 §6).
//!
//! The migration set itself lives in `backend/migrations/` as standard
//! reversible SQLx migrations (`<version>_<name>.up.sql` / `.down.sql`), applied
//! with `sqlx migrate run`. This module carries the schema-inventory query the
//! readiness probe uses (TASK-003) and the schema proof tests (TASK-002).

#![forbid(unsafe_code)]

use sqlx::PgPool;

/// Public table names, excluding SQLx's own `_sqlx_migrations` bookkeeping table.
pub async fn public_table_names(pool: &PgPool) -> sqlx::Result<Vec<String>> {
    let rows: Vec<(String,)> = sqlx::query_as(
        "SELECT table_name::text FROM information_schema.tables \
         WHERE table_schema = 'public' AND table_name <> '_sqlx_migrations' ORDER BY table_name",
    )
    .fetch_all(pool)
    .await?;
    Ok(rows.into_iter().map(|(name,)| name).collect())
}

#[cfg(test)]
mod schema_tests;
