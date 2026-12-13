//! JSON body extractor that rejects with RFC 7807 instead of axum's plain text.

use axum::extract::{FromRequest, OriginalUri, Request};
use axum::http::StatusCode;
use axum::Json;
use serde::de::DeserializeOwned;

use crate::problem::ProblemDetails;

/// `Json<T>` with an RFC 7807 rejection envelope (Doc 07 §3.1-2).
pub struct ApiJson<T>(pub T);

fn instance_of(request: &Request) -> String {
    request.extensions().get::<OriginalUri>().map_or_else(
        || request.uri().path().to_owned(),
        |uri| uri.0.path().to_owned(),
    )
}

impl<T, S> FromRequest<S> for ApiJson<T>
where
    T: DeserializeOwned,
    S: Send + Sync,
{
    type Rejection = ProblemDetails;

    async fn from_request(request: Request, state: &S) -> Result<Self, Self::Rejection> {
        let instance = instance_of(&request);
        match Json::<T>::from_request(request, state).await {
            Ok(Json(value)) => Ok(Self(value)),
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
