//! `relationships` repository for Module 6 (TASK-401, Doc 07 §2). Every
//! statement is tenanted on `user_id` except the keyset system-maintenance
//! page used by the daily Floor Guard scan (mirrors the habit scheduler page
//! pattern).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::spiritual_relations::ports::{
    NewRelationshipRecord, RelationshipRecord, RelationshipRepository, UpdateRelationshipRecord,
};
use lifeos_application::spiritual_relations::SpiritualError;
use lifeos_domain::spiritual_relations::Ring;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed relationships adapter. Care notes are stored/read as the
/// opaque `notes_encrypted BYTEA` ciphertext — encryption and decryption are
/// the service/cipher responsibility.
pub struct PgRelationshipRepository {
    pool: PgPool,
}

impl PgRelationshipRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct RelationshipRow {
    id: Uuid,
    name: String,
    ring: String,
    cadence_days: Option<i32>,
    last_contact_at: Option<DateTime<Utc>>,
    notes_encrypted: Option<Vec<u8>>,
    communication_style: Option<String>,
    created_at: DateTime<Utc>,
    updated_at: DateTime<Utc>,
}

#[derive(sqlx::FromRow)]
struct FloorGuardedRow {
    user_id: Uuid,
    id: Uuid,
    name: String,
    ring: String,
    cadence_days: Option<i32>,
    last_contact_at: Option<DateTime<Utc>>,
    notes_encrypted: Option<Vec<u8>>,
    communication_style: Option<String>,
    created_at: DateTime<Utc>,
    updated_at: DateTime<Utc>,
}

impl RelationshipRow {
    fn into_record(self) -> Result<RelationshipRecord, SpiritualError> {
        let ring = Ring::parse(&self.ring).ok_or_else(|| {
            SpiritualError::store(format!(
                "unknown relationship ring in storage: {}",
                self.ring
            ))
        })?;
        Ok(RelationshipRecord {
            id: self.id,
            name: self.name,
            ring,
            cadence_days: self.cadence_days,
            last_contact_at: self.last_contact_at,
            notes_encrypted: self.notes_encrypted,
            communication_style: self.communication_style,
            created_at: self.created_at,
            updated_at: self.updated_at,
        })
    }
}

impl FloorGuardedRow {
    fn into_pair(self) -> Result<(Uuid, RelationshipRecord), SpiritualError> {
        let user_id = self.user_id;
        let record = RelationshipRow {
            id: self.id,
            name: self.name,
            ring: self.ring,
            cadence_days: self.cadence_days,
            last_contact_at: self.last_contact_at,
            notes_encrypted: self.notes_encrypted,
            communication_style: self.communication_style,
            created_at: self.created_at,
            updated_at: self.updated_at,
        }
        .into_record()?;
        Ok((user_id, record))
    }
}

