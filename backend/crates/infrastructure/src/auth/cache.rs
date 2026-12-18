//! Redis-backed fixed-window rate limiting and single-use pairing codes.

use async_trait::async_trait;
use lifeos_application::auth::{AuthError, PairingSession, PairingStore, RateLimiter};
use uuid::Uuid;

fn redis_error(_error: &redis::RedisError) -> AuthError {
    AuthError::Store("cache failure".to_owned())
}

/// Valkey/Redis fixed-window limiter (`INCR` + `EXPIRE` atomically).
pub struct RedisRateLimiter {
    client: redis::Client,
}

impl RedisRateLimiter {
    /// Wraps a Redis client.
    #[must_use]
    pub fn new(client: redis::Client) -> Self {
        Self { client }
    }
}

const LIMIT_SCRIPT: &str = "local c = redis.call('INCR', KEYS[1]) \
     if c == 1 then redis.call('EXPIRE', KEYS[1], ARGV[1]) end \
     return c";

#[async_trait]
impl RateLimiter for RedisRateLimiter {
    async fn allow(&self, key: &str, max: u32, window_secs: u64) -> Result<bool, AuthError> {
        let mut connection = self
            .client
            .get_multiplexed_async_connection()
            .await
            .map_err(|error| redis_error(&error))?;
        let count: i64 = redis::Script::new(LIMIT_SCRIPT)
            .key(key)
            .arg(window_secs)
            .invoke_async(&mut connection)
            .await
            .map_err(|error| redis_error(&error))?;
        Ok(u32::try_from(count).unwrap_or(u32::MAX) <= max)
    }
}

/// Valkey/Redis pairing sessions with a TTL and single-use code.
pub struct RedisPairingStore {
    client: redis::Client,
}

impl RedisPairingStore {
    /// Wraps a Redis client.
    #[must_use]
    pub fn new(client: redis::Client) -> Self {
        Self { client }
    }
}

fn session_key(session_id: Uuid) -> String {
    format!("pair:session:{session_id}")
}

fn code_key(code_hash: &str) -> String {
    format!("pair:code:{code_hash}")
}

#[async_trait]
impl PairingStore for RedisPairingStore {
    async fn put_session(
        &self,
        session: &PairingSession,
        code_hash: &str,
        ttl_secs: u64,
    ) -> Result<bool, AuthError> {
        let mut connection = self
            .client
            .get_multiplexed_async_connection()
            .await
            .map_err(|error| redis_error(&error))?;
        let payload = serde_json::to_string(session)
            .map_err(|_error| AuthError::Store("pairing session encode failure".to_owned()))?;
        let _: () = redis::cmd("SET")
            .arg(session_key(session.session_id))
            .arg(&payload)
            .arg("EX")
            .arg(ttl_secs)
            .query_async(&mut connection)
            .await
            .map_err(|error| redis_error(&error))?;
        // NX: never overwrite another live session's code on a 6-digit collision.
        let inserted: Option<String> = redis::cmd("SET")
            .arg(code_key(code_hash))
            .arg(session.session_id.to_string())
            .arg("EX")
            .arg(ttl_secs)
            .arg("NX")
            .query_async(&mut connection)
            .await
            .map_err(|error| redis_error(&error))?;
        if inserted.is_none() {
            let _: () = redis::cmd("DEL")
                .arg(session_key(session.session_id))
                .query_async(&mut connection)
                .await
                .map_err(|error| redis_error(&error))?;
            return Ok(false);
        }
        Ok(true)
    }

    async fn find_session(&self, session_id: Uuid) -> Result<Option<PairingSession>, AuthError> {
        let mut connection = self
            .client
            .get_multiplexed_async_connection()
            .await
            .map_err(|error| redis_error(&error))?;
        let payload: Option<String> = redis::cmd("GET")
            .arg(session_key(session_id))
            .query_async(&mut connection)
            .await
            .map_err(|error| redis_error(&error))?;
        match payload {
            Some(text) => serde_json::from_str(&text)
                .map(Some)
                .map_err(|_error| AuthError::Store("pairing session decode failure".to_owned())),
            None => Ok(None),
        }
    }

    async fn peek_code(&self, code_hash: &str) -> Result<Option<Uuid>, AuthError> {
        let mut connection = self
            .client
            .get_multiplexed_async_connection()
            .await
            .map_err(|error| redis_error(&error))?;
        let value: Option<String> = redis::cmd("GET")
            .arg(code_key(code_hash))
            .query_async(&mut connection)
            .await
            .map_err(|error| redis_error(&error))?;
        Ok(value.and_then(|text| Uuid::parse_str(&text).ok()))
    }

    async fn take_code(&self, code_hash: &str) -> Result<Option<Uuid>, AuthError> {
        let mut connection = self
            .client
            .get_multiplexed_async_connection()
            .await
            .map_err(|error| redis_error(&error))?;
        let value: Option<String> = redis::cmd("GETDEL")
            .arg(code_key(code_hash))
            .query_async(&mut connection)
            .await
            .map_err(|error| redis_error(&error))?;
        Ok(value.and_then(|text| Uuid::parse_str(&text).ok()))
    }
}
