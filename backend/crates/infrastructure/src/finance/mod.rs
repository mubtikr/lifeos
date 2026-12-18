//! SQLx finance adapters implementing the application ports (Doc 06 §2.2).

pub mod account_repo;
pub mod budget_repo;
pub mod category_repo;
pub mod event_publisher;
pub mod recurring_repo;
pub mod shortcut_event_repo;
pub mod transaction_repo;

pub use account_repo::PgAccountRepository;
pub use budget_repo::PgBudgetRepository;
pub use category_repo::PgCategoryRepository;
pub use event_publisher::TracingFinanceEventPublisher;
pub use recurring_repo::PgRecurringScheduleRepository;
pub use shortcut_event_repo::PgShortcutEventRepository;
pub use transaction_repo::PgTransactionRepository;

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::{path::PathBuf, time::Duration};

    use chrono::{NaiveDate, Utc};
    use lifeos_application::finance::ports::{
        AccountRepository, NewAccount, NewRecurringSchedule, NewTransaction,
        RecurringScheduleRepository, TransactionRepository, TriageStatus,
    };
    use lifeos_domain::finance::ledger::Direction;
    use lifeos_domain::finance::money::Currency;
    use lifeos_domain::finance::recurring::Cadence;
    use rust_decimal::Decimal;
    use sqlx::{postgres::PgPoolOptions, PgPool};
    use testcontainers::{
        core::{IntoContainerPort, WaitFor},
        runners::AsyncRunner,
        ContainerAsync, GenericImage, ImageExt,
    };
    use uuid::Uuid;

    use super::{PgAccountRepository, PgRecurringScheduleRepository, PgTransactionRepository};

    fn decimal(value: &str) -> Decimal {
        value.parse().unwrap()
    }

    async fn start_pg() -> (ContainerAsync<GenericImage>, PgPool) {
        let container = GenericImage::new("timescale/timescaledb-ha", "pg16")
            .with_exposed_port(5432_u16.tcp())
            .with_wait_for(WaitFor::seconds(8))
            .with_env_var("POSTGRES_USER", "lifeos")
            .with_env_var("POSTGRES_PASSWORD", "lifeos")
            .with_env_var("POSTGRES_DB", "lifeos")
            .start()
            .await
            .unwrap();
        let port = container.get_host_port_ipv4(5432).await.unwrap();
        let url = format!("postgres://lifeos:lifeos@127.0.0.1:{port}/lifeos");
        let pool = loop {
            match PgPoolOptions::new().max_connections(2).connect(&url).await {
                Ok(pool) => break pool,
                Err(_) => tokio::time::sleep(Duration::from_millis(500)).await,
            }
        };
        let mut files: Vec<PathBuf> =
            std::fs::read_dir(PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations"))
                .unwrap()
                .filter_map(|entry| entry.ok().map(|entry| entry.path()))
                .filter(|path| path.to_string_lossy().ends_with(".up.sql"))
                .collect();
        files.sort();
        for path in files {
            sqlx::raw_sql(sqlx::AssertSqlSafe(std::fs::read_to_string(&path).unwrap()))
                .execute(&pool)
                .await
                .unwrap();
        }
        (container, pool)
    }

    async fn seed_user(pool: &PgPool, user_id: Uuid) {
        sqlx::query(
            "INSERT INTO users (id, email, password_hash_argon2id) VALUES ($1, $2, 'hash')",
        )
        .bind(user_id)
        .bind(format!("{user_id}@lifeos.local"))
        .execute(pool)
        .await
        .unwrap();
    }

    fn new_transaction(
        account_id: Uuid,
        direction: Direction,
        amount: &str,
        key: &str,
        merchant: Option<&str>,
    ) -> NewTransaction {
        NewTransaction {
            account_id,
            direction,
            amount: decimal(amount),
            currency: Currency::Egp,
            balance_amount: decimal(amount),
            egp_equivalent: None,
            intent_bucket: None,
            merchant: merchant.map(str::to_owned),
            counterparty: None,
            primary_category_id: None,
            note: None,
            raw_source: None,
            source: "capture".to_owned(),
            triage_status: TriageStatus::Auto,
            impulse_flag: false,
            idempotency_key: key.to_owned(),
        }
    }

    #[tokio::test]
    async fn idempotent_record_is_exact_and_tenanted() {
        let (_container, pool) = start_pg().await;
        let user_a = Uuid::new_v4();
        let user_b = Uuid::new_v4();
        seed_user(&pool, user_a).await;
        seed_user(&pool, user_b).await;
        let accounts = PgAccountRepository::new(pool.clone());
        let account = accounts
            .create(
                user_a,
                &NewAccount {
                    name: "Bank".to_owned(),
                    account_type: "bank".to_owned(),
                    currency: Currency::Egp,
                    opening_balance: Decimal::ZERO,
                },
            )
            .await
            .unwrap();

        let transactions = PgTransactionRepository::new(pool.clone());
        let now = Utc::now();
        let first = transactions
            .record(
                user_a,
                &new_transaction(account.id, Direction::Debit, "0.10", "k1", None),
                now,
            )
            .await
            .unwrap();
        assert!(first.created);
        let replay = transactions
            .record(
                user_a,
                &new_transaction(account.id, Direction::Debit, "0.10", "k1", None),
                now,
            )
            .await
            .unwrap();
        assert!(!replay.created, "same key replays");
        assert_eq!(replay.transaction.id, first.transaction.id);

        transactions
            .record(
                user_a,
                &new_transaction(account.id, Direction::Debit, "0.20", "k2", None),
                now,
            )
            .await
            .unwrap();
        // 0.1 + 0.2 must be exactly 0.3 at NUMERIC(18,4).
        let balance: String =
            sqlx::query_scalar("SELECT balance::text FROM accounts WHERE id = $1")
                .bind(account.id)
                .fetch_one(&pool)
                .await
                .unwrap();
        assert_eq!(balance, "-0.3000");

        // Tenancy: user B sees nothing of user A's ledger.
        let other_ledger = transactions.list(user_b, 100).await.unwrap();
        assert!(
            other_ledger.is_empty(),
            "user B sees nothing: {other_ledger:?}"
        );
        assert!(transactions
            .find_by_idempotency_key(user_b, "k1")
            .await
            .unwrap()
            .is_none());
    }

    #[tokio::test]
    #[allow(clippy::too_many_lines)]
    async fn pairs_link_atomically_and_mark_internal_transfer() {
        let (_container, pool) = start_pg().await;
        let user = Uuid::new_v4();
        seed_user(&pool, user).await;
        let accounts = PgAccountRepository::new(pool.clone());
        let bank = accounts
            .create(
                user,
                &NewAccount {
                    name: "Bank".to_owned(),
                    account_type: "bank".to_owned(),
                    currency: Currency::Egp,
                    opening_balance: Decimal::ZERO,
                },
            )
            .await
            .unwrap();
        let wallet = accounts
            .create(
                user,
                &NewAccount {
                    name: "Vodafone Cash".to_owned(),
                    account_type: "wallet".to_owned(),
                    currency: Currency::Egp,
                    opening_balance: Decimal::ZERO,
                },
            )
            .await
            .unwrap();

        let transactions = PgTransactionRepository::new(pool.clone());
        let now = Utc::now();
        let debit = transactions
            .record(
                user,
                &new_transaction(
                    bank.id,
                    Direction::Debit,
                    "2000.00",
                    "p1",
                    Some("Vodafone Cash"),
                ),
                now,
            )
            .await
            .unwrap();
        let credit = transactions
            .record(
                user,
                &new_transaction(
                    wallet.id,
                    Direction::Credit,
                    "2000.00",
                    "p2",
                    Some("Vodafone Cash"),
                ),
                now,
            )
            .await
            .unwrap();

        let candidate = transactions
            .find_transfer_candidate(
                user,
                wallet.id,
                Direction::Debit,
                decimal("2000.00"),
                now - chrono::Duration::minutes(10),
            )
            .await
            .unwrap()
            .expect("bank debit is a candidate");
        assert_eq!(candidate.id, debit.transaction.id);
        assert_eq!(candidate.account_type, "bank");

        transactions
            .link_pair(user, debit.transaction.id, credit.transaction.id)
            .await
            .unwrap();
        let rows = transactions.list(user, 10).await.unwrap();
        assert_eq!(rows.len(), 2);
        assert!(rows.iter().all(|row| row.transfer_pair_id.is_some()));
        assert!(rows.iter().all(|row| {
            row.intent_bucket
                == Some(lifeos_domain::finance::intent::IntentBucket::InternalTransfer)
        }));

        // The direct leg is no longer a candidate for a second pairing.
        assert!(transactions
            .find_transfer_candidate(
                user,
                wallet.id,
                Direction::Debit,
                decimal("2000.00"),
                now - chrono::Duration::minutes(10),
            )
            .await
            .unwrap()
            .is_none());

        let repeated = transactions
            .count_similar(
                user,
                "Vodafone Cash",
                decimal("2000.00"),
                Currency::Egp,
                now - chrono::Duration::days(31),
                credit.transaction.id,
            )
            .await
            .unwrap();
        assert_eq!(repeated, 1);
    }

    #[tokio::test]
    async fn recurring_schedules_roundtrip_and_are_tenanted() {
        let (_container, pool) = start_pg().await;
        let user = Uuid::new_v4();
        let other = Uuid::new_v4();
        seed_user(&pool, user).await;
        seed_user(&pool, other).await;
        let repository = PgRecurringScheduleRepository::new(pool.clone());
        let schedule = repository
            .create(
                user,
                &NewRecurringSchedule {
                    direction: "bill".to_owned(),
                    title: "Rent".to_owned(),
                    amount: decimal("8000.00"),
                    currency: Currency::Egp,
                    account_id: None,
                    cadence: Cadence::Monthly,
                    anchor_date: NaiveDate::from_ymd_opt(2026, 12, 14).unwrap(),
                    next_due_date: NaiveDate::from_ymd_opt(2026, 12, 14).unwrap(),
                    alert_lead_hours: 72,
                },
            )
            .await
            .unwrap();
        assert_eq!(schedule.amount, decimal("8000.00"));
        assert_eq!(repository.list(user).await.unwrap().len(), 1);
        assert!(repository.list(other).await.unwrap().is_empty(), "tenancy");
    }
}
