//! Valkey Streams transport for domain events (Doc 07 §3.3).
//!
//! Producers `XADD` one `NotificationEvent` JSON per entry; the orchestrator
//! reads it with a consumer group, pushes an apalis job, then `XACK`s.

use std::collections::HashMap;

use lifeos_application::notifications::NotificationError;
use lifeos_domain::notifications::NotificationEvent;
use redis::{aio::MultiplexedConnection, RedisResult, Value as RedisValue};

/// Stream entry field carrying the `NotificationEvent` JSON.
pub const ENTRY_FIELD: &str = "event";

/// Valkey Streams publisher/consumer.
pub struct StreamsEventBus {
    connection: MultiplexedConnection,
    stream_key: String,
}

impl StreamsEventBus {
    /// Connects to Valkey and keeps the stream key.
    pub async fn connect(
        valkey_url: &str,
        stream_key: impl Into<String>,
    ) -> Result<Self, NotificationError> {
        let client = redis::Client::open(valkey_url)
            .map_err(|error| NotificationError::Stream(error.to_string()))?;
        let connection = client
            .get_multiplexed_async_connection()
            .await
            .map_err(|error| NotificationError::Stream(error.to_string()))?;
        Ok(Self {
            connection,
            stream_key: stream_key.into(),
        })
    }

    /// The stream key this bus publishes to and consumes from.
    #[must_use]
    pub fn stream_key(&self) -> &str {
        &self.stream_key
    }

    /// Creates the consumer group (idempotent; `BUSYGROUP` is ignored).
    pub async fn ensure_group(&self, group: &str) -> Result<(), NotificationError> {
        let mut connection = self.connection.clone();
        let result: RedisResult<()> = redis::cmd("XGROUP")
            .arg("CREATE")
            .arg(&self.stream_key)
            .arg(group)
            .arg("$")
            .arg("MKSTREAM")
            .query_async(&mut connection)
            .await;
        match result {
            Ok(()) => Ok(()),
            Err(error) if error.to_string().contains("BUSYGROUP") => Ok(()),
            Err(error) => Err(NotificationError::Stream(error.to_string())),
        }
    }

    /// Publishes one event and returns the stream entry id.
    pub async fn publish(&self, event: &NotificationEvent) -> Result<String, NotificationError> {
        let json = serde_json::to_string(event)
            .map_err(|error| NotificationError::Stream(error.to_string()))?;
        let mut connection = self.connection.clone();
        redis::cmd("XADD")
            .arg(&self.stream_key)
            .arg("*")
            .arg(ENTRY_FIELD)
            .arg(json)
            .query_async::<String>(&mut connection)
            .await
            .map_err(|error| NotificationError::Stream(error.to_string()))
    }

    /// Reads up to `count` new entries for `consumer`, blocking `block_ms`.
    pub async fn read(
        &self,
        group: &str,
        consumer: &str,
        count: usize,
        block_ms: usize,
    ) -> Result<Vec<(String, NotificationEvent)>, NotificationError> {
        let mut connection = self.connection.clone();
        let reply: RedisValue = redis::cmd("XREADGROUP")
            .arg("GROUP")
            .arg(group)
            .arg(consumer)
            .arg("COUNT")
            .arg(count)
            .arg("BLOCK")
            .arg(block_ms)
            .arg("STREAMS")
            .arg(&self.stream_key)
            .arg(">")
            .query_async(&mut connection)
            .await
            .map_err(|error| NotificationError::Stream(error.to_string()))?;
        Ok(parse_xread(reply))
    }

    /// Claims entries left pending by a dead consumer.
    pub async fn claim_stale(
        &self,
        group: &str,
        consumer: &str,
        min_idle_ms: u64,
        count: usize,
    ) -> Result<Vec<(String, NotificationEvent)>, NotificationError> {
        let mut connection = self.connection.clone();
        let reply: RedisValue = redis::cmd("XAUTOCLAIM")
            .arg(&self.stream_key)
            .arg(group)
            .arg(consumer)
            .arg(min_idle_ms)
            .arg("0-0")
            .arg("COUNT")
            .arg(count)
            .query_async(&mut connection)
            .await
            .map_err(|error| NotificationError::Stream(error.to_string()))?;
        Ok(parse_autoclaim(reply))
    }

    /// Acknowledges processed entries.
    pub async fn ack(&self, group: &str, ids: &[String]) -> Result<(), NotificationError> {
        if ids.is_empty() {
            return Ok(());
        }
        let mut connection = self.connection.clone();
        let mut command = redis::cmd("XACK");
        command.arg(&self.stream_key).arg(group);
        for id in ids {
            command.arg(id);
        }
        command
            .query_async::<i64>(&mut connection)
            .await
            .map_err(|error| NotificationError::Stream(error.to_string()))?;
        Ok(())
    }
}

