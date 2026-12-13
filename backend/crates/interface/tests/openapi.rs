//! Contract proof: the utoipa document is OpenAPI 3.1 and carries every route
//! the generated Dart client consumes.

use lifeos_interface::openapi::ApiDoc;

#[test]
fn openapi_document_is_31_and_lists_every_route() {
    let document = ApiDoc::document();
    let value = serde_json::to_value(&document).unwrap();
    assert_eq!(value["openapi"], "3.1.0");
    let paths = value["paths"].as_object().unwrap();
    for path in [
        "/api/v1/auth/register",
        "/api/v1/auth/login",
        "/api/v1/auth/refresh",
        "/api/v1/auth/logout",
        "/api/v1/auth/forgot-password",
        "/api/v1/auth/reset-password",
        "/api/v1/account",
        "/api/v1/account/export",
        "/api/v1/devices/register",
        "/api/v1/devices/pair/start",
        "/api/v1/devices/pair/confirm",
        "/api/v1/ws/publish",
    ] {
        assert!(paths.contains_key(path), "missing path {path}");
    }
    let schemas = value["components"]["schemas"].as_object().unwrap();
    for schema in ["TokenResponse", "ProblemDetails", "RegisterRequest"] {
        assert!(schemas.contains_key(schema), "missing schema {schema}");
    }
}
