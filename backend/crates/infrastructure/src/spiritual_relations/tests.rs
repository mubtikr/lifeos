//! Testcontainers integration tests for the spiritual_relations adapters
//! (TASK-401): idempotent prayer logs, relationship/interaction tenancy,
//! exact-decimal zakat assets and the Floor Guard scan.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{
    path::PathBuf,
    sync::{Arc, Mutex},
    time::Duration,
};

use async_trait::async_trait;
use chrono::{DateTime, Duration as ChronoDuration, NaiveDate, TimeZone, Utc};
use lifeos_application::spiritual_relations::ports::{
    NewInteraction, NewPrayerLog, NewRelationshipRecord, NoteCipher, PrayerLogRepository,
    RelationshipInteractionRepository, RelationshipRepository, SleepSamplePort,
    SpiritualRelationsEvent, SpiritualRelationsEventPublisher, UpdateRelationshipRecord,
    ZakatSourcePort,
};
use lifeos_application::spiritual_relations::{
    NewRelationshipInput, SpiritualError, SpiritualRelationsService,
};
use lifeos_domain::spiritual_relations::{
    FloorStatus, InteractionType, PrayerLogStatus, PrayerName, Ring, ZakatableAssets,
};
use rust_decimal::Decimal;
use sqlx::{postgres::PgPoolOptions, PgPool};
use std::str::FromStr;
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use uuid::Uuid;

use super::{
    AesGcmNoteCipher, PgPrayerLogRepository, PgRelationshipInteractionRepository,
    PgRelationshipRepository, PgSleepSampleRepository, PgZakatSourceRepository,
    TracingSpiritualRelationsEventPublisher,
};

fn migrations_dir() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations")
}

async fn start_pg() -> (ContainerAsync<GenericImage>, PgPool) {
    let container = GenericImage::new("timescale/timescaledb-ha", "pg16")
        .with_exposed_port(5432_u16.tcp())
        .with_wait_for(WaitFor::seconds(8))
        .with_env_var("POSTGRES_USER", "lifeos")
        .with_env_var("POSTGRES_PASSWORD", "lifeos")
        .with_env_var("POSTGRES_DB", "lifeos")
        .with_cmd(vec![
            "postgres",
            "-c",
            "shared_preload_libraries=timescaledb,pg_stat_statements,vector",
        ])
        .start()
        .await
        .unwrap();
    let port = container.get_host_port_ipv4(5432).await.unwrap();
    let url = format!("postgres://lifeos:lifeos@127.0.0.1:{port}/lifeos");
    let pool = loop {
        match PgPoolOptions::new().max_connections(5).connect(&url).await {
            Ok(pool) => break pool,
            Err(_) => tokio::time::sleep(Duration::from_millis(300)).await,
        }
    };
    let mut files: Vec<PathBuf> = std::fs::read_dir(migrations_dir())
        .unwrap()
        .filter_map(|entry| entry.ok().map(|entry| entry.path()))
        .filter(|path| path.to_string_lossy().ends_with(".up.sql"))
        .collect();
    files.sort();
    for path in files {
        let sql = std::fs::read_to_string(&path).unwrap();
        sqlx::raw_sql(sqlx::AssertSqlSafe(sql))
            .execute(&pool)
            .await
            .unwrap();
    }
    (container, pool)
}

async fn insert_user(pool: &PgPool, email: &str) -> Uuid {
    sqlx::query_scalar::<_, Uuid>(
        "INSERT INTO users (email, password_hash_argon2id, timezone) \
         VALUES ($1, 'hash', 'UTC') RETURNING id",
    )
    .bind(email)
    .fetch_one(pool)
    .await
    .unwrap()
}

fn day(year: i32, month: u32, day_value: u32) -> NaiveDate {
    NaiveDate::from_ymd_opt(year, month, day_value).unwrap()
}

fn instant(year: i32, month: u32, day_value: u32, hour: u32, minute: u32) -> DateTime<Utc> {
    Utc.with_ymd_and_hms(year, month, day_value, hour, minute, 0)
        .single()
        .unwrap()
}

