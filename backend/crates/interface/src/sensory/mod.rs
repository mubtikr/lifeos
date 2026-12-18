//! `/api/v1/sensory/*` surface: Ambient Sensory Bus (TASK-505A).

pub mod dto;
pub mod error;
pub mod events;
pub mod routes;

pub use events::HubSensoryEvents;
