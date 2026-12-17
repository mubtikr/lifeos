//! `Path<T>` extractor that rejects with RFC 7807 instead of axum's plain text.

use axum::extract::{FromRequestParts, OriginalUri, Path};
use axum::http::request::Parts;
use axum::http::StatusCode;

use crate::problem::ProblemDetails;

/// `Path<T>` with an RFC 7807 rejection envelope (Doc 07 §3.1-2).
pub struct ApiPath<T>(pub T);

impl<T, S> FromRequestParts<S> for ApiPath<T>
where
    T: serde::de::DeserializeOwned + Send,
    S: Send + Sync,
{
    type Rejection = ProblemDetails;

    async fn from_request_parts(parts: &mut Parts, state: &S) -> Result<Self, Self::Rejection> {
        let instance = parts.extensions.get::<OriginalUri>().map_or_else(
            || parts.uri.path().to_owned(),
            |uri| uri.0.path().to_owned(),
        );
        match Path::<T>::from_request_parts(parts, state).await {
            Ok(Path(value)) => Ok(Self(value)),
            Err(rejection) => Err(ProblemDetails::new(
                StatusCode::BAD_REQUEST,
                "Bad Request",
                rejection.body_text(),
                instance,
                "invalid_request",
            )),
        }
    }
}