fn dec(raw: &str) -> Decimal {
    Decimal::from_str(raw).unwrap()
}

#[tokio::test]
async fn prayer_log_repo_is_idempotent_and_tenant_isolated() {
    let (_container, pool) = start_pg().await;
    let repo = PgPrayerLogRepository::new(pool.clone());
    let user = insert_user(&pool, "prayer-owner@example.com").await;
    let other = insert_user(&pool, "prayer-other@example.com").await;
    let new = NewPrayerLog {
        date: day(2026, 12, 16),
        prayer_name: PrayerName::Fajr,
        status: PrayerLogStatus::Congregation,
        client_event_id: "evt-1".to_owned(),
    };
    let first = repo.insert(user, &new).await.unwrap();
    assert!(first.persisted);
    let replay = repo.insert(user, &new).await.unwrap();
    assert!(!replay.persisted);
    assert_eq!(replay.log.id, first.log.id);
    assert_eq!(replay.log.status, PrayerLogStatus::Congregation);

    // Same client_event_id under another user is a distinct row.
    let other_row = repo.insert(other, &new).await.unwrap();
    assert!(other_row.persisted);
    assert_ne!(other_row.log.id, first.log.id);

    let owner_range = repo
        .range(user, day(2026, 12, 1), day(2026, 12, 31))
        .await
        .unwrap();
    assert_eq!(owner_range.len(), 1);
    assert_eq!(owner_range[0].date, day(2026, 12, 16));
    let other_range = repo
        .range(other, day(2026, 12, 1), day(2026, 12, 31))
        .await
        .unwrap();
    assert_eq!(other_range.len(), 1);
    assert_eq!(
        repo.range(user, day(2026, 12, 17), day(2026, 12, 31))
            .await
            .unwrap()
            .len(),
        0
    );
}

#[tokio::test]
async fn relationship_and_interaction_repos_round_trip_and_enforce_tenancy() {
    let (_container, pool) = start_pg().await;
    let relationships = PgRelationshipRepository::new(pool.clone());
    let interactions = PgRelationshipInteractionRepository::new(pool.clone());
    let cipher = AesGcmNoteCipher::new([3u8; 32]);
    let user = insert_user(&pool, "rel-owner@example.com").await;
    let other = insert_user(&pool, "rel-other@example.com").await;

    let blob = cipher.encrypt("loves tea visits").unwrap();
    let created = relationships
        .create(
            user,
            &NewRelationshipRecord {
                name: "Uncle Tarek".to_owned(),
                ring: Ring::CloseKin,
                cadence_days: Some(7),
                notes_encrypted: Some(blob.clone()),
                communication_style: Some("Phone".to_owned()),
            },
        )
        .await
        .unwrap();
    assert_eq!(created.ring, Ring::CloseKin);
    assert_eq!(created.notes_encrypted.as_ref(), Some(&blob));
    assert_eq!(
        cipher.decrypt(&created.notes_encrypted.unwrap()).unwrap(),
        "loves tea visits"
    );

    // Tenancy: other user sees nothing and cannot mutate/delete.
    assert!(relationships.list(other).await.unwrap().is_empty());
    assert!(relationships
        .find(other, created.id)
        .await
        .unwrap()
        .is_none());
    assert!(relationships
        .update(
            other,
            created.id,
            &UpdateRelationshipRecord {
                name: Some("Hijack".to_owned()),
                ..UpdateRelationshipRecord::default()
            },
        )
        .await
        .unwrap()
        .is_none());
    assert!(!relationships.delete(other, created.id).await.unwrap());

    // Partial update: clear cadence, clear notes, change ring & style.
    let updated = relationships
        .update(
            user,
            created.id,
            &UpdateRelationshipRecord {
                name: None,
                ring: Some(Ring::Household),
                cadence_days: Some(None),
                notes_encrypted: Some(None),
                communication_style: Some(String::new()),
            },
        )
        .await
        .unwrap()
        .unwrap();
    assert_eq!(updated.ring, Ring::Household);
    assert_eq!(updated.cadence_days, None);
    assert_eq!(updated.notes_encrypted, None);
    assert_eq!(updated.communication_style, None);

    // Interactions: tenanted insert bumps last_contact_at monotonically.
    let touched = instant(2026, 12, 16, 18, 0);
    assert!(interactions
        .insert_and_touch(
            other,
            &NewInteraction {
                relationship_id: created.id,
                interaction_type: InteractionType::Call,
                occurred_at: touched,
                summary: None,
                client_event_id: None,
            },
        )
        .await
        .unwrap()
        .is_none());
    let interaction = interactions
        .insert_and_touch(
            user,
            &NewInteraction {
                relationship_id: created.id,
                interaction_type: InteractionType::Visit,
                occurred_at: touched,
                summary: Some("Coffee at his place".to_owned()),
                client_event_id: None,
            },
        )
        .await
        .unwrap()
        .unwrap();
    assert!(interaction.persisted);
    assert_eq!(
        interaction.interaction.interaction_type,
        InteractionType::Visit
    );
    let after_first = relationships.find(user, created.id).await.unwrap().unwrap();
    assert_eq!(after_first.last_contact_at, Some(touched));
    // A back-dated interaction never rewinds last_contact_at.
    interactions
        .insert_and_touch(
            user,
            &NewInteraction {
                relationship_id: created.id,
                interaction_type: InteractionType::Message,
                occurred_at: touched - ChronoDuration::days(5),
                summary: None,
                client_event_id: None,
            },
        )
        .await
        .unwrap();
    let after_backdated = relationships.find(user, created.id).await.unwrap().unwrap();
    assert_eq!(after_backdated.last_contact_at, Some(touched));
    let history = interactions.list_for(user, created.id).await.unwrap();
    assert_eq!(history.len(), 2);
    assert!(interactions
        .list_for(other, created.id)
        .await
        .unwrap()
        .is_empty());

    assert!(relationships.delete(user, created.id).await.unwrap());
    assert!(relationships
        .find(user, created.id)
        .await
        .unwrap()
        .is_none());
}

