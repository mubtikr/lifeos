//! Redis-backed fixed-window rate limiting and single-use pairing codes.

use async_trait::async_trait;
use lifeos_application::auth::{AuthError, PairingStore, RateLimiter};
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

/// Valkey/Redis pairing codes with a TTL and single use.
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

#[async_trait]
impl PairingStore for RedisPairingStore {
    async fn put_code(
        &self,
        code_hash: &str,
        user_id: Uuid,
        ttl_secs: u64,
    ) -> Result<bool, AuthError> {
        let mut connection = self
            .client
            .get_multiplexed_async_connection()
            .await
            .map_err(|error| redis_error(&error))?;
        // NX: never overwrite another user's live code on a 6-digit collision.
        let inserted: Option<String> = redis::cmd("SET")
            .arg(format!("pair:{code_hash}"))
            .arg(user_id.to_string())
            .arg("EX")
            .arg(ttl_secs)
            .arg("NX")
            .query_async(&mut connection)
            .await
            .map_err(|error| redis_error(&error))?;
        Ok(inserted.is_some())
    }

    async fn take_code(&self, code_hash: &str) -> Result<Option<Uuid>, AuthError> {
        let mut connection = self
            .client
            .get_multiplexed_async_connection()
            .await
            .map_err(|error| redis_error(&error))?;
        let value: Option<String> = redis::cmd("GETDEL")
            .arg(format!("pair:{code_hash}"))
            .query_async(&mut connection)
            .await
            .map_err(|error| redis_error(&error))?;
        Ok(value.and_then(|text| Uuid::parse_str(&text).ok()))
    }
}
