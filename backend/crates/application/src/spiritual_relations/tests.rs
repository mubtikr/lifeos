//! Behavioural tests for the Module 6 spiritual_relations use cases
//! (TASK-401) with in-memory ports.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::sync::{Arc, Mutex};

use async_trait::async_trait;
use chrono::{DateTime, Duration, NaiveDate, TimeZone, Utc};
use lifeos_domain::spiritual_relations::{
    FloorStatus, InteractionType, PrayerLog, PrayerLogStatus, PrayerName, Ring, ZakatableAssets,
};
use rust_decimal::Decimal;
use std::str::FromStr;
use uuid::Uuid;

use super::ports::{
    InteractionInsertOutcome, NewInteraction, NewPrayerLog, NewRelationshipRecord, NoteCipher,
    PrayerLogInsertOutcome, PrayerLogRepository, RelationshipInteraction,
    RelationshipInteractionRepository, RelationshipRecord, RelationshipRepository, SleepSamplePort,
    SpiritualRelationsEvent, SpiritualRelationsEventPublisher, UpdateRelationshipRecord,
    ZakatSourcePort,
};
use super::service::{NewRelationshipInput, SpiritualRelationsService, UpdateRelationshipInput};
use super::SpiritualError;

const USER: Uuid = Uuid::from_u128(401);
const OTHER_USER: Uuid = Uuid::from_u128(402);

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

// ------------------------------------------------------------------- fakes

#[derive(Default)]
struct FakePrayerLogs {
    /// `(user_id, client_event_id, log)`.
    rows: Mutex<Vec<(Uuid, String, PrayerLog)>>,
}

#[async_trait]
impl PrayerLogRepository for FakePrayerLogs {
    async fn insert(
        &self,
        user_id: Uuid,
        new: &NewPrayerLog,
    ) -> Result<PrayerLogInsertOutcome, SpiritualError> {
        let mut rows = self.rows.lock().unwrap();
        if let Some((_, _, existing)) = rows
            .iter()
            .find(|(owner, key, _)| *owner == user_id && *key == new.client_event_id)
        {
            return Ok(PrayerLogInsertOutcome {
                log: existing.clone(),
                persisted: false,
            });
        }
        let log = PrayerLog {
            id: Uuid::new_v4(),
            date: new.date,
            prayer_name: new.prayer_name,
            status: new.status,
            created_at: instant(2026, 12, 16, 12, 0),
        };
        rows.push((user_id, new.client_event_id.clone(), log.clone()));
        Ok(PrayerLogInsertOutcome {
            log,
            persisted: true,
        })
    }

    async fn range(
        &self,
        user_id: Uuid,
        from: NaiveDate,
        to: NaiveDate,
    ) -> Result<Vec<PrayerLog>, SpiritualError> {
        let rows = self.rows.lock().unwrap();
        let mut out: Vec<PrayerLog> = rows
            .iter()
            .filter(|(owner, _, log)| *owner == user_id && log.date >= from && log.date <= to)
            .map(|(_, _, log)| log.clone())
            .collect();
        out.sort_by_key(|log| log.date);
        Ok(out)
    }

    async fn upsert_for_date(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        prayer_name: PrayerName,
        status: PrayerLogStatus,
    ) -> Result<PrayerLog, SpiritualError> {
        let mut rows = self.rows.lock().unwrap();
        if let Some((_, _, log)) = rows.iter_mut().find(|(owner, _, log)| {
            *owner == user_id && log.date == date && log.prayer_name == prayer_name
        }) {
            log.status = status;
            return Ok(log.clone());
        }
        let log = PrayerLog {
            id: Uuid::new_v4(),
            date,
            prayer_name,
            status,
            created_at: instant(2026, 12, 16, 12, 0),
        };
        rows.push((
            user_id,
            format!("upsert-{date}-{}", prayer_name.as_str()),
            log.clone(),
        ));
        Ok(log)
    }
}

#[derive(Default)]
struct FakeRelationships {
    rows: Mutex<Vec<(Uuid, RelationshipRecord)>>,
}

impl FakeRelationships {
    fn seed(&self, user_id: Uuid, record: RelationshipRecord) {
        self.rows.lock().unwrap().push((user_id, record));
    }
}

