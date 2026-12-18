//! SQLx implementation of the auth persistence port (Doc 06 §2.4).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::auth::{
    AuthError, AuthStore, DeviceRecord, RefreshTokenRecord, UserRecord,
};
use sqlx::{PgPool, Row};
use uuid::Uuid;

/// Postgres-backed [`AuthStore`].
pub struct PgAuthStore {
    pool: PgPool,
}

impl PgAuthStore {
    /// Wraps a connection pool.
    #[must_use]
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// Persistence failures are logged here and never echoed to clients.
fn store_error(error: &sqlx::Error) -> AuthError {
    tracing::error!(error = %error, "auth store failure");
    AuthError::Store("persistence failure".to_owned())
}

fn decode_error(error: &sqlx::Error) -> AuthError {
    tracing::error!(error = %error, "auth row decode failure");
    AuthError::Store("row decode failure".to_owned())
}

fn row_to_user(row: &sqlx::postgres::PgRow) -> Result<UserRecord, AuthError> {
    Ok(UserRecord {
        id: row.try_get("id").map_err(|error| decode_error(&error))?,
        email: row.try_get("email").map_err(|error| decode_error(&error))?,
        password_hash: row
            .try_get("password_hash_argon2id")
            .map_err(|error| decode_error(&error))?,
        display_name: row
            .try_get("display_name")
            .map_err(|error| decode_error(&error))?,
        timezone: row
            .try_get("timezone")
            .map_err(|error| decode_error(&error))?,
        locale: row
            .try_get("locale")
            .map_err(|error| decode_error(&error))?,
    })
}

fn row_to_token(row: &sqlx::postgres::PgRow) -> Result<RefreshTokenRecord, AuthError> {
    let expires_at: DateTime<Utc> = row
        .try_get("expires_at")
        .map_err(|error| decode_error(&error))?;
    Ok(RefreshTokenRecord {
        user_id: row
            .try_get("user_id")
            .map_err(|error| decode_error(&error))?,
        family_id: row
            .try_get("family_id")
            .map_err(|error| decode_error(&error))?,
        token_hash: row
            .try_get("token_hash")
            .map_err(|error| decode_error(&error))?,
        device_id: row
            .try_get("device_id")
            .map_err(|error| decode_error(&error))?,
        expires_at,
        revoked_at: row
            .try_get("revoked_at")
            .map_err(|error| decode_error(&error))?,
    })
}

#[async_trait]
impl AuthStore for PgAuthStore {
    async fn create_user(
        &self,
        email: &str,
        password_hash: &str,
        display_name: Option<&str>,
    ) -> Result<UserRecord, AuthError> {
        let row = sqlx::query(
            "INSERT INTO users (email, password_hash_argon2id, display_name) \
             VALUES ($1, $2, $3) \
             RETURNING id, email, password_hash_argon2id, display_name, timezone, locale",
        )
        .bind(email)
        .bind(password_hash)
        .bind(display_name)
        .fetch_one(&self.pool)
        .await
        .map_err(|error| match error {
            sqlx::Error::Database(database_error) if database_error.is_unique_violation() => {
                AuthError::EmailTaken
            }
            other => store_error(&other),
        })?;
        row_to_user(&row)
    }

    async fn find_user_by_email(&self, email: &str) -> Result<Option<UserRecord>, AuthError> {
        let row = sqlx::query(
            "SELECT id, email, password_hash_argon2id, display_name, timezone, locale \
             FROM users WHERE email = $1",
        )
        .bind(email)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        row.as_ref().map(row_to_user).transpose()
    }