#[async_trait]
impl RelationshipRepository for PgRelationshipRepository {
    async fn create(
        &self,
        user_id: Uuid,
        new: &NewRelationshipRecord,
    ) -> Result<RelationshipRecord, SpiritualError> {
        let row: RelationshipRow = sqlx::query_as(
            "INSERT INTO relationships \
             (user_id, name, ring, cadence_days, notes_encrypted, communication_style) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6) \
             RETURNING id, name, ring, cadence_days, last_contact_at, \
             notes_encrypted, communication_style, created_at, updated_at",
        )
        .bind(user_id)
        .bind(&new.name)
        .bind(new.ring.as_str())
        .bind(new.cadence_days)
        .bind(&new.notes_encrypted)
        .bind(&new.communication_style)
        .fetch_one(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        row.into_record()
    }

    async fn list(&self, user_id: Uuid) -> Result<Vec<RelationshipRecord>, SpiritualError> {
        let rows: Vec<RelationshipRow> = sqlx::query_as(
            "SELECT id, name, ring, cadence_days, last_contact_at, \
             notes_encrypted, communication_style, created_at, updated_at \
             FROM relationships \
             WHERE user_id = $1::uuid ORDER BY name ASC, id ASC",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        rows.into_iter().map(RelationshipRow::into_record).collect()
    }

    async fn find(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
    ) -> Result<Option<RelationshipRecord>, SpiritualError> {
        let row: Option<RelationshipRow> = sqlx::query_as(
            "SELECT id, name, ring, cadence_days, last_contact_at, \
             notes_encrypted, communication_style, created_at, updated_at \
             FROM relationships \
             WHERE user_id = $1::uuid AND id = $2",
        )
        .bind(user_id)
        .bind(relationship_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        row.map(RelationshipRow::into_record).transpose()
    }

    async fn update(
        &self,
        user_id: Uuid,
        relationship_id: Uuid,
        changes: &UpdateRelationshipRecord,
    ) -> Result<Option<RelationshipRecord>, SpiritualError> {
        let set_cadence = changes.cadence_days.is_some();
        let cadence_value = changes.cadence_days.flatten();
        let set_notes = changes.notes_encrypted.is_some();
        let notes_value = changes.notes_encrypted.clone().flatten();
        let set_style = changes.communication_style.is_some();
        let style_value = changes.communication_style.clone().unwrap_or_default();
        let row: Option<RelationshipRow> = sqlx::query_as(
            "UPDATE relationships SET \
               name = COALESCE($3::text, name), \
               ring = COALESCE($4::text, ring), \
               cadence_days = CASE WHEN $5::boolean THEN $6::integer ELSE cadence_days END, \
               notes_encrypted = CASE WHEN $7::boolean THEN $8::bytea ELSE notes_encrypted END, \
               communication_style = CASE WHEN $9::boolean \
                 THEN NULLIF($10::text, '') ELSE communication_style END, \
               updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2 \
             RETURNING id, name, ring, cadence_days, last_contact_at, \
             notes_encrypted, communication_style, created_at, updated_at",
        )
        .bind(user_id)
        .bind(relationship_id)
        .bind(changes.name.as_deref())
        .bind(changes.ring.map(Ring::as_str))
        .bind(set_cadence)
        .bind(cadence_value)
        .bind(set_notes)
        .bind(notes_value)
        .bind(set_style)
        .bind(&style_value)
        .fetch_optional(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        row.map(RelationshipRow::into_record).transpose()
    }

    async fn delete(&self, user_id: Uuid, relationship_id: Uuid) -> Result<bool, SpiritualError> {
        let result = sqlx::query("DELETE FROM relationships WHERE user_id = $1::uuid AND id = $2")
            .bind(user_id)
            .bind(relationship_id)
            .execute(&self.pool)
            .await
            .map_err(SpiritualError::store)?;
        Ok(result.rows_affected() > 0)
    }

    async fn list_floor_guarded_page(
        &self,
        after: Option<(Uuid, Uuid)>,
        limit: usize,
    ) -> Result<Vec<(Uuid, RelationshipRecord)>, SpiritualError> {
        let limit = i64::try_from(limit)
            .map_err(|_| SpiritualError::Validation("page size too large".to_owned()))?;
        let (after_user, after_id) = match after {
            Some((user_id, relationship_id)) => (Some(user_id), Some(relationship_id)),
            None => (None, None),
        };
        let rows: Vec<FloorGuardedRow> = sqlx::query_as(
            "SELECT user_id, id, name, ring, cadence_days, last_contact_at, \
             notes_encrypted, communication_style, created_at, updated_at \
             FROM relationships \
             WHERE ring IN ('household', 'close_kin') \
               AND ($1::uuid IS NULL OR (user_id, id) > ($1::uuid, $2::uuid)) \
             ORDER BY user_id, id \
             LIMIT $3",
        )
        .bind(after_user)
        .bind(after_id)
        .bind(limit)
        .fetch_all(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        rows.into_iter().map(FloorGuardedRow::into_pair).collect()
    }
}