#[async_trait]
impl RelationshipRepository for FakeRelationships {
    async fn create(
        &self,
        user_id: Uuid,
        new: &NewRelationshipRecord,
    ) -> Result<RelationshipRecord, SpiritualError> {
        let now = instant(2026, 12, 16, 12, 0);
        let record = RelationshipRecord {
            id: Uuid::new_v4(),
            name: new.name.clone(),
            ring: new.ring,
            cadence_days: new.cadence_days,
            last_contact_at: None,
            notes_encrypted: new.notes_encrypted.clone(),
            communication_style: new.communication_style.clone(),
            created_at: now,
            updated_at: now,
        };
        self.rows.lock().unwrap().push((user_id, record.clone()));
        Ok(record)
    }

    async fn list(&self, user_id: Uuid) -> Result<Vec<RelationshipRecord>, SpiritualError> {
        let rows = self.rows.lock().unwrap();
        let mut out: Vec<RelationshipRecord> = rows
            .iter()
            .filter(|(owner, _)| *owner == user_id)
            .map(|(_, record)| record.clone())
            .collect();
        out.sort_by(|left, right| left.name.cmp(&right.name));
        Ok(out)
    }

    async fn find(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
    ) -> Result<Option<RelationshipRecord>, SpiritualError> {
        let rows = self.rows.lock().unwrap();
        Ok(rows
            .iter()
            .find(|(owner, record)| *owner == user_id && record.id == relationship_id)
            .map(|(_, record)| record.clone()))
    }

    async fn update(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
        changes: &UpdateRelationshipRecord,
    ) -> Result<Option<RelationshipRecord>, SpiritualError> {
        let mut rows = self.rows.lock().unwrap();
        let Some((_, record)) = rows
            .iter_mut()
            .find(|(owner, record)| *owner == user_id && record.id == relationship_id)
        else {
            return Ok(None);
        };
        if let Some(name) = &changes.name {
            record.name = name.clone();
        }
        if let Some(ring) = changes.ring {
            record.ring = ring;
        }
        if let Some(cadence) = &changes.cadence_days {
            record.cadence_days = *cadence;
        }
        if let Some(notes) = &changes.notes_encrypted {
            record.notes_encrypted = notes.clone();
        }
        if let Some(style) = &changes.communication_style {
            record.communication_style = if style.is_empty() {
                None
            } else {
                Some(style.clone())
            };
        }
        record.updated_at = record.updated_at + Duration::seconds(1);
        Ok(Some(record.clone()))
    }

    async fn delete(&self, user_id: Uuid, relationship_id: Uuid) -> Result<bool, SpiritualError> {
        let mut rows = self.rows.lock().unwrap();
        let before = rows.len();
        rows.retain(|(owner, record)| !(*owner == user_id && record.id == relationship_id));
        Ok(rows.len() < before)
    }

    async fn list_floor_guarded_page(
        &self,
        after: Option<(Uuid, Uuid)>,
        limit: usize,
    ) -> Result<Vec<(Uuid, RelationshipRecord)>, SpiritualError> {
        let rows = self.rows.lock().unwrap();
        let mut guarded: Vec<(Uuid, RelationshipRecord)> = rows
            .iter()
            .filter(|(_, record)| record.ring.is_floor_guarded())
            .cloned()
            .collect();
        guarded.sort_by_key(|(user_id, record)| (*user_id, record.id));
        if let Some((after_user, after_id)) = after {
            guarded.retain(|(user_id, record)| (*user_id, record.id) > (after_user, after_id));
        }
        guarded.truncate(limit);
        Ok(guarded)
    }
}

struct FakeInteractions {
    relationships: Arc<FakeRelationships>,
    rows: Mutex<Vec<(Uuid, Option<String>, RelationshipInteraction)>>,
}