    async fn find_user_by_id(&self, user_id: Uuid) -> Result<Option<UserRecord>, AuthError> {
        let row = sqlx::query(
            "SELECT id, email, password_hash_argon2id, display_name, timezone, locale \
             FROM users WHERE id = $1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        row.as_ref().map(row_to_user).transpose()
    }

    async fn user_exists(&self, user_id: Uuid) -> Result<bool, AuthError> {
        sqlx::query_scalar::<_, bool>("SELECT EXISTS(SELECT 1 FROM users WHERE id = $1)")
            .bind(user_id)
            .fetch_one(&self.pool)
            .await
            .map_err(|error| store_error(&error))
    }

    async fn insert_refresh_token(&self, record: &RefreshTokenRecord) -> Result<(), AuthError> {
        sqlx::query(
            "INSERT INTO refresh_tokens (user_id, family_id, token_hash, device_id, expires_at) \
             VALUES ($1, $2, $3, $4, $5)",
        )
        .bind(record.user_id)
        .bind(record.family_id)
        .bind(&record.token_hash)
        .bind(record.device_id)
        .bind(record.expires_at)
        .execute(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        Ok(())
    }

    async fn find_refresh_token(
        &self,
        token_hash: &str,
    ) -> Result<Option<RefreshTokenRecord>, AuthError> {
        // The unguessable hash is the credential itself: no user_id exists yet.
        let row = sqlx::query(
            "SELECT user_id, family_id, token_hash, device_id, expires_at, revoked_at \
             FROM refresh_tokens WHERE token_hash = $1",
        )
        .bind(token_hash)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        row.as_ref().map(row_to_token).transpose()
    }

    async fn rotate_refresh_token(
        &self,
        presented_hash: &str,
        new_hash: &str,
    ) -> Result<Option<(Uuid, Uuid)>, AuthError> {
        // One statement: revoke-and-insert is a compare-and-swap, so two
        // concurrent replays cannot both mint a live token (AC1). The family
        // expiry is carried forward verbatim — expiry is absolute, not sliding.
        let row = sqlx::query(
            "WITH rotated AS ( \
               UPDATE refresh_tokens SET revoked_at = NOW() \
               WHERE token_hash = $1 AND revoked_at IS NULL AND expires_at > NOW() \
               RETURNING user_id, family_id, device_id, expires_at \
             ) \
             INSERT INTO refresh_tokens (user_id, family_id, token_hash, device_id, expires_at) \
             SELECT user_id, family_id, $2, device_id, expires_at FROM rotated \
             RETURNING user_id, family_id",
        )
        .bind(presented_hash)
        .bind(new_hash)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        match row {
            Some(row) => Ok(Some((
                row.try_get("user_id")
                    .map_err(|error| decode_error(&error))?,
                row.try_get("family_id")
                    .map_err(|error| decode_error(&error))?,
            ))),
            None => Ok(None),
        }
    }

    async fn revoke_family(&self, user_id: Uuid, family_id: Uuid) -> Result<(), AuthError> {
        sqlx::query(
            "UPDATE refresh_tokens SET revoked_at = NOW() \
             WHERE user_id = $1 AND family_id = $2 AND revoked_at IS NULL",
        )
        .bind(user_id)
        .bind(family_id)
        .execute(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        Ok(())
    }

    async fn revoke_all_tokens(&self, user_id: Uuid) -> Result<(), AuthError> {
        sqlx::query(
            "UPDATE refresh_tokens SET revoked_at = NOW() \
             WHERE user_id = $1 AND revoked_at IS NULL",
        )
        .bind(user_id)
        .execute(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        Ok(())
    }

    async fn delete_user(&self, user_id: Uuid) -> Result<bool, AuthError> {
        let result = sqlx::query("DELETE FROM users WHERE id = $1")
            .bind(user_id)
            .execute(&self.pool)
            .await
            .map_err(|error| store_error(&error))?;
        Ok(result.rows_affected() > 0)
    }
    async fn replace_reset_code(
        &self,
        user_id: Uuid,
        code_hash: &str,
        expires_at: DateTime<Utc>,
    ) -> Result<(), AuthError> {
        sqlx::query("DELETE FROM password_reset_codes WHERE user_id = $1")
            .bind(user_id)
            .execute(&self.pool)
            .await
            .map_err(|error| store_error(&error))?;
        sqlx::query(
            "INSERT INTO password_reset_codes (user_id, code_hash, expires_at) \
             VALUES ($1, $2, $3)",
        )
        .bind(user_id)
        .bind(code_hash)
        .bind(expires_at)
        .execute(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        Ok(())
    }

    async fn find_reset_code(
        &self,
        user_id: Uuid,
        code_hash: &str,
    ) -> Result<Option<(DateTime<Utc>, i16)>, AuthError> {
        let row = sqlx::query(
            "SELECT expires_at, attempts FROM password_reset_codes \
             WHERE user_id = $1 AND code_hash = $2 ORDER BY created_at DESC LIMIT 1",
        )
        .bind(user_id)
        .bind(code_hash)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        row.map(|row| {
            Ok((
                row.try_get("expires_at")
                    .map_err(|error| decode_error(&error))?,
                row.try_get("attempts")
                    .map_err(|error| decode_error(&error))?,
            ))
        })
        .transpose()
    }

    async fn record_reset_attempt(&self, user_id: Uuid) -> Result<(), AuthError> {
        sqlx::query("UPDATE password_reset_codes SET attempts = attempts + 1 WHERE user_id = $1")
            .bind(user_id)
            .execute(&self.pool)
            .await
            .map_err(|error| store_error(&error))?;
        Ok(())
    }

    async fn clear_reset_codes(&self, user_id: Uuid) -> Result<(), AuthError> {
        sqlx::query("DELETE FROM password_reset_codes WHERE user_id = $1")
            .bind(user_id)
            .execute(&self.pool)
            .await
            .map_err(|error| store_error(&error))?;
        Ok(())
    }

    async fn update_password(&self, user_id: Uuid, password_hash: &str) -> Result<(), AuthError> {
        sqlx::query(
            "UPDATE users SET password_hash_argon2id = $2, updated_at = NOW() WHERE id = $1",
        )
        .bind(user_id)
        .bind(password_hash)
        .execute(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        Ok(())
    }

    async fn upsert_device(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        platform: &str,
        apns_token: Option<&str>,
    ) -> Result<(), AuthError> {
        let result = sqlx::query(
            "INSERT INTO devices (id, user_id, platform, apns_token, last_seen_at) \
             VALUES ($1, $2, $3, $4, NOW()) \
             ON CONFLICT (id) DO UPDATE SET \
               apns_token = COALESCE(EXCLUDED.apns_token, devices.apns_token), \
               last_seen_at = NOW() \
             WHERE devices.user_id = EXCLUDED.user_id",
        )
        .bind(device_id)
        .bind(user_id)
        .bind(platform)
        .bind(apns_token)
        .execute(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        if result.rows_affected() == 0 {
            // A device id already owned by another account is never hijackable.
            return Err(AuthError::InvalidToken);
        }
        Ok(())
    }

    async fn create_device(
        &self,
        user_id: Uuid,
        platform: &str,
        device_name: Option<&str>,
    ) -> Result<Uuid, AuthError> {
        sqlx::query_scalar(
            "INSERT INTO devices (user_id, platform, device_name, last_seen_at) \
             VALUES ($1, $2, $3, NOW()) RETURNING id",
        )
        .bind(user_id)
        .bind(platform)
        .bind(device_name)
        .fetch_one(&self.pool)
        .await
        .map_err(|error| store_error(&error))
    }

    async fn list_devices(&self, user_id: Uuid) -> Result<Vec<DeviceRecord>, AuthError> {
        let rows = sqlx::query(
            "SELECT id, device_name, platform, last_seen_at, revoked_at \
             FROM devices WHERE user_id = $1 \
             ORDER BY last_seen_at DESC NULLS LAST, created_at DESC",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        rows.iter()
            .map(|row| {
                Ok(DeviceRecord {
                    id: row.try_get("id").map_err(|e| decode_error(&e))?,
                    device_name: row.try_get("device_name").map_err(|e| decode_error(&e))?,
                    platform: row.try_get("platform").map_err(|e| decode_error(&e))?,
                    last_seen_at: row.try_get("last_seen_at").map_err(|e| decode_error(&e))?,
                    revoked_at: row.try_get("revoked_at").map_err(|e| decode_error(&e))?,
                })
            })
            .collect()
    }

    async fn rename_device(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        device_name: &str,
    ) -> Result<Option<DeviceRecord>, AuthError> {
        let row = sqlx::query(
            "UPDATE devices SET device_name = $3, updated_at = NOW() \
             WHERE id = $1 AND user_id = $2 AND revoked_at IS NULL \
             RETURNING id, device_name, platform, last_seen_at, revoked_at",
        )
        .bind(device_id)
        .bind(user_id)
        .bind(device_name)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        row.map(|row| {
            Ok(DeviceRecord {
                id: row.try_get("id").map_err(|e| decode_error(&e))?,
                device_name: row.try_get("device_name").map_err(|e| decode_error(&e))?,
                platform: row.try_get("platform").map_err(|e| decode_error(&e))?,
                last_seen_at: row.try_get("last_seen_at").map_err(|e| decode_error(&e))?,
                revoked_at: row.try_get("revoked_at").map_err(|e| decode_error(&e))?,
            })
        })
        .transpose()
    }

    async fn revoke_device(&self, user_id: Uuid, device_id: Uuid) -> Result<bool, AuthError> {
        let mut transaction = self.pool.begin().await.map_err(|e| store_error(&e))?;
        let updated = sqlx::query(
            "UPDATE devices SET revoked_at = COALESCE(revoked_at, NOW()), updated_at = NOW() \
             WHERE id = $1 AND user_id = $2",
        )
        .bind(device_id)
        .bind(user_id)
        .execute(&mut *transaction)
        .await
        .map_err(|error| store_error(&error))?;
        if updated.rows_affected() == 0 {
            return Ok(false);
        }
        sqlx::query(
            "UPDATE refresh_tokens SET revoked_at = NOW() \
             WHERE device_id = $1 AND user_id = $2 AND revoked_at IS NULL",
        )
        .bind(device_id)
        .bind(user_id)
        .execute(&mut *transaction)
        .await
        .map_err(|error| store_error(&error))?;
        transaction.commit().await.map_err(|e| store_error(&e))?;
        Ok(true)
    }

    async fn export_user_data(&self, user_id: Uuid) -> Result<serde_json::Value, AuthError> {
        let tables: Vec<String> = sqlx::query_scalar(
            "SELECT table_name::text FROM information_schema.columns \
             WHERE table_schema = 'public' AND column_name = 'user_id' \
               AND table_name NOT IN ('refresh_tokens', 'password_reset_codes', 'export_jobs') \
             ORDER BY table_name",
        )
        .fetch_all(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        let mut tables = tables;
        // The account row is keyed by id, not user_id; include it explicitly.
        tables.push("users".to_owned());
        let mut export = serde_json::Map::new();
        for table in tables {
            let (sql, key) = if table == "users" {
                (
                    "SELECT COALESCE(jsonb_agg(to_jsonb(t) - 'password_hash_argon2id'), \
                     '[]'::jsonb) FROM users t WHERE t.id = $1"
                        .to_owned(),
                    "users".to_owned(),
                )
            } else {
                (
                    format!(
                        "SELECT COALESCE(jsonb_agg(to_jsonb(t)), '[]'::jsonb) \
                         FROM {table} t WHERE t.user_id = $1"
                    ),
                    table,
                )
            };
            let value: serde_json::Value = sqlx::query_scalar(sqlx::AssertSqlSafe(sql))
                .bind(user_id)
                .fetch_one(&self.pool)
                .await
                .map_err(|error| store_error(&error))?;
            export.insert(key, value);
        }
        Ok(serde_json::Value::Object(export))
    }
}
