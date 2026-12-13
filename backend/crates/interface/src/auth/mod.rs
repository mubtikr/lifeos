//! Auth HTTP surface: DTOs, JWT extractor, routes, RFC 7807 mapping.

pub mod dto;
pub mod error;
pub mod extract;
pub mod routes;

pub use extract::AuthUser;
pub use routes::routes as auth_routes;