#[async_trait]
impl RelationshipInteractionRepository for FakeInteractions {
    async fn insert_and_touch(
        &self,
        user_id: Uuid,
        new: &NewInteraction,
    ) -> Result<Option<InteractionInsertOutcome>, SpiritualError> {
        {
            let rows = self.relationships.rows.lock().unwrap();
            let owned = rows
                .iter()
                .any(|(owner, record)| *owner == user_id && record.id == new.relationship_id);
            if !owned {
                return Ok(None);
            }
        }
        if let Some(key) = new.client_event_id.as_deref() {
            let rows = self.rows.lock().unwrap();
            if let Some((_, _, existing)) = rows
                .iter()
                .find(|(owner, event, _)| *owner == user_id && event.as_deref() == Some(key))
            {
                return Ok(Some(InteractionInsertOutcome {
                    interaction: existing.clone(),
                    persisted: false,
                }));
            }
        }
        let now = instant(2026, 12, 16, 12, 0);
        let interaction = RelationshipInteraction {
            id: Uuid::new_v4(),
            relationship_id: new.relationship_id,
            interaction_type: new.interaction_type,
            occurred_at: new.occurred_at,
            summary: new.summary.clone(),
            created_at: now,
        };
        self.rows
            .lock()
            .unwrap()
            .push((user_id, new.client_event_id.clone(), interaction.clone()));
        {
            let mut rows = self.relationships.rows.lock().unwrap();
            if let Some((_, record)) = rows
                .iter_mut()
                .find(|(owner, record)| *owner == user_id && record.id == new.relationship_id)
            {
                record.last_contact_at = Some(match record.last_contact_at {
                    Some(existing) if existing > new.occurred_at => existing,
                    _ => new.occurred_at,
                });
            }
        }
        Ok(Some(InteractionInsertOutcome {
            interaction,
            persisted: true,
        }))
    }

    async fn list_for(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
    ) -> Result<Vec<RelationshipInteraction>, SpiritualError> {
        let rows = self.rows.lock().unwrap();
        Ok(rows
            .iter()
            .filter(|(owner, _, interaction)| {
                *owner == user_id && interaction.relationship_id == relationship_id
            })
            .map(|(_, _, interaction)| interaction.clone())
            .collect())
    }
}

struct ReversingCipher;

impl NoteCipher for ReversingCipher {
    fn encrypt(&self, plaintext: &str) -> Result<Vec<u8>, SpiritualError> {
        let mut bytes = vec![0xA5];
        bytes.extend(plaintext.bytes().rev());
        Ok(bytes)
    }

    fn decrypt(&self, blob: &[u8]) -> Result<String, SpiritualError> {
        if blob.first() != Some(&0xA5) {
            return Err(SpiritualError::NotesCorrupt);
        }
        let reversed: Vec<u8> = blob[1..].iter().rev().copied().collect();
        String::from_utf8(reversed).map_err(|_| SpiritualError::NotesCorrupt)
    }
}

struct FakeZakat(Decimal, Decimal);

#[async_trait]
impl ZakatSourcePort for FakeZakat {
    async fn zakatable_assets(&self, _user_id: Uuid) -> Result<ZakatableAssets, SpiritualError> {
        Ok(ZakatableAssets::new(self.0, self.1))
    }
}

struct FakeSleep(Vec<DateTime<Utc>>);

#[async_trait]
impl SleepSamplePort for FakeSleep {
    async fn sleep_stage_instants(
        &self,
        _user_id: Uuid,
        from: DateTime<Utc>,
        to: DateTime<Utc>,
    ) -> Result<Vec<DateTime<Utc>>, SpiritualError> {
        Ok(self
            .0
            .iter()
            .copied()
            .filter(|instant| *instant >= from && *instant < to)
            .collect())
    }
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

struct Harness {
    service: SpiritualRelationsService,
    prayer_logs: Arc<FakePrayerLogs>,
    relationships: Arc<FakeRelationships>,
    publisher: Arc<RecordingPublisher>,
}

fn harness_with(zakat: (Decimal, Decimal), sleep_samples: Vec<DateTime<Utc>>) -> Harness {
    let prayer_logs = Arc::new(FakePrayerLogs::default());
    let relationships = Arc::new(FakeRelationships::default());
    let interactions = Arc::new(FakeInteractions {
        relationships: Arc::clone(&relationships),
        rows: Mutex::new(Vec::new()),
    });
    let publisher = Arc::new(RecordingPublisher::default());
    let service = SpiritualRelationsService::new(
        Arc::clone(&prayer_logs) as Arc<dyn PrayerLogRepository>,
        Arc::clone(&relationships) as Arc<dyn RelationshipRepository>,
        Arc::new(RecordingInteractions(Arc::clone(&interactions)))
            as Arc<dyn RelationshipInteractionRepository>,
        Arc::new(ReversingCipher) as Arc<dyn NoteCipher>,
        Arc::new(FakeZakat(zakat.0, zakat.1)) as Arc<dyn ZakatSourcePort>,
        Arc::new(FakeSleep(sleep_samples)) as Arc<dyn SleepSamplePort>,
        Arc::clone(&publisher) as Arc<dyn SpiritualRelationsEventPublisher>,
    );
    Harness {
        service,
        prayer_logs,
        relationships,
        publisher,
    }
}

/// Thin forwarding wrapper so the fakes can share `Arc<FakeInteractions>`
/// without exposing a `Mutex`-holding struct as a trait object.
struct RecordingInteractions(Arc<FakeInteractions>);

#[async_trait]
impl RelationshipInteractionRepository for RecordingInteractions {
    async fn insert_and_touch(
        &self,
        user_id: Uuid,
        new: &NewInteraction,
    ) -> Result<Option<InteractionInsertOutcome>, SpiritualError> {
        self.0.insert_and_touch(user_id, new).await
    }

