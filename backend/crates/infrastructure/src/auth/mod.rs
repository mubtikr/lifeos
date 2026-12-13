//! Auth adapters: SQLx account store and Argon2id/Ed25519 primitives.

pub mod config;
pub mod crypto;
pub mod store;

pub use config::AuthSettings;
pub use crypto::{Argon2Hasher, Ed25519Issuer};
pub use store::PgAuthStore;
