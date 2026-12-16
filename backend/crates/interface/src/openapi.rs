//! OpenAPI 3.1 document (utoipa) served to the generated Dart client.

use utoipa::OpenApi;

/// The `/api/v1` contract.
#[derive(OpenApi)]
#[openapi(
    info(
        title = "LifeOS API",
        version = "1.0.0",
        description = "First-party auth, account ownership, Module 1 identity onboarding, exact-decimal finance ledger and realtime sync (Doc 07 §3.1).",
        license(name = "Proprietary", url = "https://lifeos.app/terms")
    ),
    paths(
        crate::auth::routes::register,
        crate::auth::routes::login,
        crate::auth::routes::refresh,
        crate::auth::routes::logout,
        crate::auth::routes::forgot_password,
        crate::auth::routes::reset_password,
        crate::auth::routes::me,
        crate::connectors::routes::register_workspace,
        crate::connectors::routes::list_workspaces,
        crate::connectors::routes::delete_workspace,
        crate::connectors::routes::sync_workspace,
        crate::connectors::routes::ingest_webhook,
        crate::connectors::routes::list_tasks,
        crate::connectors::routes::complete_task,
        crate::connectors::routes::log_focus_time,
        crate::connectors::calendar::routes::authorize_url,
        crate::connectors::calendar::routes::complete_oauth,
        crate::connectors::calendar::routes::status,
        crate::connectors::calendar::routes::window,
        crate::connectors::calendar::routes::schedule_event,
        crate::connectors::calendar::routes::patch_event,
        crate::connectors::calendar::routes::delete_event,
        crate::connectors::calendar::routes::run_cleanup,
        crate::account::delete_account,
        crate::account::export_account,
        crate::device::register,
        crate::device::list_devices,
        crate::device::pair_request,
        crate::device::pair_confirm,
        crate::device::revoke_device,
        crate::finance::routes::capture,
        crate::finance::routes::list_transactions,
        crate::finance::routes::create_account,
        crate::finance::routes::list_accounts,
        crate::finance::routes::create_recurring,
        crate::finance::routes::recurring_alerts,
        crate::health_habits::routes::ingest_biometrics,
        crate::health_habits::routes::list_conditions,
        crate::health_habits::routes::create_condition,
        crate::health_habits::routes::get_condition,
        crate::health_habits::routes::update_condition,
        crate::health_habits::routes::delete_condition,
        crate::health_habits::routes::contraindications,
        crate::health_habits::routes::create_habit,
        crate::health_habits::routes::list_habits,
        crate::health_habits::routes::get_habit,
        crate::health_habits::routes::log_habit,
        crate::health_habits::routes::activate_habit,
        crate::identity::routes::get_profile,
        crate::identity::routes::put_profile,
        crate::identity::routes::get_pillars,
        crate::identity::routes::put_pillars,
        crate::identity::routes::get_goals,
        crate::identity::routes::put_goals,
        crate::time_focus::routes::lock_highlight,
        crate::time_focus::routes::update_highlight,
        crate::time_focus::routes::upsert_anchor,
        crate::time_focus::routes::list_anchors,
        crate::time_focus::routes::photo_upload,
        crate::time_focus::telemetry_routes::ingest_telemetry_batch,
        crate::time_focus::telemetry_routes::telemetry_summary,
        crate::time_focus::laser_routes::toggle_laser,
        crate::time_focus::laser_routes::start_laser,
        crate::time_focus::laser_routes::complete_laser,
        crate::time_focus::laser_routes::prayer_pause_laser,
        crate::time_focus::laser_routes::get_prayer_auto_pause,
        crate::time_focus::laser_routes::put_prayer_auto_pause,
        crate::time_focus::laser_routes::put_prayer_location,
        crate::time_focus::laser_routes::drift_context
    ),
    modifiers(&AddBearerScheme),
    components(schemas(
        crate::auth::dto::RegisterRequest,
        crate::auth::dto::LoginRequest,
        crate::auth::dto::RefreshRequest,
        crate::auth::dto::ForgotPasswordRequest,
        crate::auth::dto::ResetPasswordRequest,
        crate::auth::dto::TokenResponse,
        crate::auth::dto::MeResponse,
        crate::auth::dto::PairRequestRequest,
        crate::auth::dto::PairRequestResponse,
        crate::auth::dto::PairConfirmRequest,
        crate::auth::dto::DeviceRegisterRequest,
        crate::auth::dto::DeviceResponse,
        crate::auth::dto::PairConfirmResponse,
        crate::auth::dto::DeviceListItem,
        crate::auth::dto::DeviceListResponse,
        crate::auth::dto::RevokeDeviceResponse,
        crate::connectors::dto::RegisterWorkspaceRequest,
        crate::connectors::dto::WorkspaceDto,
        crate::connectors::dto::WorkspaceListResponse,
        crate::connectors::dto::DeleteWorkspaceResponse,
        crate::connectors::dto::SyncSummaryDto,
        crate::connectors::dto::ExternalTaskDto,
        crate::connectors::dto::ExternalTaskListResponse,
        crate::connectors::dto::FocusTimeRequest,
        crate::connectors::dto::RejectedMutationDto,
        crate::connectors::dto::AckDto,
        crate::connectors::calendar::dto::OAuthCallbackRequest,
        crate::connectors::calendar::dto::AuthorizeUrlResponse,
        crate::connectors::calendar::dto::GoogleCalendarStatusResponse,
        crate::connectors::calendar::dto::CalendarEventDto,
        crate::connectors::calendar::dto::BusyIntervalDto,
        crate::connectors::calendar::dto::CalendarWindowResponse,
        crate::connectors::calendar::dto::PatchCalendarEventRequest,
        crate::connectors::calendar::dto::ScheduleProposalRequest,
        crate::connectors::calendar::dto::ScheduledEventResponse,
        crate::connectors::calendar::dto::CleanupRequest,
        crate::connectors::calendar::dto::CleanupSummaryResponse,
        crate::connectors::calendar::dto::DeleteEventResponse,
        crate::finance::dto::CaptureSource,
        crate::finance::dto::CaptureRequest,
        crate::finance::dto::CaptureResponse,
        crate::finance::dto::TransactionDto,
        crate::finance::dto::AccountDto,
        crate::finance::dto::CreateAccountRequest,
        crate::finance::dto::CreateRecurringRequest,
        crate::finance::dto::RecurringScheduleDto,
        crate::finance::dto::RecurringAlertDto,
        crate::health_habits::dto::IngestRequest,
        crate::health_habits::dto::BiometricSampleRequest,
        crate::health_habits::dto::IngestResponse,
        crate::health_habits::dto::CreateConditionRequest,
        crate::health_habits::dto::UpdateConditionRequest,
        crate::health_habits::dto::ConditionDto,
        crate::health_habits::dto::ContraindicationDto,
        crate::health_habits::dto::CreateHabitRequest,
        crate::health_habits::dto::LogHabitRequest,
        crate::health_habits::dto::HabitDto,
        crate::health_habits::dto::UnlockCriteriaDto,
        crate::health_habits::dto::ProgressionDto,
        crate::identity::dto::ProfileDto,
        crate::identity::dto::PutProfileRequest,
        crate::identity::dto::PillarVisionRequest,
        crate::identity::dto::RealityAuditRequest,
        crate::identity::dto::PillarDto,
        crate::identity::dto::PutPillarsRequest,
        crate::identity::dto::PillarFloorRequest,
        crate::identity::dto::GoalDto,
        crate::identity::dto::PutGoalsRequest,
        crate::identity::dto::BossFightRequest,
        crate::identity::dto::DailyLeverRequest,
        crate::time_focus::dto::HighlightDto,
        crate::time_focus::dto::HighlightResponse,
        crate::time_focus::dto::LockHighlightRequest,
        crate::time_focus::dto::UpdateHighlightRequest,
        crate::time_focus::dto::MemoryAnchorDto,
        crate::time_focus::dto::AnchorResponse,
        crate::time_focus::dto::UpsertAnchorRequest,
        crate::time_focus::dto::FilmstripSlotDto,
        crate::time_focus::dto::FilmstripResponse,
        crate::time_focus::dto::PhotoUploadRequest,
        crate::time_focus::dto::PhotoUploadResponse,
        crate::time_focus::dto::TelemetrySessionRequest,
        crate::time_focus::dto::TelemetryBatchRequest,
        crate::time_focus::dto::TelemetryBatchResponse,
        crate::time_focus::dto::TelemetrySummaryResponse,
        crate::time_focus::dto::LaserSessionDto,
        crate::time_focus::dto::LaserToggleResponse,
        crate::time_focus::dto::LaserStartRequest,
        crate::time_focus::dto::PrayerAutoPauseSettingsDto,
        crate::time_focus::dto::PrayerLocationRequest,
        crate::time_focus::dto::PrayerLocationResponse,
        crate::time_focus::dto::DriftContextDto,
        crate::problem::ProblemDetails
    ))
)]
pub struct ApiDoc;

impl ApiDoc {
    /// OpenAPI 3.1 document (utoipa 5.5 emits `3.1.0` by default).
    #[must_use]
    pub fn document() -> utoipa::openapi::OpenApi {
        Self::openapi()
    }
}

/// Declares the bearer JWT scheme used by the authenticated operations.
struct AddBearerScheme;

impl utoipa::Modify for AddBearerScheme {
    fn modify(&self, document: &mut utoipa::openapi::OpenApi) {
        use utoipa::openapi::security::{HttpAuthScheme, HttpBuilder, SecurityScheme};
        let scheme = SecurityScheme::Http(
            HttpBuilder::new()
                .scheme(HttpAuthScheme::Bearer)
                .bearer_format("JWT")
                .build(),
        );
        if let Some(components) = document.components.as_mut() {
            components.add_security_scheme("bearer", scheme);
        }
    }
}