#[tokio::test]
async fn zakat_source_repo_sums_exact_decimals_with_user_filter() {
    let (_container, pool) = start_pg().await;
    let repo = PgZakatSourceRepository::new(pool.clone());
    let user = insert_user(&pool, "zakat-owner@example.com").await;
    let other = insert_user(&pool, "zakat-other@example.com").await;

    for (owner, name, currency, balance) in [
        (user, "Cash", "EGP", "350000.0000"),
        (user, "USD wallet", "USD", "999.0000"),
        (other, "Other cash", "EGP", "777000.0000"),
    ] {
        sqlx::query(
            "INSERT INTO accounts (user_id, name, account_type, currency, balance) \
             VALUES ($1, $2, 'cash', $3, $4)",
        )
        .bind(owner)
        .bind(name)
        .bind(currency)
        .bind(dec(balance))
        .execute(&pool)
        .await
        .unwrap();
    }
    for (owner, class, tier, median) in [
        (user, "gold", Some("liquid_cash"), Some("50000.2500")),
        (user, "certs", Some("semi_liquid"), Some("70000.2500")),
        (user, "car", Some("illiquid_physical"), Some("400000.0000")),
        (other, "gold", Some("liquid_cash"), Some("91000.0000")),
    ] {
        sqlx::query(
            "INSERT INTO assets (user_id, asset_class, liquidity_tier, market_value_median) \
             VALUES ($1, $2, $3, $4)",
        )
        .bind(owner)
        .bind(class)
        .bind(tier)
        .bind(median.map(dec))
        .execute(&pool)
        .await
        .unwrap();
    }

    let assets = repo.zakatable_assets(user).await.unwrap();
    // EGP accounts only (USD excluded) → 350000; liquid_cash 50000.25 + semi_liquid 70000.25.
    assert_eq!(assets.liquid_cash, dec("350000.0000"));
    assert_eq!(assets.semi_liquid, dec("120000.5000"));
    assert_eq!(assets.net_total(), dec("470000.5000"));
    let other_assets = repo.zakatable_assets(other).await.unwrap();
    assert_eq!(other_assets.liquid_cash, dec("777000.0000"));
    assert_eq!(other_assets.semi_liquid, dec("91000.0000"));
    // A user with no finance rows gets an exact zero breakdown.
    let empty = repo.zakatable_assets(Uuid::new_v4()).await.unwrap();
    assert_eq!(empty, ZakatableAssets::default());
}

