//! SQLx time/focus adapters implementing the application ports (Doc 06 §2.2).

pub mod event_publisher;
pub mod laser_store;
pub mod prayer_auto_pause;
pub mod prayer_resume;
pub mod presign;
pub mod store;
pub mod sync_publisher;
pub mod sync_store;
pub mod telemetry_store;

pub use event_publisher::TracingTimeFocusEventPublisher;
pub use prayer_auto_pause::{auto_pause_at_adhan, spawn_prayer_auto_pause_runtime};
pub use prayer_resume::{resume_prayer_pauses, spawn_prayer_resume_runtime};
pub use presign::{PhotoSignerConfig, S3PhotoUploadSigner};
pub use store::PgTimeFocusStore;
pub use sync_publisher::SyncTimeFocusEventPublisher;

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::{path::PathBuf, time::Duration};

    use chrono::{DateTime, NaiveDate, TimeZone, Utc};
    use lifeos_application::time_focus::ports::{
        HighlightUpdate, LaserStore, TelemetryBlockRecord, TelemetryStore, TimeFocusStore,
    };
    use lifeos_domain::time_focus::{
        validate_anchor, validate_highlight, HighlightCategory, HighlightStatus,
    };
    use sqlx::{postgres::PgPoolOptions, PgPool};
    use testcontainers::{
        core::{IntoContainerPort, WaitFor},
        runners::AsyncRunner,
        ContainerAsync, GenericImage, ImageExt,
    };
    use uuid::Uuid;

    use super::PgTimeFocusStore;

    fn date(year: i32, month: u32, day: u32) -> NaiveDate {
        NaiveDate::from_ymd_opt(year, month, day).expect("valid date")
    }

    fn highlight(title: &str) -> lifeos_domain::time_focus::HighlightDraft {
        validate_highlight(title, HighlightCategory::Satisfaction, None, None, None)
            .expect("valid highlight")
    }

    fn anchor(sentence: &str) -> lifeos_domain::time_focus::MemoryAnchorDraft {
        validate_anchor(sentence, None, Some(4), Some(5)).expect("valid anchor")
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
        apply_migrations(&pool, "up").await;
        (container, pool)
    }

    fn migration_dir() -> PathBuf {
        PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations")
    }

    async fn apply_migrations(pool: &PgPool, direction: &str) {
        let mut files: Vec<PathBuf> = std::fs::read_dir(migration_dir())
            .unwrap()
            .filter_map(|entry| entry.ok().map(|entry| entry.path()))
            .filter(|path| {
                path.to_string_lossy()
                    .ends_with(&format!(".{direction}.sql"))
            })
            .collect();
        // Applying every down migration in reverse order reverts the schema.
        files.sort();
        if direction == "down" {
            files.reverse();
        }
        for path in files {
            let sql = std::fs::read_to_string(&path).unwrap();
            sqlx::raw_sql(sqlx::AssertSqlSafe(sql))
                .execute(pool)
                .await
                .unwrap_or_else(|error| panic!("{} failed: {error}", path.display()));
        }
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

    #[tokio::test]
    async fn one_active_highlight_per_date_upserts_instead_of_duplicating() {
        let (_container, pool) = start_pg().await;
        let user = Uuid::new_v4();
        seed_user(&pool, user).await;
        let store = PgTimeFocusStore::new(pool.clone());

        let first = store
            .lock_highlight(
                user,
                date(2026, 12, 14),
                "key-1",
                &highlight("Ship the Memory Strip API"),
            )
            .await
            .unwrap();
        assert_eq!(first.version, 1);
        assert_eq!(first.status, HighlightStatus::Locked);
        let second = store
            .lock_highlight(
                user,
                date(2026, 12, 14),
                "key-2",
                &highlight("Ship the Memory Strip API, v2"),
            )
            .await
            .unwrap();
        assert_eq!(second.id, first.id, "one row per (user, date)");
        assert_eq!(second.version, 2);
        assert_eq!(second.title, "Ship the Memory Strip API, v2");
        let count: i64 =
            sqlx::query_scalar("SELECT COUNT(*) FROM daily_highlights WHERE user_id = $1::uuid")
                .bind(user)
                .fetch_one(&pool)
                .await
                .unwrap();
        assert_eq!(count, 1, "1 active Highlight per date");
    }

    #[tokio::test]
    async fn upsert_anchor_is_idempotent_and_tenanted() {
        let (_container, pool) = start_pg().await;
        let user_a = Uuid::new_v4();
        let user_b = Uuid::new_v4();
        seed_user(&pool, user_a).await;
        seed_user(&pool, user_b).await;
        let store = PgTimeFocusStore::new(pool.clone());
        let day = date(2026, 12, 14);

        let (first, created) = store
            .upsert_anchor(user_a, day, "anchor-1", &anchor("Walked the corniche"))
            .await
            .unwrap();
        assert!(created);
        let (replay, created) = store
            .upsert_anchor(user_a, day, "anchor-1", &anchor("Walked the corniche"))
            .await
            .unwrap();
        assert!(!created, "an existing day updates, it never inserts twice");
        assert_eq!(replay.id, first.id);
        let count: i64 =
            sqlx::query_scalar("SELECT COUNT(*) FROM memory_anchors WHERE user_id = $1::uuid")
                .bind(user_a)
                .fetch_one(&pool)
                .await
                .unwrap();
        assert_eq!(count, 1, "AC2: no duplicate row");

        // Tenancy: user B sees nothing of user A's strip.
        let other_strip = store
            .list_anchors(user_b, date(2026, 12, 1), date(2026, 12, 31))
            .await
            .unwrap();
        assert!(
            other_strip.is_empty(),
            "user B sees nothing: {other_strip:?}"
        );
        assert!(store
            .find_anchor_by_client_event(user_b, "anchor-1")
            .await
            .unwrap()
            .is_none());
    }

    #[tokio::test]
    async fn stale_version_updates_are_rejected_and_return_the_latest_row() {
        let (_container, pool) = start_pg().await;
        let user = Uuid::new_v4();
        seed_user(&pool, user).await;
        let store = PgTimeFocusStore::new(pool.clone());
        let day = date(2026, 12, 14);

        let locked = store
            .lock_highlight(user, day, "key-1", &highlight("Original"))
            .await
            .unwrap();
        let fresh = store
            .update_highlight(
                user,
                day,
                locked.version,
                &highlight("Renamed"),
                HighlightStatus::Locked,
            )
            .await
            .unwrap();
        let HighlightUpdate::Updated(fresh) = fresh else {
            panic!("the fresh version must win");
        };
        assert_eq!(fresh.version, 2);

        let stale = store
            .update_highlight(
                user,
                day,
                locked.version,
                &highlight("Stale edit"),
                HighlightStatus::Locked,
            )
            .await
            .unwrap();
        match stale {
            HighlightUpdate::Stale(latest) => {
                assert_eq!(latest.id, fresh.id);
                assert_eq!(latest.title, "Renamed", "the stale write changed nothing");
                assert_eq!(latest.version, 2);
            }
            HighlightUpdate::Updated(_) => panic!("an old version must not win"),
        }
    }

    #[tokio::test]
    async fn completing_a_highlight_stamps_completed_at() {
        let (_container, pool) = start_pg().await;
        let user = Uuid::new_v4();
        seed_user(&pool, user).await;
        let store = PgTimeFocusStore::new(pool.clone());
        let day = date(2026, 12, 14);
        let locked = store
            .lock_highlight(user, day, "key-1", &highlight("Close the day"))
            .await
            .unwrap();
        let HighlightUpdate::Updated(completed) = store
            .update_highlight(
                user,
                day,
                locked.version,
                &highlight("Close the day"),
                HighlightStatus::Completed,
            )
            .await
            .unwrap()
        else {
            panic!("completion must win");
        };
        assert_eq!(completed.status, HighlightStatus::Completed);
        assert!(completed.completed_at.is_some());
    }

    #[tokio::test]
    async fn constraints_reject_invalid_status_and_ratings() {
        let (_container, pool) = start_pg().await;
        let user = Uuid::new_v4();
        seed_user(&pool, user).await;
        let bad_status = sqlx::query(
            "INSERT INTO daily_highlights (user_id, date, title, category, status) \
             VALUES ($1::uuid, $2, 'x', 'joy', 'missed')",
        )
        .bind(user)
        .bind(date(2026, 12, 14))
        .execute(&pool)
        .await;
        assert!(
            bad_status.is_err(),
            "status is constrained to locked|completed"
        );
        let bad_rating = sqlx::query(
            "INSERT INTO memory_anchors (user_id, date, sentence, energy_rating) \
             VALUES ($1::uuid, $2, 'x', 6)",
        )
        .bind(user)
        .bind(date(2026, 12, 14))
        .execute(&pool)
        .await;
        assert!(bad_rating.is_err(), "ratings stay within 1–5");
        let defaults: (String,) = sqlx::query_as(
            "INSERT INTO daily_highlights (user_id, date, title, category) \
             VALUES ($1::uuid, $2, 'x', 'joy') RETURNING status",
        )
        .bind(user)
        .bind(date(2026, 12, 14))
        .fetch_one(&pool)
        .await
        .unwrap();
        assert_eq!(defaults.0, "locked", "status defaults to locked");
    }

    #[tokio::test]
    async fn migration_down_up_roundtrip_keeps_the_new_columns() {
        let (_container, pool) = start_pg().await;
        let down = std::fs::read_to_string(
            migration_dir().join("20261214120000_time_focus_highlights_anchors.down.sql"),
        )
        .unwrap();
        let up = std::fs::read_to_string(
            migration_dir().join("20261214120000_time_focus_highlights_anchors.up.sql"),
        )
        .unwrap();
        sqlx::raw_sql(sqlx::AssertSqlSafe(down))
            .execute(&pool)
            .await
            .expect("down migration reverts cleanly");
        let count: i64 = sqlx::query_scalar(
            "SELECT COUNT(*) FROM information_schema.columns \
             WHERE table_name = 'daily_highlights' AND column_name = 'version'",
        )
        .fetch_one(&pool)
        .await
        .unwrap();
        assert_eq!(count, 0, "down drops the task's columns");
        sqlx::raw_sql(sqlx::AssertSqlSafe(up))
            .execute(&pool)
            .await
            .expect("up migration re-applies cleanly");
        let count: i64 = sqlx::query_scalar(
            "SELECT COUNT(*) FROM information_schema.columns \
             WHERE table_name = 'memory_anchors' AND column_name = 'client_event_id'",
        )
        .fetch_one(&pool)
        .await
        .unwrap();
        assert_eq!(count, 1, "up restores the task's columns");
    }

    fn block(
        id: &str,
        started_at: DateTime<Utc>,
        focus_class: &str,
        domain: Option<&str>,
    ) -> TelemetryBlockRecord {
        TelemetryBlockRecord {
            client_event_id: id.to_owned(),
            started_at,
            duration_sec: 60,
            device_id: None,
            app_bundle_id: Some("com.apple.Safari".to_owned()),
            sanitized_domain: domain.map(str::to_owned),
            focus_class: focus_class.to_owned(),
        }
    }

    #[tokio::test]
    async fn telemetry_batch_is_idempotent_and_tenanted() {
        let (_container, pool) = start_pg().await;
        let user_a = Uuid::new_v4();
        let user_b = Uuid::new_v4();
        seed_user(&pool, user_a).await;
        seed_user(&pool, user_b).await;
        let store = PgTimeFocusStore::new(pool.clone());
        let start = Utc.with_ymd_and_hms(2026, 12, 14, 9, 0, 0).unwrap();
        let blocks: Vec<TelemetryBlockRecord> = (0..10)
            .map(|index| {
                block(
                    &format!("block-{index}"),
                    start + chrono::Duration::minutes(index),
                    "deep_work",
                    Some("docs.rs"),
                )
            })
            .collect();

        let first = store
            .insert_telemetry_blocks(user_a, &blocks)
            .await
            .unwrap();
        assert_eq!((first.persisted, first.duplicates), (10, 0));
        let replay = store
            .insert_telemetry_blocks(user_a, &blocks)
            .await
            .unwrap();
        assert_eq!(
            (replay.persisted, replay.duplicates),
            (0, 10),
            "replaying the same batch inserts nothing"
        );
        let count: i64 =
            sqlx::query_scalar("SELECT COUNT(*) FROM activity_sessions WHERE user_id = $1::uuid")
                .bind(user_a)
                .fetch_one(&pool)
                .await
                .unwrap();
        assert_eq!(count, 10, "zero duplicates in TimescaleDB");

        // Tenancy: user B's summary sees none of user A's blocks.
        let other = store
            .focus_summary(user_b, date(2026, 12, 14))
            .await
            .unwrap();
        assert_eq!(other.total_sec, 0);
    }

    #[tokio::test]
    async fn focus_summary_aggregates_the_three_buckets_in_user_timezone() {
        let (_container, pool) = start_pg().await;
        let user = Uuid::new_v4();
        seed_user(&pool, user).await;
        // Africa/Cairo (UTC+2): 2026-12-13 22:30 UTC is 2026-12-14 00:30 local.
        sqlx::query("UPDATE users SET timezone = 'Africa/Cairo' WHERE id = $1")
            .bind(user)
            .execute(&pool)
            .await
            .unwrap();
        let store = PgTimeFocusStore::new(pool.clone());
        let early_local = Utc.with_ymd_and_hms(2026, 12, 13, 22, 30, 0).unwrap();
        let midday = Utc.with_ymd_and_hms(2026, 12, 14, 10, 0, 0).unwrap();
        let blocks = vec![
            block("deep-1", early_local, "deep_work", Some("docs.rs")),
            block("maint-1", midday, "work_maintenance", Some("slack.com")),
            block(
                "maint-2",
                midday + chrono::Duration::minutes(1),
                "work_maintenance",
                None,
            ),
            block(
                "drift-1",
                midday + chrono::Duration::minutes(2),
                "drift",
                Some("youtube.com"),
            ),
            block(
                "other-1",
                midday + chrono::Duration::minutes(3),
                "other",
                None,
            ),
        ];
        store.insert_telemetry_blocks(user, &blocks).await.unwrap();

        let summary = store.focus_summary(user, date(2026, 12, 14)).await.unwrap();
        assert_eq!(summary.deep_work_sec, 60);
        assert_eq!(summary.work_maintenance_sec, 120);
        assert_eq!(summary.drift_sec, 60);
        assert_eq!(summary.other_sec, 60);
        assert_eq!(summary.total_sec, 300);

        // The same UTC rows belong to 2026-12-13 (local) except the early one.
        let previous = store.focus_summary(user, date(2026, 12, 13)).await.unwrap();
        assert_eq!(
            previous.total_sec, 0,
            "early-local block is the 14th locally"
        );
    }

    #[tokio::test]
    async fn telemetry_focus_class_check_constraint_is_enforced() {
        let (_container, pool) = start_pg().await;
        let user = Uuid::new_v4();
        seed_user(&pool, user).await;
        let bad = sqlx::query(
            "INSERT INTO activity_sessions \
             (user_id, started_at, duration_sec, focus_class, client_event_id) \
             VALUES ($1::uuid, NOW(), 60, 'bogus', 'bad-1')",
        )
        .bind(user)
        .execute(&pool)
        .await;
        assert!(
            bad.is_err(),
            "focus_class is constrained to the three buckets + other"
        );
        let good = sqlx::query(
            "INSERT INTO activity_sessions \
             (user_id, started_at, duration_sec, focus_class, client_event_id) \
             VALUES ($1::uuid, NOW(), 60, 'drift', 'ok-1')",
        )
        .bind(user)
        .execute(&pool)
        .await;
        assert!(good.is_ok());
    }

    #[tokio::test]
    async fn laser_sessions_replay_and_pause_are_tenanted() {
        let (_container, pool) = start_pg().await;
        let user = Uuid::new_v4();
        let other = Uuid::new_v4();
        seed_user(&pool, user).await;
        seed_user(&pool, other).await;
        let store = PgTimeFocusStore::new(pool.clone());
        let highlight = store
            .lock_highlight(
                user,
                date(2026, 12, 14),
                "hl-1",
                &highlight("Ship the menu bar"),
            )
            .await
            .unwrap();
        let highlight_id = highlight.id;
        let started = store
            .start_laser(user, highlight_id, "standard", "laser-1")
            .await
            .unwrap()
            .expect("first start wins");
        assert!(started.ended_at.is_none());
        let replay = store
            .find_laser_by_client_event(user, "laser-1")
            .await
            .unwrap()
            .expect("replay finds the stored session");
        assert_eq!(replay.id, started.id);
        assert!(store
            .find_laser_by_client_event(other, "laser-1")
            .await
            .unwrap()
            .is_none());
        let paused = store
            .pause_laser(
                user,
                started.id,
                "laser-2",
                lifeos_domain::time_focus::PauseKind::User,
            )
            .await
            .unwrap()
            .expect("active session pauses");
        assert!(paused.ended_at.is_some());
        assert_eq!(
            paused.pause_kind,
            Some(lifeos_domain::time_focus::PauseKind::User)
        );
        assert!(store
            .pause_laser(
                user,
                started.id,
                "laser-3",
                lifeos_domain::time_focus::PauseKind::User,
            )
            .await
            .unwrap()
            .is_none());
    }

    #[tokio::test]
    async fn prayer_pause_resume_and_settings_are_tenanted() {
        use chrono::Duration;
        use lifeos_application::time_focus::ports::LaserSyncStore;
        use lifeos_application::time_focus::PRAYER_AUTO_PAUSE_MAX_MINUTES;

        let (_container, pool) = start_pg().await;
        let user = Uuid::new_v4();
        let other = Uuid::new_v4();
        seed_user(&pool, user).await;
        seed_user(&pool, other).await;
        let store = PgTimeFocusStore::new(pool.clone());
        let today_cairo = Utc::now()
            .with_timezone(&chrono_tz::Africa::Cairo)
            .date_naive();
        let highlight = store
            .lock_highlight(user, today_cairo, "hl-1", &highlight("Ship the banner"))
            .await
            .unwrap();
        assert!(!store.prayer_auto_pause_enabled(user).await.unwrap());
        assert!(store.set_prayer_auto_pause(user, true).await.unwrap());
        assert!(store.prayer_auto_pause_enabled(user).await.unwrap());
        assert!(!store.set_prayer_auto_pause(user, false).await.unwrap());
        assert!(!store.prayer_auto_pause_enabled(user).await.unwrap());
        assert!(!store.prayer_auto_pause_enabled(other).await.unwrap());
        assert!(store.set_prayer_auto_pause(user, true).await.unwrap());

        // Drift context reads today's Highlight + Anti-Vision, tenanted.
        sqlx::query(
            "INSERT INTO identity_profiles (user_id, anti_vision_narrative) VALUES ($1, $2)",
        )
        .bind(user)
        .bind("A doomed Tuesday ".repeat(40))
        .execute(&pool)
        .await
        .unwrap();
        let context = store.drift_context(user, today_cairo).await.unwrap();
        assert_eq!(context.highlight_title.as_deref(), Some("Ship the banner"));
        assert!(context.highlight_incomplete);
        let excerpt = context.anti_vision_excerpt.unwrap();
        assert!(excerpt.chars().count() <= 280);
        let foreign = store.drift_context(other, today_cairo).await.unwrap();
        assert_eq!(foreign.highlight_title, None);
        assert_eq!(foreign.anti_vision_excerpt, None);

        // Prayer pause is recorded with kind + no bypass entry, then due.
        let started = store
            .start_laser(user, highlight.id, "standard", "laser-p1")
            .await
            .unwrap()
            .expect("starts");
        let paused = store
            .pause_laser(
                user,
                started.id,
                "laser-p2",
                lifeos_domain::time_focus::PauseKind::Prayer,
            )
            .await
            .unwrap()
            .expect("pauses");
        assert_eq!(
            paused.pause_kind,
            Some(lifeos_domain::time_focus::PauseKind::Prayer)
        );
        let bypass: serde_json::Value =
            sqlx::query_scalar("SELECT bypass_logs FROM laser_sessions WHERE id = $1")
                .bind(started.id)
                .fetch_one(&pool)
                .await
                .unwrap();
        assert_eq!(bypass, serde_json::json!([]));
        let due_now = store
            .prayer_pauses_due(Utc::now(), PRAYER_AUTO_PAUSE_MAX_MINUTES)
            .await
            .unwrap();
        assert!(!due_now.iter().any(|row| row.session_id == started.id));
        let due_later = store
            .prayer_pauses_due(
                Utc::now() + Duration::minutes(PRAYER_AUTO_PAUSE_MAX_MINUTES + 1),
                PRAYER_AUTO_PAUSE_MAX_MINUTES,
            )
            .await
            .unwrap();
        assert!(due_later.iter().any(|row| row.session_id == started.id));
        assert!(due_later.iter().all(|row| row.user_id == user));

        // Server-side Adhan scheduler needs the stored location + active rule.
        store
            .set_prayer_location(user, 30.0444, 31.2357, 7200)
            .await
            .unwrap();
        assert!(!store
            .prayer_pause_candidates()
            .await
            .unwrap()
            .iter()
            .any(|row| row.user_id == user));
        store
            .start_laser(user, highlight.id, "standard", "laser-p3")
            .await
            .unwrap()
            .expect("new active session");
        let candidates = store.prayer_pause_candidates().await.unwrap();
        let mine = candidates
            .iter()
            .find(|row| row.user_id == user)
            .expect("candidate with enabled rule + location");
        assert!((mine.latitude - 30.0444).abs() < 1e-9);
        assert_eq!(mine.utc_offset_seconds, 7200);
        assert!(mine.last_prayer_pause_at.is_some());
    }

    #[tokio::test]
    async fn prayer_resume_requires_locked_highlight_and_enabled_rule() {
        use chrono::Duration;
        use lifeos_application::time_focus::ports::LaserSyncStore;
        use lifeos_application::time_focus::PRAYER_AUTO_PAUSE_MAX_MINUTES;

        let (_container, pool) = start_pg().await;
        let user = Uuid::new_v4();
        seed_user(&pool, user).await;
        let store = PgTimeFocusStore::new(pool.clone());
        let today_cairo = Utc::now()
            .with_timezone(&chrono_tz::Africa::Cairo)
            .date_naive();
        let highlight = store
            .lock_highlight(user, today_cairo, "hl-1", &highlight("Ship the banner"))
            .await
            .unwrap();
        assert!(store.set_prayer_auto_pause(user, true).await.unwrap());
        let started = store
            .start_laser(user, highlight.id, "standard", "laser-r1")
            .await
            .unwrap()
            .expect("starts");
        store
            .pause_laser(
                user,
                started.id,
                "laser-r2",
                lifeos_domain::time_focus::PauseKind::Prayer,
            )
            .await
            .unwrap()
            .expect("pauses");
        let due_at = Utc::now() + Duration::minutes(PRAYER_AUTO_PAUSE_MAX_MINUTES + 1);

        // Still locked + enabled: due.
        let due = store
            .prayer_pauses_due(due_at, PRAYER_AUTO_PAUSE_MAX_MINUTES)
            .await
            .unwrap();
        assert!(due.iter().any(|row| row.session_id == started.id));

        // Rule disabled: never auto-resumes.
        assert!(!store.set_prayer_auto_pause(user, false).await.unwrap());
        let due = store
            .prayer_pauses_due(due_at, PRAYER_AUTO_PAUSE_MAX_MINUTES)
            .await
            .unwrap();
        assert!(!due.iter().any(|row| row.session_id == started.id));
        assert!(store.set_prayer_auto_pause(user, true).await.unwrap());

        // Highlight completed meanwhile: never auto-resumes.
        sqlx::query("UPDATE daily_highlights SET status = 'completed' WHERE id = $1")
            .bind(highlight.id)
            .execute(&pool)
            .await
            .unwrap();
        let due = store
            .prayer_pauses_due(due_at, PRAYER_AUTO_PAUSE_MAX_MINUTES)
            .await
            .unwrap();
        assert!(!due.iter().any(|row| row.session_id == started.id));
    }

    #[tokio::test]
    async fn telemetry_migration_down_up_roundtrip() {
        let (_container, pool) = start_pg().await;
        let down = std::fs::read_to_string(
            migration_dir().join("20261215000000_telemetry_focus_class.down.sql"),
        )
        .unwrap();
        let up = std::fs::read_to_string(
            migration_dir().join("20261215000000_telemetry_focus_class.up.sql"),
        )
        .unwrap();
        sqlx::raw_sql(sqlx::AssertSqlSafe(down))
            .execute(&pool)
            .await
            .expect("down migration reverts cleanly");
        let count: i64 = sqlx::query_scalar(
            "SELECT COUNT(*) FROM information_schema.columns \
             WHERE table_name = 'laser_sessions' AND column_name = 'client_event_id'",
        )
        .fetch_one(&pool)
        .await
        .unwrap();
        assert_eq!(count, 0, "down drops the laser dedup column");
        sqlx::raw_sql(sqlx::AssertSqlSafe(up))
            .execute(&pool)
            .await
            .expect("up migration re-applies cleanly");
        let constraints: i64 = sqlx::query_scalar(
            "SELECT COUNT(*) FROM information_schema.table_constraints \
             WHERE constraint_name = 'activity_sessions_focus_class_check'",
        )
        .fetch_one(&pool)
        .await
        .unwrap();
        assert_eq!(constraints, 1, "up restores the focus-class CHECK");
    }
}
