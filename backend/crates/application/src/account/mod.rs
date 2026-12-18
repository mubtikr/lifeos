//! Account/settings/devices-adjacent use cases: preferences, exports, Grace
//! focus mode, quick captures, Today/Pulse aggregates (T-API-01).

pub mod ports;
pub mod service;

pub use ports::{
    AccountError, AccountStore, AnchorSnapshot, ExportJob, FocusSettings, HabitSnapshot,
    HighlightSnapshot, LatestExport, ModulesRecord, NewQuickCapture, NextUpItem, Preferences,
    QuickCapture, SummaryRecord, TodaySnapshot,
};
pub use service::{
    AccountService, ExportSummaryView, ModulesView, QuickCaptureCommand, SummaryView, TodayView,
    EXPORT_FORMAT, EXPORT_SCHEMA_VERSION,
};

#[cfg(test)]
mod tests;