#[tokio::test]
async fn sleep_sample_repo_reads_only_sleep_stages_for_the_user() {
    let (_container, pool) = start_pg().await;
    let repo = PgSleepSampleRepository::new(pool.clone());
    let user = insert_user(&pool, "sleep-owner@example.com").await;
    let other = insert_user(&pool, "sleep-other@example.com").await;
    for (owner, at, metric, key) in [
        (
            user,
            instant(2026, 12, 15, 23, 30),
            "sleep_stage_core",
            "s1",
        ),
        (user, instant(2026, 12, 16, 1, 30), "sleep_stage_deep", "s2"),
        (
            user,
            instant(2026, 12, 16, 2, 0),
            "resting_heart_rate",
            "s3",
        ),
        (other, instant(2026, 12, 16, 1, 0), "sleep_stage_core", "s4"),
    ] {
        sqlx::query(
            "INSERT INTO biometric_samples \
             (user_id, recorded_at, metric_type, value, unit, client_event_id) \
             VALUES ($1, $2, $3, 1.0, 'h', $4)",
        )
        .bind(owner)
        .bind(at)
        .bind(metric)
        .bind(key)
        .execute(&pool)
        .await
        .unwrap();
    }
    let instants = repo
        .sleep_stage_instants(
            user,
            instant(2026, 12, 15, 12, 0),
            instant(2026, 12, 16, 12, 20),
        )
        .await
        .unwrap();
    assert_eq!(instants.len(), 2);
    assert_eq!(instants[0], instant(2026, 12, 15, 23, 30));
    assert_eq!(instants[1], instant(2026, 12, 16, 1, 30));
}

#[derive(Default)]
struct RecordingPublisher {
    events: Mutex<Vec<(Uuid, SpiritualRelationsEvent)>>,
}

#[async_trait]
impl SpiritualRelationsEventPublisher for RecordingPublisher {
    async fn publish(&self, user_id: Uuid, event: SpiritualRelationsEvent) {
        self.events.lock().unwrap().push((user_id, event));
    }
}