    async fn list_for(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
    ) -> Result<Vec<RelationshipInteraction>, SpiritualError> {
        self.0.list_for(user_id, relationship_id).await
    }
}

fn breach_record(
    id: Uuid,
    ring: Ring,
    cadence_days: Option<i32>,
    last_contact: Option<DateTime<Utc>>,
) -> RelationshipRecord {
    RelationshipRecord {
        id,
        name: "Uncle Tarek".to_owned(),
        ring,
        cadence_days,
        last_contact_at: last_contact,
        notes_encrypted: None,
        communication_style: None,
        created_at: instant(2026, 1, 1, 0, 0),
        updated_at: instant(2026, 1, 1, 0, 0),
    }
}

// ------------------------------------------------------------------- tests

#[tokio::test]
async fn log_prayer_is_idempotent_on_replayed_client_event_id() {
    let h = harness_with((Decimal::ZERO, Decimal::ZERO), Vec::new());
    let new = NewPrayerLog {
        date: day(2026, 12, 16),
        prayer_name: PrayerName::Fajr,
        status: PrayerLogStatus::Congregation,
        client_event_id: "evt-fajr-1".to_owned(),
    };
    let first = h.service.log_prayer(USER, &new).await.unwrap();
    assert!(first.persisted);
    let replay = h.service.log_prayer(USER, &new).await.unwrap();
    assert!(!replay.persisted);
    assert_eq!(replay.log.id, first.log.id);
    assert_eq!(
        h.service
            .prayer_range(USER, day(2026, 12, 1), day(2026, 12, 31))
            .await
            .unwrap()
            .len(),
        1
    );
    assert!(h
        .service
        .log_prayer(
            USER,
            &NewPrayerLog {
                client_event_id: "  ".to_owned(),
                ..new
            },
        )
        .await
        .is_err());
}

#[tokio::test]
async fn log_interaction_bumps_last_contact_at_and_returns_log() {
    let h = harness_with((Decimal::ZERO, Decimal::ZERO), Vec::new());
    let created = h
        .service
        .create_relationship(
            USER,
            &NewRelationshipInput {
                name: "Mama".to_owned(),
                ring: Ring::Household,
                cadence_days: Some(1),
                notes: None,
                communication_style: Some("Call".to_owned()),
            },
        )
        .await
        .unwrap();
    let occurred = instant(2026, 12, 16, 9, 30);
    let interaction = h
        .service
        .log_interaction(
            USER,
            &NewInteraction {
                relationship_id: created.id,
                interaction_type: InteractionType::Call,
                occurred_at: occurred,
                summary: Some("asked about her knee".to_owned()),
                client_event_id: None,
            },
        )
        .await
        .unwrap();
    assert!(interaction.persisted);
    assert_eq!(
        interaction.interaction.interaction_type,
        InteractionType::Call
    );
    let refreshed = h.service.get_relationship(USER, created.id).await.unwrap();
    assert_eq!(refreshed.last_contact_at, Some(occurred));
    let history = h.service.list_interactions(USER, created.id).await.unwrap();
    assert_eq!(history.len(), 1);
}

#[tokio::test]
async fn daily_floor_check_emits_relationship_floor_dipped_once_per_transition() {
    let h = harness_with((Decimal::ZERO, Decimal::ZERO), Vec::new());
    let now = instant(2026, 12, 16, 12, 0);
    let close_kin = Uuid::new_v4();
    h.relationships.seed(
        USER,
        breach_record(
            close_kin,
            Ring::CloseKin,
            Some(7),
            Some(now - Duration::days(10)),
        ),
    );

    let first = h.service.run_daily_floor_check(now).await.unwrap();
    assert_eq!(first.guarded_checked, 1);
    assert_eq!(first.breached.len(), 1);
    assert_eq!(first.dipped.len(), 1);
    assert_eq!(first.breached[0].days_overdue, 3);
    let events = h.publisher.events.lock().unwrap();
    assert_eq!(events.len(), 1);
    assert_eq!(events[0].0, USER);
    match &events[0].1 {
        SpiritualRelationsEvent::RelationshipFloorDipped {
            relationship_id,
            ring,
            days_overdue,
            ..
        } => {
            assert_eq!(*relationship_id, close_kin);
            assert_eq!(*ring, Ring::CloseKin);
            assert_eq!(*days_overdue, 3);
        }
    }
    drop(events);

    // Second tick: still breached, but no duplicate event.
    let second = h.service.run_daily_floor_check(now).await.unwrap();
    assert_eq!(second.breached.len(), 1);
    assert_eq!(second.dipped.len(), 0);
    assert_eq!(h.publisher.events.lock().unwrap().len(), 1);

    // Re-contact resets the transition; a later breach emits again.
    h.service
        .log_interaction(
            USER,
            &NewInteraction {
                relationship_id: close_kin,
                interaction_type: InteractionType::Visit,
                occurred_at: now,
                summary: None,
                client_event_id: None,
            },
        )
        .await
        .unwrap();
    let after_contact = h
        .service
        .run_daily_floor_check(now + Duration::days(1))
        .await
        .unwrap();
    assert_eq!(after_contact.breached.len(), 0);
    assert_eq!(after_contact.dipped.len(), 0);
    let later = h
        .service
        .run_daily_floor_check(now + Duration::days(9))
        .await
        .unwrap();
    assert_eq!(later.dipped.len(), 1);
    assert_eq!(h.publisher.events.lock().unwrap().len(), 2);
}

#[tokio::test]
async fn floor_check_skips_extended_kin_and_professional_network() {
    let h = harness_with((Decimal::ZERO, Decimal::ZERO), Vec::new());
    let now = instant(2026, 12, 16, 12, 0);
    h.relationships.seed(
        USER,
        breach_record(
            Uuid::new_v4(),
            Ring::ExtendedKin,
            Some(14),
            Some(now - Duration::days(40)),
        ),
    );
    h.relationships.seed(
        USER,
        breach_record(
            Uuid::new_v4(),
            Ring::ProfessionalNetwork,
            Some(7),
            Some(now - Duration::days(60)),
        ),
    );
    let outcome = h.service.run_daily_floor_check(now).await.unwrap();
    assert_eq!(outcome.guarded_checked, 0);
    assert!(outcome.breached.is_empty());
    assert!(outcome.dipped.is_empty());
    assert!(h.publisher.events.lock().unwrap().is_empty());

    // But the cadence board still reports their status for display.
    let board = h.service.cadence_board(USER, now).await.unwrap();
    assert_eq!(board.len(), 2);
    assert!(board
        .iter()
        .all(|entry| entry.status == FloorStatus::Breached));
}

#[tokio::test]
async fn relationship_notes_are_encrypted_via_cipher_and_round_trip() {
    let h = harness_with((Decimal::ZERO, Decimal::ZERO), Vec::new());
    let created = h
        .service
        .create_relationship(
            USER,
            &NewRelationshipInput {
                name: "Grandma".to_owned(),
                ring: Ring::ExtendedKin,
                cadence_days: Some(14),
                notes: Some("prefers afternoon calls".to_owned()),
                communication_style: None,
            },
        )
        .await
        .unwrap();
    assert_eq!(created.notes.as_deref(), Some("prefers afternoon calls"));
    // The stored column is ciphertext, not plaintext.
    let stored = h
        .relationships
        .find(USER, created.id)
        .await
        .unwrap()
        .unwrap();
    let blob = stored.notes_encrypted.unwrap();
    assert_ne!(blob, b"prefers afternoon calls".to_vec());
    assert_eq!(blob.first(), Some(&0xA5));

    let updated = h
        .service
        .update_relationship(
            USER,
            created.id,
            &UpdateRelationshipInput {
                notes: Some("prefers evening calls".to_owned()),
                ..UpdateRelationshipInput::default()
            },
        )
        .await
        .unwrap();
    assert_eq!(updated.notes.as_deref(), Some("prefers evening calls"));

    let cleared = h
        .service
        .update_relationship(
            USER,
            created.id,
            &UpdateRelationshipInput {
                notes: Some(String::new()),
                ..UpdateRelationshipInput::default()
            },
        )
        .await
        .unwrap();
    assert_eq!(cleared.notes, None);
    assert_eq!(
        h.relationships
            .find(USER, created.id)
            .await
            .unwrap()
            .unwrap()
            .notes_encrypted,
        None
    );
}

#[tokio::test]
async fn zakat_hawl_reads_exact_finance_decimals_through_port() {
    let h = harness_with((dec("350000.0000"), dec("120000.5000")), Vec::new());
    let report = h
        .service
        .zakat_hawl(USER, day(2026, 1, 1), dec("100000.0000"), day(2026, 12, 21))
        .await
        .unwrap();
    assert!(report.hawl_complete);
    assert_eq!(report.completion_date, day(2026, 12, 21));
    assert_eq!(report.days_remaining, 0);
    assert_eq!(report.zakatable.liquid_cash, dec("350000.0000"));
    assert_eq!(report.zakatable.semi_liquid, dec("120000.5000"));
    assert_eq!(report.net_zakatable, dec("470000.5000"));
    assert_eq!(report.zakat_due, Some(dec("11750.0125")));
    assert_eq!(report.zakat_rate, dec("0.025"));

    let before = h
        .service
        .zakat_hawl(USER, day(2026, 1, 1), dec("100000.0000"), day(2026, 12, 20))
        .await
        .unwrap();
    assert!(!before.hawl_complete);
    assert_eq!(before.days_remaining, 1);
    assert_eq!(before.zakat_due, None);

    assert!(h
        .service
        .zakat_hawl(USER, day(2026, 1, 1), Decimal::ZERO, day(2026, 12, 21))
        .await
        .is_err());
}

#[tokio::test]
async fn prayer_analytics_joins_logs_with_bedtimes_and_returns_rates_only() {
    // Night of Dec 15 (Fajr morning Dec 16): slept at 01:30 → late, Fajr missed.
    // Night of Dec 14 (Fajr morning Dec 15): slept at 00:30 → not late, Fajr ontime.
    let h = harness_with(
        (Decimal::ZERO, Decimal::ZERO),
        vec![instant(2026, 12, 14, 23, 30), instant(2026, 12, 16, 1, 30)],
    );
    let log_evt =
        |name: PrayerName, status: PrayerLogStatus, date: NaiveDate, key: &str| NewPrayerLog {
            date,
            prayer_name: name,
            status,
            client_event_id: key.to_owned(),
        };
    for new in [
        log_evt(
            PrayerName::Fajr,
            PrayerLogStatus::Ontime,
            day(2026, 12, 15),
            "a",
        ),
        log_evt(
            PrayerName::Dhuhr,
            PrayerLogStatus::Congregation,
            day(2026, 12, 15),
            "b",
        ),
        log_evt(
            PrayerName::Fajr,
            PrayerLogStatus::Missed,
            day(2026, 12, 16),
            "c",
        ),
    ] {
        h.service.log_prayer(USER, &new).await.unwrap();
    }
    let analytics = h
        .service
        .prayer_analytics(USER, 7, day(2026, 12, 16))
        .await
        .unwrap();
    assert_eq!(analytics.from, day(2026, 12, 10));
    assert_eq!(analytics.to, day(2026, 12, 16));
    assert_eq!(analytics.heat_strip.len(), 7);
    let dec_15 = analytics
        .heat_strip
        .iter()
        .find(|day_counts| day_counts.date == day(2026, 12, 15))
        .unwrap();
    assert_eq!(dec_15.performed, 2);
    assert_eq!(dec_15.missed, 0);
    let dec_16 = analytics
        .heat_strip
        .iter()
        .find(|day_counts| day_counts.date == day(2026, 12, 16))
        .unwrap();
    assert_eq!(dec_16.performed, 0);
    assert_eq!(dec_16.missed, 1);

    let correlation = &analytics.correlation;
    assert_eq!(correlation.paired_days, 2);
    assert_eq!(correlation.late_bedtime_days, 1);
    assert_eq!(correlation.fajr_missed_on_late_days, 1);
    assert_eq!(
        correlation.fajr_missed_rate_on_late_days,
        Some(dec("100.00"))
    );
    assert_eq!(correlation.fajr_missed_other_days, 0);
    assert_eq!(correlation.fajr_missed_rate_other_days, Some(dec("0.00")));
    assert_eq!(analytics.fajr_logged_days, 2);

    assert!(h
        .service
        .prayer_analytics(USER, 0, day(2026, 12, 16))
        .await
        .is_err());
}

#[tokio::test]
async fn tiny_habits_returns_the_doc_02_presets() {
    let h = harness_with((Decimal::ZERO, Decimal::ZERO), Vec::new());
    let presets = h.service.tiny_habits();
    assert_eq!(presets.len(), 2);
    assert!(presets
        .iter()
        .any(|preset| preset.key == "quran_after_fajr"));
    assert!(presets
        .iter()
        .any(|preset| preset.key == "morning_adhkar_after_breakfast"));
}

#[tokio::test]
async fn relationships_are_tenant_isolated() {
    let h = harness_with((Decimal::ZERO, Decimal::ZERO), Vec::new());
    let created = h
        .service
        .create_relationship(
            USER,
            &NewRelationshipInput {
                name: "Mama".to_owned(),
                ring: Ring::Household,
                cadence_days: Some(1),
                notes: None,
                communication_style: None,
            },
        )
        .await
        .unwrap();
    assert!(matches!(
        h.service.get_relationship(OTHER_USER, created.id).await,
        Err(SpiritualError::NotFound(_))
    ));
    assert!(matches!(
        h.service.delete_relationship(OTHER_USER, created.id).await,
        Err(SpiritualError::NotFound(_))
    ));
    assert!(matches!(
        h.service.list_interactions(OTHER_USER, created.id).await,
        Err(SpiritualError::NotFound(_))
    ));
    assert!(matches!(
        h.service
            .log_interaction(
                OTHER_USER,
                &NewInteraction {
                    relationship_id: created.id,
                    interaction_type: InteractionType::Message,
                    occurred_at: instant(2026, 12, 16, 12, 0),
                    summary: None,
                    client_event_id: None,
                },
            )
            .await,
        Err(SpiritualError::NotFound(_))
    ));
    assert!(h
        .service
        .list_relationships(OTHER_USER)
        .await
        .unwrap()
        .is_empty());
    assert!(h
        .service
        .prayer_range(OTHER_USER, day(2026, 12, 1), day(2026, 12, 31))
        .await
        .unwrap()
        .is_empty());
    // Prayer logs for one user never leak into another's range.
    h.service
        .log_prayer(
            USER,
            &NewPrayerLog {
                date: day(2026, 12, 16),
                prayer_name: PrayerName::Fajr,
                status: PrayerLogStatus::Ontime,
                client_event_id: "user-only".to_owned(),
            },
        )
        .await
        .unwrap();
    assert!(h
        .prayer_logs
        .range(OTHER_USER, day(2026, 12, 1), day(2026, 12, 31))
        .await
        .unwrap()
        .is_empty());
}

#[tokio::test]
async fn cadence_board_orders_breached_first_and_validates_inputs() {
    let h = harness_with((Decimal::ZERO, Decimal::ZERO), Vec::new());
    let now = instant(2026, 12, 16, 12, 0);
    assert!(h
        .service
        .create_relationship(
            USER,
            &NewRelationshipInput {
                name: "  ".to_owned(),
                ring: Ring::Household,
                cadence_days: None,
                notes: None,
                communication_style: None,
            },
        )
        .await
        .is_err());
    assert!(h
        .service
        .create_relationship(
            USER,
            &NewRelationshipInput {
                name: "Mama".to_owned(),
                ring: Ring::Household,
                cadence_days: Some(0),
                notes: None,
                communication_style: None,
            },
        )
        .await
        .is_err());
    let ok_rel = h
        .service
        .create_relationship(
            USER,
            &NewRelationshipInput {
                name: "Mama".to_owned(),
                ring: Ring::Household,
                cadence_days: Some(1),
                notes: None,
                communication_style: None,
            },
        )
        .await
        .unwrap();
    h.service
        .log_interaction(
            USER,
            &NewInteraction {
                relationship_id: ok_rel.id,
                interaction_type: InteractionType::Visit,
                occurred_at: now,
                summary: None,
                client_event_id: None,
            },
        )
        .await
        .unwrap();
    h.relationships.seed(
        USER,
        breach_record(
            Uuid::new_v4(),
            Ring::CloseKin,
            Some(7),
            Some(now - Duration::days(10)),
        ),
    );
    let board = h.service.cadence_board(USER, now).await.unwrap();
    assert_eq!(board.len(), 2);
    assert_eq!(board[0].status, FloorStatus::Breached);
    assert_eq!(board[0].days_overdue, 3);
    assert_eq!(board[1].status, FloorStatus::Ok);
    assert_eq!(board[1].relationship.name, "Mama");
}

#[tokio::test]
async fn duplicate_logs_for_the_same_prayer_count_once_in_analytics() {
    let h = harness_with((Decimal::ZERO, Decimal::ZERO), Vec::new());
    let date = day(2026, 12, 16);
    for (status, key) in [
        (PrayerLogStatus::Late, "evt-late"),
        (PrayerLogStatus::Missed, "evt-missed"),
        (PrayerLogStatus::Congregation, "evt-congregation"),
    ] {
        h.service
            .log_prayer(
                USER,
                &NewPrayerLog {
                    date,
                    prayer_name: PrayerName::Fajr,
                    status,
                    client_event_id: key.to_owned(),
                },
            )
            .await
            .unwrap();
    }
    let analytics = h.service.prayer_analytics(USER, 1, date).await.unwrap();
    let today = &analytics.heat_strip[0];
    assert_eq!(today.performed, 1);
    assert_eq!(today.missed, 0);
    assert_eq!(analytics.fajr_logged_days, 1);
    assert_eq!(analytics.correlation.paired_days, 0);
}

#[tokio::test]
async fn prayer_summary_folds_latest_state_per_day_and_prayer() {
    let h = harness_with((Decimal::ZERO, Decimal::ZERO), Vec::new());
    let logs = [
        (
            day(2026, 12, 16),
            PrayerName::Fajr,
            PrayerLogStatus::Congregation,
        ),
        (day(2026, 12, 17), PrayerName::Fajr, PrayerLogStatus::Late),
        (
            day(2026, 12, 17),
            PrayerName::Dhuhr,
            PrayerLogStatus::Missed,
        ),
    ];
    for (index, (date, prayer_name, status)) in logs.into_iter().enumerate() {
        h.service
            .log_prayer(
                USER,
                &NewPrayerLog {
                    date,
                    prayer_name,
                    status,
                    client_event_id: format!("summary-{index}"),
                },
            )
            .await
            .unwrap();
    }
    let summary = h
        .service
        .prayer_summary(USER, day(2026, 12, 16), day(2026, 12, 17))
        .await
        .unwrap();
    assert_eq!(summary.total_logs, 3);
    assert_eq!(summary.performed, 2);
    assert_eq!(summary.missed, 1);
    assert_eq!(summary.prayers.len(), 5);
    let fajr = summary
        .prayers
        .iter()
        .find(|entry| entry.prayer_name == PrayerName::Fajr)
        .unwrap();
    assert_eq!(fajr.performed, 2);
    assert_eq!(fajr.missed, 0);
    assert_eq!(fajr.latest_status, Some(PrayerLogStatus::Late));
    assert_eq!(fajr.last_logged_date, Some(day(2026, 12, 17)));
    let dhuhr = summary
        .prayers
        .iter()
        .find(|entry| entry.prayer_name == PrayerName::Dhuhr)
        .unwrap();
    assert_eq!(dhuhr.performed, 0);
    assert_eq!(dhuhr.missed, 1);
    assert_eq!(dhuhr.latest_status, Some(PrayerLogStatus::Missed));
    assert!(h
        .service
        .prayer_summary(USER, day(2026, 12, 17), day(2026, 12, 16))
        .await
        .is_err());
}
