//! Repository ports, the note cipher, finance/sleep read ports and the domain
//! event publisher for Module 6 (Doc 06 §2.2 hexagonal boundaries).

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::spiritual_relations::{
    InteractionType, PrayerLog, PrayerLogStatus, PrayerName, Relationship, Ring, ZakatableAssets,
};
use uuid::Uuid;

use super::error::SpiritualError;

/// One new prayer log from an authenticated device (deduped on
/// `(user_id, client_event_id)` per the `prayer_logs` unique constraint).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewPrayerLog {
    /// Calendar day of the prayer.
    pub date: NaiveDate,
    /// Which of the five prayers.
    pub prayer_name: PrayerName,
    /// Execution state.
    pub status: PrayerLogStatus,
    /// Producer-generated dedup key.
    pub client_event_id: String,
}

/// Outcome of one idempotent prayer-log insert.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PrayerLogInsertOutcome {
    /// The stored row (the newly inserted or the replayed one).
    pub log: PrayerLog,
    /// True only for the call that actually inserted the row.
    pub persisted: bool,
}

/// Persists `prayer_logs`; every query is tenanted on `user_id`.
#[async_trait]
pub trait PrayerLogRepository: Send + Sync {
    /// Inserts one log idempotently; a replayed `client_event_id` returns the
    /// existing row with `persisted = false`.
    async fn insert(
        &self,
        user_id: Uuid,
        new: &NewPrayerLog,
    ) -> Result<PrayerLogInsertOutcome, SpiritualError>;

    /// Lists this user's logs inside `[from, to]`, ordered by date asc then
    /// creation asc.
    async fn range(
        &self,
        user_id: Uuid,
        from: NaiveDate,
        to: NaiveDate,
    ) -> Result<Vec<PrayerLog>, SpiritualError>;
}

/// One new `relationships` row with already-encrypted care notes.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewRelationshipRecord {
    /// Display name.
    pub name: String,
    /// Concentric ring.
    pub ring: Ring,
    /// Enforced cadence in days.
    pub cadence_days: Option<i32>,
    /// AES-256-GCM ciphertext (`nonce || ct+tag`), never plaintext.
    pub notes_encrypted: Option<Vec<u8>>,
    /// Preferred communication style.
    pub communication_style: Option<String>,
}

/// Partial update of one `relationships` row (`PATCH` semantics).
///
/// * `name` / `ring` / `communication_style`: `None` leaves untouched.
/// * `cadence_days`: `None` leaves untouched; `Some(None)` clears;
///   `Some(Some(days))` replaces.
/// * `notes_encrypted`: `None` leaves untouched; `Some(None)` clears;
///   `Some(Some(blob))` replaces.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct UpdateRelationshipRecord {
    /// New display name.
    pub name: Option<String>,
    /// New ring.
    pub ring: Option<Ring>,
    /// New cadence.
    pub cadence_days: Option<Option<i32>>,
    /// New encrypted notes.
    pub notes_encrypted: Option<Option<Vec<u8>>>,
    /// New communication style.
    pub communication_style: Option<String>,
}

/// Stored `relationships` row as kept in the database (ciphertext in, never
/// decrypted here).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RelationshipRecord {
    /// Primary key.
    pub id: Uuid,
    /// Display name.
    pub name: String,
    /// Concentric ring.
    pub ring: Ring,
    /// Enforced cadence in days.
    pub cadence_days: Option<i32>,
    /// Most recent logged touch instant.
    pub last_contact_at: Option<DateTime<Utc>>,
    /// AES-256-GCM ciphertext from `notes_encrypted`.
    pub notes_encrypted: Option<Vec<u8>>,
    /// Preferred communication style.
    pub communication_style: Option<String>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
}

/// Conversion from a stored record to the decrypted public view.
impl RelationshipRecord {
    /// Builds the public domain view, decrypting the care notes through
    /// `cipher` (tenant-safe: callers only pass records they already loaded
    /// tenanted).
    pub fn into_view(self, cipher: &dyn NoteCipher) -> Result<Relationship, SpiritualError> {
        let notes = match self.notes_encrypted {
            None => None,
            Some(blob) => Some(cipher.decrypt(&blob)?),
        };
        Ok(Relationship {
            id: self.id,
            name: self.name,
            ring: self.ring,
            cadence_days: self.cadence_days,
            last_contact_at: self.last_contact_at,
            notes,
            communication_style: self.communication_style,
            created_at: self.created_at,
            updated_at: self.updated_at,
        })
    }
}

/// Persists `relationships`; every query is tenanted on `user_id` except the
/// keyset system-maintenance page used by the daily Floor Guard scan.
#[async_trait]
pub trait RelationshipRepository: Send + Sync {
    /// Inserts one relationship row.
    async fn create(
        &self,
        user_id: Uuid,
        new: &NewRelationshipRecord,
    ) -> Result<RelationshipRecord, SpiritualError>;

