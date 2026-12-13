//! Redis-backed fixed-window rate limiting and single-use pairing codes.

use async_trait::async_trait;
use lifeos_application::auth::{AuthError, RateLimiter};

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
