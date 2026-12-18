//! `/api/v1/ai/*` HTTP surface for the System 2 gateway and Future Self Coach
//! (TASK-404; Doc 04 §3, Doc 07 §6.4).

pub mod dto;
pub mod error;
pub mod routes;

pub use routes::{
    ai_routes, coach_chat, create_coach_thread, delete_coach_thread, get_quota,
    latest_weekly_review, list_coach_messages, list_coach_threads, morning_briefing,
    refresh_briefing, run_weekly_review,
};