#[tokio::test]
async fn floor_runtime_scans_and_publishes_once_for_breached_inner_tie() {
    let (_container, pool) = start_pg().await;
    let relationships = PgRelationshipRepository::new(pool.clone());
    let user = insert_user(&pool, "floor-owner@example.com").await;
    let now = instant(2026, 12, 16, 12, 0);
    let breached = relationships
        .create(
            user,
            &NewRelationshipRecord {
                name: "Uncle Tarek".to_owned(),
                ring: Ring::CloseKin,
                cadence_days: Some(7),
                notes_encrypted: None,
                communication_style: None,
            },
        )
        .await
        .unwrap();
    let interactions = PgRelationshipInteractionRepository::new(pool.clone());
    interactions
        .insert_and_touch(
            user,
            &NewInteraction {
                relationship_id: breached.id,
                interaction_type: InteractionType::Call,
                occurred_at: now - ChronoDuration::days(10),
                summary: None,
                client_event_id: None,
            },
        )
        .await
        .unwrap();
    // An unguarded tie never triggers a dip.
    let pro = relationships
        .create(
            user,
            &NewRelationshipRecord {
                name: "Client Omar".to_owned(),
                ring: Ring::ProfessionalNetwork,
                cadence_days: Some(7),
                notes_encrypted: None,
                communication_style: None,
            },
        )
        .await
        .unwrap();
    interactions
        .insert_and_touch(
            user,
            &NewInteraction {
                relationship_id: pro.id,
                interaction_type: InteractionType::Message,
                occurred_at: now - ChronoDuration::days(60),
                summary: None,
                client_event_id: None,
            },
        )
        .await
        .unwrap();

    let publisher = Arc::new(RecordingPublisher::default());
    let service = SpiritualRelationsService::new(
        Arc::new(PgPrayerLogRepository::new(pool.clone())) as _,
        Arc::new(PgRelationshipRepository::new(pool.clone())) as _,
        Arc::new(PgRelationshipInteractionRepository::new(pool.clone())) as _,
        Arc::new(AesGcmNoteCipher::new([3u8; 32])) as _,
        Arc::new(PgZakatSourceRepository::new(pool.clone())) as _,
        Arc::new(PgSleepSampleRepository::new(pool.clone())) as _,
        Arc::clone(&publisher) as Arc<dyn SpiritualRelationsEventPublisher>,
    );
    let first = service.run_daily_floor_check(now).await.unwrap();
    assert_eq!(first.guarded_checked, 1);
    assert_eq!(first.breached.len(), 1);
    assert_eq!(first.dipped.len(), 1);
    assert_eq!(first.breached[0].relationship_id, breached.id);
    assert_eq!(first.breached[0].ring, Ring::CloseKin);
    assert_eq!(first.breached[0].days_overdue, 3);
    assert_eq!(publisher.events.lock().unwrap().len(), 1);
    match &publisher.events.lock().unwrap()[0].1 {
        SpiritualRelationsEvent::RelationshipFloorDipped {
            relationship_id,
            days_overdue,
            ..
        } => {
            assert_eq!(*relationship_id, breached.id);
            assert_eq!(*days_overdue, 3);
        }
    }
    let second = service.run_daily_floor_check(now).await.unwrap();
    assert_eq!(second.dipped.len(), 0);
    assert_eq!(publisher.events.lock().unwrap().len(), 1);

    // The cadence board marks the close_kin tie breached through real repos.
    let board = service.cadence_board(user, now).await.unwrap();
    let entry = board
        .iter()
        .find(|entry| entry.relationship.id == breached.id)
        .unwrap();
    assert_eq!(entry.status, FloorStatus::Breached);
    assert_eq!(entry.days_overdue, 3);

    // Round-trip encrypted care notes through the real column.
    let updated = service
        .update_relationship(
            user,
            breached.id,
            &lifeos_application::spiritual_relations::UpdateRelationshipInput {
                notes: Some("prefers morning calls".to_owned()),
                ..Default::default()
            },
        )
        .await
        .unwrap();
    assert_eq!(updated.notes.as_deref(), Some("prefers morning calls"));
    let loaded = service.get_relationship(user, breached.id).await.unwrap();
    assert_eq!(loaded.notes.as_deref(), Some("prefers morning calls"));

    let created = service
        .create_relationship(
            user,
            &NewRelationshipInput {
                name: "Aunt Huda".to_owned(),
                ring: Ring::ExtendedKin,
                cadence_days: Some(14),
                notes: Some("loves roses".to_owned()),
                communication_style: Some("Visit".to_owned()),
            },
        )
        .await
        .unwrap();
    assert_eq!(created.notes.as_deref(), Some("loves roses"));

    // The tracing publisher seam accepts the event without panicking.
    TracingSpiritualRelationsEventPublisher
        .publish(
            user,
            SpiritualRelationsEvent::RelationshipFloorDipped {
                relationship_id: breached.id,
                name: "Uncle Tarek".to_owned(),
                ring: Ring::CloseKin,
                cadence_days: Some(7),
                days_overdue: 3,
                last_contact_at: Some(now - ChronoDuration::days(10)),
                checked_at: now,
            },
        )
        .await;
    assert!(matches!(cipher_roundtrip_check(), Ok(true)));
    assert!(matches!(
        service.get_relationship(user, Uuid::new_v4()).await,
        Err(SpiritualError::NotFound(_))
    ));
}

fn cipher_roundtrip_check() -> Result<bool, SpiritualError> {
    let cipher = AesGcmNoteCipher::new([9u8; 32]);
    let blob = cipher.encrypt("note")?;
    Ok(cipher.decrypt(&blob)? == "note")
}
