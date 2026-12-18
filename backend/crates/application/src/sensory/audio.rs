//! Zero-retention in-memory raw audio buffer (Doc 03 §5 Stage 5).

use std::collections::HashMap;
use std::sync::Mutex;

use async_trait::async_trait;
use uuid::Uuid;

use super::ports::RawAudioBuffer;

/// Ephemeral RAM-only audio chunk buffer keyed by `(user, device, sequence)`.
#[derive(Debug, Default)]
pub struct InMemoryRawAudioBuffer {
    entries: Mutex<HashMap<(Uuid, Uuid, String), usize>>,
}

impl InMemoryRawAudioBuffer {
    /// Creates an empty buffer.
    #[must_use]
    pub fn new() -> Self {
        Self::default()
    }
}

#[async_trait]
impl RawAudioBuffer for InMemoryRawAudioBuffer {
    async fn store(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        sequence_id: &str,
        chunks: &[Vec<u8>],
    ) -> usize {
        let bytes: usize = chunks.iter().map(Vec::len).sum();
        if bytes == 0 {
            return 0;
        }
        let mut entries = self
            .entries
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        entries.insert((user_id, device_id, sequence_id.to_owned()), bytes);
        bytes
    }

    async fn wipe_sequence(&self, user_id: Uuid, device_id: Uuid, sequence_id: &str) -> usize {
        let mut entries = self
            .entries
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        entries
            .remove(&(user_id, device_id, sequence_id.to_owned()))
            .unwrap_or(0)
    }

    async fn wipe_user(&self, user_id: Uuid) -> usize {
        let mut entries = self
            .entries
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        let keys: Vec<(Uuid, Uuid, String)> = entries
            .keys()
            .filter(|(owner, _, _)| *owner == user_id)
            .cloned()
            .collect();
        let mut wiped = 0;
        for key in keys {
            wiped += entries.remove(&key).unwrap_or(0);
        }
        wiped
    }

    async fn buffered_bytes(&self, user_id: Uuid) -> usize {
        let entries = self
            .entries
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        entries
            .iter()
            .filter(|((owner, _, _), _)| *owner == user_id)
            .map(|(_, bytes)| *bytes)
            .sum()
    }
}
