//! Auth adapters: SQLx account store and Argon2id/Ed25519 primitives.

pub mod cache;
pub mod config;
pub mod crypto;
pub mod email;
pub mod store;

pub use cache::{RedisPairingStore, RedisRateLimiter};
pub use config::AuthSettings;
pub use crypto::{Argon2Hasher, Ed25519Issuer};
pub use email::{EmailProvider, HttpEmailSender, LoggingEmailSender};
pub use store::PgAuthStore;
