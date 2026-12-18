//! S3 SigV4 presigned-`PUT` signer for Memory Strip photos (task: Cloudflare
//! R2 presigned upload URLs).
//!
//! The same SigV4 presign works for Cloudflare R2 and the self-hosted,
//! S3-compatible Garage endpoint configured in `deploy/lifeos.env.example`
//! (`S3_ENDPOINT`, `S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY`, `S3_BUCKET`,
//! `S3_REGION`). No object bytes ever pass through this service.

use std::time::Duration;

use chrono::{DateTime, Utc};
use lifeos_application::time_focus::ports::{PhotoUploadSigner, SignedDownload, SignedUpload};
use lifeos_application::time_focus::TimeFocusError;
use rusty_s3::{Bucket, Credentials, S3Action, UrlStyle};

/// Configuration resolved from the `S3_*` environment keys.
#[derive(Debug, Clone)]
pub struct PhotoSignerConfig {
    /// S3-compatible endpoint base URL.
    pub endpoint: String,
    /// Access key id.
    pub access_key_id: String,
    /// Secret access key.
    pub secret_access_key: String,
    /// Bucket that holds Memory Strip photos.
    pub bucket: String,
    /// Signing region (Garage uses `garage`).
    pub region: String,
}

impl PhotoSignerConfig {
    /// Reads the config, returning `None` when no endpoint is configured.
    pub fn from_env() -> Result<Option<Self>, TimeFocusError> {
        let Some(endpoint) = non_empty_env("S3_ENDPOINT") else {
            return Ok(None);
        };
        let required = |key: &str| {
            non_empty_env(key).ok_or_else(|| {
                TimeFocusError::store(format!("{key} is required when S3_ENDPOINT is set"))
            })
        };
        Ok(Some(Self {
            endpoint,
            access_key_id: required("S3_ACCESS_KEY_ID")?,
            secret_access_key: required("S3_SECRET_ACCESS_KEY")?,
            bucket: non_empty_env("S3_BUCKET").unwrap_or_else(|| "lifeos".to_owned()),
            region: non_empty_env("S3_REGION").unwrap_or_else(|| "garage".to_owned()),
        }))
    }
}

fn non_empty_env(name: &str) -> Option<String> {
    std::env::var(name)
        .ok()
        .map(|value| value.trim().to_owned())
        .filter(|value| !value.is_empty())
}

/// Signs direct photo uploads against the configured S3-compatible bucket.
pub struct S3PhotoUploadSigner {
    bucket: Bucket,
    credentials: Credentials,
}

impl S3PhotoUploadSigner {
    /// Builds the signer from resolved configuration.
    pub fn new(config: PhotoSignerConfig) -> Result<Self, TimeFocusError> {
        let endpoint = config
            .endpoint
            .parse()
            .map_err(|error| TimeFocusError::store(format!("invalid S3_ENDPOINT: {error}")))?;
        let bucket = Bucket::new(endpoint, UrlStyle::Path, config.bucket, config.region)
            .map_err(|error| TimeFocusError::store(format!("invalid S3 bucket: {error}")))?;
        Ok(Self {
            bucket,
            credentials: Credentials::new(config.access_key_id, config.secret_access_key),
        })
    }

    /// Builds the signer from the environment, when configured.
    pub fn from_env() -> Result<Option<Self>, TimeFocusError> {
        PhotoSignerConfig::from_env()?.map(Self::new).transpose()
    }
}

impl PhotoUploadSigner for S3PhotoUploadSigner {
    fn sign_put(
        &self,
        photo_key: &str,
        _content_type: &str,
        expires_in: Duration,
    ) -> Result<SignedUpload, TimeFocusError> {
        let action = self.bucket.put_object(Some(&self.credentials), photo_key);
        let upload_url = action.sign(expires_in).to_string();
        let expires_at: DateTime<Utc> = Utc::now()
            + chrono::Duration::from_std(expires_in)
                .map_err(|error| TimeFocusError::store(format!("invalid TTL: {error}")))?;
        Ok(SignedUpload {
            upload_url,
            expires_at,
        })
    }

    fn sign_get(
        &self,
        photo_key: &str,
        expires_in: Duration,
    ) -> Result<SignedDownload, TimeFocusError> {
        let action = self.bucket.get_object(Some(&self.credentials), photo_key);
        let download_url = action.sign(expires_in).to_string();
        let expires_at: DateTime<Utc> = Utc::now()
            + chrono::Duration::from_std(expires_in)
                .map_err(|error| TimeFocusError::store(format!("invalid TTL: {error}")))?;
        Ok(SignedDownload {
            download_url,
            expires_at,
        })
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    fn signer() -> S3PhotoUploadSigner {
        S3PhotoUploadSigner::new(PhotoSignerConfig {
            endpoint: "https://s3.raqemi.com".to_owned(),
            access_key_id: "access".to_owned(),
            secret_access_key: "secret".to_owned(),
            bucket: "lifeos".to_owned(),
            region: "garage".to_owned(),
        })
        .expect("valid config")
    }

    #[test]
    fn presigned_put_urls_carry_the_bucket_key_and_signature() {
        let signed = signer()
            .sign_put(
                "memory-anchors/user/2026-12-14/photo.jpg",
                "image/jpeg",
                Duration::from_secs(900),
            )
            .expect("signed");
        assert!(signed
            .upload_url
            .starts_with("https://s3.raqemi.com/lifeos/memory-anchors/user/2026-12-14/"));
        assert!(signed.upload_url.contains("X-Amz-Signature="));
        assert!(signed.upload_url.contains("X-Amz-Expires=900"));
        assert!(signed.expires_at > Utc::now());
    }

    #[test]
    fn an_invalid_endpoint_is_a_configuration_error() {
        let result = S3PhotoUploadSigner::new(PhotoSignerConfig {
            endpoint: "not a url".to_owned(),
            access_key_id: "access".to_owned(),
            secret_access_key: "secret".to_owned(),
            bucket: "lifeos".to_owned(),
            region: "garage".to_owned(),
        });
        assert!(matches!(result, Err(TimeFocusError::Store(_))));
    }
}
