//! AES-256-GCM field cipher for relationship care notes (TASK-401,
//! Doc 02 §6.3-3).
//!
//! Each note is encrypted with a random 96-bit nonce and stored in
//! `relationships.notes_encrypted` as `nonce || ciphertext || GCM tag`.
//! Decryption failures (tamper / truncation) are typed
//! `SpiritualError::NotesCorrupt` errors — never panics — and plaintext notes
//! are never logged.

use aes_gcm::aead::{rand_core::RngCore, Aead, OsRng};
use aes_gcm::{Aes256Gcm, Key, KeyInit, Nonce};
use lifeos_application::spiritual_relations::ports::NoteCipher;
use lifeos_application::spiritual_relations::SpiritualError;

const NONCE_LEN: usize = 12;

/// AES-256-GCM note cipher built from a 32-byte master key (the existing
/// `vault_key` setting, never a new secret store).
pub struct AesGcmNoteCipher {
    cipher: Aes256Gcm,
}

impl AesGcmNoteCipher {
    /// Builds the cipher from a 32-byte key.
    #[must_use]
    pub fn new(key_bytes: [u8; 32]) -> Self {
        let key = Key::<Aes256Gcm>::from(key_bytes);
        Self {
            cipher: Aes256Gcm::new(&key),
        }
    }
}

impl NoteCipher for AesGcmNoteCipher {
    fn encrypt(&self, plaintext: &str) -> Result<Vec<u8>, SpiritualError> {
        let mut nonce_bytes = [0u8; NONCE_LEN];
        OsRng.fill_bytes(&mut nonce_bytes);
        let nonce = Nonce::from_slice(&nonce_bytes);
        let ciphertext = self
            .cipher
            .encrypt(nonce, plaintext.as_bytes())
            .map_err(|_| SpiritualError::store("care note encryption failed"))?;
        let mut blob = Vec::with_capacity(NONCE_LEN + ciphertext.len());
        blob.extend_from_slice(&nonce_bytes);
        blob.extend_from_slice(&ciphertext);
        Ok(blob)
    }

    fn decrypt(&self, blob: &[u8]) -> Result<String, SpiritualError> {
        if blob.len() <= NONCE_LEN {
            return Err(SpiritualError::NotesCorrupt);
        }
        let (nonce_bytes, ciphertext) = blob.split_at(NONCE_LEN);
        let nonce = Nonce::from_slice(nonce_bytes);
        let plaintext = self
            .cipher
            .decrypt(nonce, ciphertext)
            .map_err(|_| SpiritualError::NotesCorrupt)?;
        String::from_utf8(plaintext).map_err(|_| SpiritualError::NotesCorrupt)
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::{AesGcmNoteCipher, NoteCipher, NONCE_LEN};
    use lifeos_application::spiritual_relations::SpiritualError;

    #[test]
    fn note_cipher_round_trip_and_tampered_ciphertext_fails() {
        let cipher = AesGcmNoteCipher::new([7u8; 32]);
        let plaintext = "prefers evening calls — أمي تحب الاتصال مساءً";
        let blob = cipher.encrypt(plaintext).unwrap();
        assert_ne!(blob, plaintext.as_bytes().to_vec());
        assert_eq!(cipher.decrypt(&blob).unwrap(), plaintext);

        // A fresh nonce per encryption means identical notes differ on disk.
        let second = cipher.encrypt(plaintext).unwrap();
        assert_ne!(blob, second);

        let mut tampered = blob.clone();
        let last = tampered.len() - 1;
        tampered[last] ^= 0xFF;
        assert!(matches!(
            cipher.decrypt(&tampered),
            Err(SpiritualError::NotesCorrupt)
        ));
        assert!(matches!(
            cipher.decrypt(&[0u8; 4]),
            Err(SpiritualError::NotesCorrupt)
        ));
        assert!(matches!(
            cipher.decrypt(&[0u8; NONCE_LEN]),
            Err(SpiritualError::NotesCorrupt)
        ));

        // A different key cannot decrypt the blob.
        let other = AesGcmNoteCipher::new([8u8; 32]);
        assert!(matches!(
            other.decrypt(&blob),
            Err(SpiritualError::NotesCorrupt)
        ));
    }
}
