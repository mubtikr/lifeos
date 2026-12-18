//! Wire DTOs for the Horizon and War Room aggregate dashboards.

use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::time_focus::SummaryView;
use serde::Serialize;
use utoipa::ToSchema;

use crate::ai_orchestrator::dto::{BriefingDto, WeeklyReviewDto};
use crate::connectors::calendar::dto::CalendarTimelineResponse;
use crate::connectors::dto::{ExternalTaskDto, ExternalTaskMetaDto, WorkspaceDto};
use crate::spiritual_relations::dto::PrayerSummaryResponse;
use crate::time_focus::dto::{HighlightDto, LaserSessionDto, MemoryAnchorDto};

/// Focus breakdown shared by the Horizon and War Room day payloads.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, ToSchema)]
pub struct FocusBreakdownDto {
    /// The resolved calendar day (`YYYY-MM-DD`).
    pub date: NaiveDate,
    /// Deep Work seconds.
    pub deep_work_sec: i64,
    /// Work Maintenance seconds.
    pub work_maintenance_sec: i64,
    /// Drift seconds.
    pub drift_sec: i64,
    /// Unclassified seconds.
    pub other_sec: i64,
    /// Total tracked seconds.
    pub total_sec: i64,
    /// Weighted focus score `0..=100` (Deep Work 100%, Work Maintenance
    /// 50%); `null` when nothing was tracked for the day.
    pub focus_score: Option<u8>,
}

impl From<&SummaryView> for FocusBreakdownDto {
    fn from(view: &SummaryView) -> Self {
        Self {
            date: view.date,
            deep_work_sec: view.summary.deep_work_sec,
            work_maintenance_sec: view.summary.work_maintenance_sec,
            drift_sec: view.summary.drift_sec,
            other_sec: view.summary.other_sec,
            total_sec: view.summary.total_sec,
            focus_score: view.focus_score,
        }
    }
}

/// Counts feeding the Horizon queue badges.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, ToSchema)]
pub struct HorizonQueuesDto {
    /// Finance transactions waiting for 1-tap triage (`pending_review`).
    pub pending_triage: u64,
}

/// `GET /api/v1/horizon/dashboard` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct HorizonDashboardResponse {
    /// Generation instant.
    pub generated_at: DateTime<Utc>,
    /// The resolved calendar day (`YYYY-MM-DD`).
    pub date: NaiveDate,
    /// UTC offset in minutes used to bound the calendar day (east-positive).
    pub tz_offset_minutes: i32,
    /// Registered ClickUp workspaces, secrets redacted.
    pub connectors: Vec<WorkspaceDto>,
    /// Deduped calendar timeline for the local day.
    pub calendar: CalendarTimelineResponse,
    /// The day's Highlight, when locked.
    pub highlight: Option<HighlightDto>,
    /// Per-prayer summary for the day (all five prayers always present).
    pub prayer: PrayerSummaryResponse,
    /// Queue badge counts.
    pub queues: HorizonQueuesDto,
    /// Focus breakdown for the day.
    pub telemetry: FocusBreakdownDto,
    /// The live active Laser session, when one exists.
    pub laser: Option<LaserSessionDto>,
    /// Count of pending supervisor schedule proposals.
    pub proposals_count: u64,
}

/// One day of the War Room week strip.
#[derive(Debug, Serialize, ToSchema)]
pub struct WarRoomDayDto {
    /// The calendar day (`YYYY-MM-DD`).
    pub date: NaiveDate,
    /// Focus breakdown for the day.
    pub telemetry: FocusBreakdownDto,
    /// The day's Highlight, when locked.
    pub highlight: Option<HighlightDto>,
}

/// War Room inspector payload (briefing, review, notes and ClickUp tasks).
#[derive(Debug, Serialize, ToSchema)]
pub struct WarRoomInspectorDto {
    /// Cached Morning Briefing for the week-end day, when one was generated.
    pub briefing: Option<BriefingDto>,
    /// Latest persisted Weekly Life Review, when one exists.
    pub latest_review: Option<WeeklyReviewDto>,
    /// Memory anchors captured in the week, oldest first.
    pub linked_notes: Vec<MemoryAnchorDto>,
    /// Open synced ClickUp tasks (first page, due-date ordered).
    pub clickup_tasks: Vec<ExternalTaskDto>,
    /// Workspace-wide open/done ClickUp task totals.
    pub clickup_tasks_meta: ExternalTaskMetaDto,
    /// Cursor for the next ClickUp task page, when more rows remain.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub clickup_tasks_next_cursor: Option<String>,
}

/// `GET /api/v1/war-room/dashboard` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct WarRoomDashboardResponse {
    /// Generation instant.
    pub generated_at: DateTime<Utc>,
    /// First calendar day of the seven-day window (`week_end - 6d`).
    pub week_start: NaiveDate,
    /// Last calendar day of the seven-day window.
    pub week_end: NaiveDate,
    /// Seven days of telemetry (oldest first).
    pub days: Vec<WarRoomDayDto>,
    /// Count of pending supervisor schedule proposals.
    pub proposals_pending: u64,
    /// Inspector briefing, latest review, linked notes and ClickUp tasks.
    pub inspector: WarRoomInspectorDto,
}