fn parse_xread(reply: RedisValue) -> Vec<(String, NotificationEvent)> {
    // XREADGROUP: [[stream, [[id, [field, value, ...]], ...]], ...]
    let RedisValue::Array(streams) = reply else {
        return Vec::new();
    };
    let mut entries = Vec::new();
    for stream in streams {
        let RedisValue::Array(pair) = stream else {
            continue;
        };
        let Some(RedisValue::Array(ids)) = pair.get(1) else {
            continue;
        };
        entries.extend(parse_entries(ids));
    }
    entries
}

fn parse_autoclaim(reply: RedisValue) -> Vec<(String, NotificationEvent)> {
    // XAUTOCLAIM: [next-cursor, entries, deleted-ids]
    let RedisValue::Array(parts) = reply else {
        return Vec::new();
    };
    let Some(RedisValue::Array(entries)) = parts.get(1) else {
        return Vec::new();
    };
    parse_entries(entries)
}

fn parse_entries(entries: &[RedisValue]) -> Vec<(String, NotificationEvent)> {
    let mut parsed = Vec::new();
    for entry in entries {
        let RedisValue::Array(pair) = entry else {
            continue;
        };
        let Some(RedisValue::BulkString(id)) = pair.first() else {
            continue;
        };
        let Some(RedisValue::Array(fields)) = pair.get(1) else {
            continue;
        };
        let Ok(id) = String::from_utf8(id.clone()) else {
            continue;
        };
        let mut map = HashMap::new();
        let mut index = 0;
        while index + 1 < fields.len() {
            if let RedisValue::BulkString(key) = &fields[index] {
                if let Ok(key) = String::from_utf8(key.clone()) {
                    map.insert(key, fields[index + 1].clone());
                }
            }
            index += 2;
        }
        if let Some(event) = event_from_map(&map) {
            parsed.push((id, event));
        }
    }
    parsed
}

fn event_from_map(map: &HashMap<String, RedisValue>) -> Option<NotificationEvent> {
    let raw = map.get(ENTRY_FIELD)?;
    let json = match raw {
        RedisValue::BulkString(bytes) => String::from_utf8(bytes.clone()).ok()?,
        RedisValue::SimpleString(text) => text.clone(),
        _ => return None,
    };
    serde_json::from_str(&json).ok()
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::collections::HashMap;

    use chrono::{TimeZone, Utc};
    use lifeos_domain::notifications::{EventPayload, NotificationEvent};
    use redis::Value as RedisValue;
    use uuid::Uuid;

    use super::{event_from_map, parse_autoclaim, parse_xread, ENTRY_FIELD};

    fn sample() -> NotificationEvent {
        NotificationEvent {
            event_id: "evt-1".to_owned(),
            user_id: Uuid::nil(),
            occurred_at: Utc.with_ymd_and_hms(2026, 12, 14, 6, 0, 0).unwrap(),
            payload: EventPayload::ReadinessComputed { score: 62 },
        }
    }

    fn entry(event: &NotificationEvent) -> RedisValue {
        RedisValue::Array(vec![
            RedisValue::BulkString(b"1-0".to_vec()),
            RedisValue::Array(vec![
                RedisValue::BulkString(ENTRY_FIELD.as_bytes().to_vec()),
                RedisValue::BulkString(serde_json::to_vec(event).unwrap()),
            ]),
        ])
    }

    #[test]
    fn stream_entry_round_trips_the_typed_event() {
        let event = sample();
        let reply = RedisValue::Array(vec![RedisValue::Array(vec![
            RedisValue::BulkString(b"lifeos:events".to_vec()),
            RedisValue::Array(vec![entry(&event)]),
        ])]);
        let parsed = parse_xread(reply);
        assert_eq!(parsed, vec![("1-0".to_owned(), event)]);
    }

    #[test]
    fn autoclaim_entries_round_trip() {
        let event = sample();
        let reply = RedisValue::Array(vec![
            RedisValue::BulkString(b"0-0".to_vec()),
            RedisValue::Array(vec![entry(&event)]),
            RedisValue::Array(vec![]),
        ]);
        assert_eq!(parse_autoclaim(reply), vec![("1-0".to_owned(), event)]);
    }

    #[test]
    fn malformed_entries_are_ignored_instead_of_panicking() {
        let mut map = HashMap::new();
        map.insert(
            ENTRY_FIELD.to_owned(),
            RedisValue::BulkString(b"not json".to_vec()),
        );
        assert_eq!(event_from_map(&map), None);
        assert_eq!(event_from_map(&HashMap::new()), None);
        assert!(parse_xread(RedisValue::Nil).is_empty());
        assert!(parse_autoclaim(RedisValue::Int(0)).is_empty());
    }
}