    /// Lists this user's relationships ordered by name.
    async fn list(&self, user_id: Uuid) -> Result<Vec<RelationshipRecord>, SpiritualError>;

    /// Finds one relationship by id (tenancy-safe `None`).
    async fn find(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
    ) -> Result<Option<RelationshipRecord>, SpiritualError>;

    /// Applies a partial update and returns the stored row (`None` = not
    /// owned).
    async fn update(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
        changes: &UpdateRelationshipRecord,
    ) -> Result<Option<RelationshipRecord>, SpiritualError>;

    /// Deletes one relationship; `false` when it did not exist.
    async fn delete(&self, user_id: Uuid, relationship_id: Uuid) -> Result<bool, SpiritualError>;

    /// System-maintenance enumeration for the daily Floor Guard scan: one
    /// keyset page of guarded-ring rows (`household` / `close_kin`) ordered by
    /// `(user_id, id)` after `after`. Each returned row carries the `user_id`
    /// that owns it so every subsequent event/read stays tenanted.
    async fn list_floor_guarded_page(
        &self,
        after: Option<(Uuid, Uuid)>,
        limit: usize,
    ) -> Result<Vec<(Uuid, RelationshipRecord)>, SpiritualError>;
}

/// One new `relationship_interactions` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewInteraction {
    /// Owning relationship.
    pub relationship_id: Uuid,
    /// One-tap interaction type.
    pub interaction_type: InteractionType,
    /// When the interaction happened.
    pub occurred_at: DateTime<Utc>,
    /// Optional one-line context.
    pub summary: Option<String>,
}

/// Persists `relationship_interactions`; every query is tenanted on `user_id`.
#[async_trait]
pub trait RelationshipInteractionRepository: Send + Sync {
    /// Inserts the interaction and advances `relationships.last_contact_at`
    /// monotonically in one transaction. Returns `None` when the relationship
    /// is not owned by `user_id`.
    async fn insert_and_touch(
        &self,
        user_id: Uuid,
        new: &NewInteraction,
    ) -> Result<Option<RelationshipInteraction>, SpiritualError>;

    /// Lists interactions for one relationship, newest first.
    async fn list_for(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
    ) -> Result<Vec<RelationshipInteraction>, SpiritualError>;
}

pub use lifeos_domain::spiritual_relations::RelationshipInteraction;

/// Field cipher for encrypted care notes (AES-256-GCM in infrastructure).
pub trait NoteCipher: Send + Sync {
    /// Encrypts UTF-8 plaintext into `nonce || ciphertext+tag`.
    fn encrypt(&self, plaintext: &str) -> Result<Vec<u8>, SpiritualError>;
    /// Decrypts a stored blob, rejecting tampered or truncated ciphertext.
    fn decrypt(&self, blob: &[u8]) -> Result<String, SpiritualError>;
}

/// Read-only Module 4 Finance source for the Zakat Hawl Calculator.
#[async_trait]
pub trait ZakatSourcePort: Send + Sync {
    /// Exact decimal zakatable assets for this user, read from
    /// `accounts.balance` and liquid-tier `assets.market_value_median`.
    async fn zakatable_assets(&self, user_id: Uuid) -> Result<ZakatableAssets, SpiritualError>;
}

/// Read-only sleep telemetry source for the bedtime/Fajr correlation.
#[async_trait]
pub trait SleepSamplePort: Send + Sync {
    /// Sleep-stage sample instants (`sleep_stage_core/deep/rem`) inside
    /// `[from, to)`, ordered ascending.
    async fn sleep_stage_instants(
        &self,
        user_id: Uuid,
        from: DateTime<Utc>,
        to: DateTime<Utc>,
    ) -> Result<Vec<DateTime<Utc>>, SpiritualError>;
}

/// Domain events emitted by Module 6.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum SpiritualRelationsEvent {
    /// A first-degree / inner tie crossed into breached cadence (AC1).
    RelationshipFloorDipped {
        /// Breached relationship.
        relationship_id: Uuid,
        /// Display name.
        name: String,
        /// Contact ring.
        ring: Ring,
        /// Enforced cadence in days.
        cadence_days: Option<i32>,
        /// Days past cadence at the check instant.
        days_overdue: i64,
        /// Last logged touch, when any.
        last_contact_at: Option<DateTime<Utc>>,
        /// Instant of the floor check.
        checked_at: DateTime<Utc>,
    },
}

/// Publishes Module 6 domain events (`relationship.floor_dipped`).
#[async_trait]
pub trait SpiritualRelationsEventPublisher: Send + Sync {
    /// Publishes one event for `user_id`.
    async fn publish(&self, user_id: Uuid, event: SpiritualRelationsEvent);
}
