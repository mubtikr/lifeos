//! Maps typed identity failures to RFC 7807 Problem Details (Doc 07 §3.1-2).

use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_application::identity::IdentityError;

use crate::problem::ProblemDetails;

/// A 503 envelope used when this instance has no identity services wired.
#[must_use]
pub fn identity_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "identity services are not configured on this instance",
        instance,
        "identity_unavailable",
    )
    .into_response()
}

/// Converts an [`IdentityError`] into its HTTP problem envelope.
///
/// The Over-Constraint failure carries the exact hour deficit in `detail`
/// (TASK-101 AC1) and uses the dedicated `over_constraint` code so the wizard
/// can render it calmly instead of treating it as a transport error.
pub fn identity_problem(error: &IdentityError, instance: String) -> Response {
    match error {
        IdentityError::OverConstraint {
            requested,
            available,
            deficit,
        } => ProblemDetails::new(
            StatusCode::UNPROCESSABLE_ENTITY,
            "Unprocessable Entity",
            error.to_string(),
            instance,
            "over_constraint",
        )
        .with_fields([
            ("requested_hours", hours_value(*requested)),
            ("available_hours", hours_value(*available)),
            ("deficit_hours", hours_value(*deficit)),
        ])
        .into_response(),
        IdentityError::OnboardingIncomplete(missing) => {
            let stage = match *missing {
                "the identity profile" => "identity_profile",
                "the pillar floors" => "pillar_floors",
                "the season goals" => "season_goals",
                _ => "unknown",
            };
            ProblemDetails::new(
                StatusCode::CONFLICT,
                "Conflict",
                error.to_string(),
                instance,
                "onboarding_incomplete",
            )
            .with_fields([
                ("missing_stage", serde_json::json!(stage)),
                ("current_stage", serde_json::json!(stage)),
            ])
            .into_response()
        }
        IdentityError::Validation(_) => ProblemDetails::new(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            error.to_string(),
            instance,
            "invalid_request",
        )
        .into_response(),
        IdentityError::NotFound(_) => ProblemDetails::new(
            StatusCode::NOT_FOUND,
            "Not Found",
            error.to_string(),
            instance,
            "not_found",
        )
        .into_response(),
        IdentityError::Store(_) => {
            tracing::error!(%error, "identity persistence failure");
            ProblemDetails::new(
                StatusCode::INTERNAL_SERVER_ERROR,
                "Internal Server Error",
                "the request could not be completed",
                instance,
                "store_failure",
            )
            .into_response()
        }
    }
}

/// Serializes a weekly-hours value as a JSON number for structured clients.
fn hours_value(hours: lifeos_domain::identity::WeeklyHours) -> serde_json::Value {
    let text = hours.as_decimal().to_string();
    serde_json::Value::from(text.parse::<f64>().unwrap_or_default())
}
