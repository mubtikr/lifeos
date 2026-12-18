//! Identity use-cases: first-party email + password sessions (Doc 06 §2.4).
//!
//! Ports live here; the SQLx and cryptographic adapters live in
//! `lifeos_infrastructure`, the HTTP surface in `lifeos_interface`.

pub mod ports;
pub mod service;

pub use ports::{
    AuthError, AuthStore, CredentialsHasher, DeviceRecord, EmailSender, PairingSession,
    PairingStore, RateLimiter, RefreshTokenRecord, TokenIssuer, UserRecord,
};
pub use service::{AuthService, PairConfirmOutcome, PairLookup, PairRequest, TokenPair};
