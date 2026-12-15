//! `/api/v1/highlights/*`, `/api/v1/memory-anchors*` (TASK-103A),
//! `/api/v1/telemetry/*` and `/api/v1/laser/*` (TASK-106) HTTP surface.

pub mod dto;
pub mod error;
pub mod laser_routes;
pub mod laser_sync;
pub mod routes;
pub mod telemetry_routes;

pub use laser_routes::laser_routes;
pub use laser_sync::HubLaserSyncBroadcaster;
pub use routes::time_focus_routes;
pub use telemetry_routes::telemetry_routes;
