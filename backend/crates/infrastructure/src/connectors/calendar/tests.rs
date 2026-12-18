//! Infrastructure unit tests for the Google Calendar connector: payload
//! mapping round-trip and the OAuth code/refresh flows against a stub HTTP
//! server (TASK-205B).
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::sync::Arc;

use axum::body::Bytes;
use axum::routing::post;
use axum::{Json, Router};
use base64::{engine::general_purpose::URL_SAFE_NO_PAD, Engine as _};
use chrono::{DateTime, TimeZone, Utc};
use lifeos_application::connectors::calendar::{CalendarOAuth, CalendarServiceError};
use lifeos_application::connectors::ConnectorClock;
use lifeos_application::connectors::ConnectorCredentials;
use lifeos_domain::connectors::calendar::{
    CalendarEventKind, EventPatch, LifeOsEventId, NewCalendarEvent,
};
use serde_json::{json, Value};

use super::event_mapping::{
    parse_event_list, parse_freebusy, parse_google_event, to_google_event_payload,
    to_google_patch_payload, LIFEOS_EVENT_ID_KEY,
};
use super::google_oauth::{GoogleOAuthConfig, HttpGoogleOAuth};

struct FixedClock(DateTime<Utc>);

impl ConnectorClock for FixedClock {
    fn now(&self) -> DateTime<Utc> {
        self.0
    }
}

fn at(hour: u32) -> DateTime<Utc> {
    Utc.with_ymd_and_hms(2026, 12, 15, hour, 0, 0).unwrap()
}

async fn start_stub(router: Router) -> String {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let addr = listener.local_addr().unwrap();
    tokio::spawn(async move {
        let _ = axum::serve(listener, router).await;
    });
    format!("http://{addr}")
}

#[test]
fn google_event_mapping_round_trips_lifeos_event_id() {
    let lifeos_event_id = LifeOsEventId::from_uuid(uuid::Uuid::from_u128(0xfeed));
    let draft = NewCalendarEvent {
        lifeos_event_id,
        title: "Car oil change".to_owned(),
        start: at(14),
        end: at(15),
        notes: Some("post-Asr free gap".to_owned()),
        location: Some("Nasr City".to_owned()),
        all_day: false,
    };
    let payload = to_google_event_payload(&draft);
    let tag = payload["extendedProperties"]["private"][LIFEOS_EVENT_ID_KEY]
        .as_str()
        .unwrap();
    assert_eq!(tag, lifeos_event_id.tag());
    assert_eq!(payload["summary"], json!("Car oil change"));
    assert_eq!(payload["start"]["dateTime"], json!("2026-12-15T14:00:00Z"));

    // Google echoes the extended properties back with the provider id.
    let mut echoed = payload.clone();
    echoed["id"] = json!("google-evt-9");
    let parsed = parse_google_event(&echoed, "primary").unwrap();
    assert_eq!(parsed.provider_event_id.as_deref(), Some("google-evt-9"));
    assert_eq!(parsed.lifeos_event_id, Some(lifeos_event_id));
    assert_eq!(parsed.kind(), CalendarEventKind::LifeOsOwned);
    assert_eq!(parsed.title, "Car oil change");
    assert_eq!(parsed.start, at(14));
    assert_eq!(parsed.end, at(15));
    assert_eq!(parsed.notes.as_deref(), Some("post-Asr free gap"));
    assert_eq!(parsed.location.as_deref(), Some("Nasr City"));
    assert!(!parsed.all_day);

    // External event without the tag maps to External.
    let external = json!({
        "id": "coworker-meeting",
        "summary": "Coworker sync",
        "start": { "dateTime": "2026-12-15T09:00:00Z" },
        "end": { "dateTime": "2026-12-15T09:30:00Z" }
    });
    let parsed_external = parse_google_event(&external, "primary").unwrap();
    assert_eq!(parsed_external.lifeos_event_id, None);
    assert_eq!(parsed_external.kind(), CalendarEventKind::External);

    // A malformed tag fails closed to External (never mutable).
    let malformed = json!({
        "id": "tampered",
        "summary": "Tampered",
        "start": { "dateTime": "2026-12-15T09:00:00Z" },
        "end": { "dateTime": "2026-12-15T09:30:00Z" },
        "extendedProperties": { "private": { LIFEOS_EVENT_ID_KEY: "not-a-uuid" } }
    });
    assert_eq!(
        parse_google_event(&malformed, "primary").unwrap().kind(),
        CalendarEventKind::External
    );
}

#[test]
fn google_patch_payload_never_rewrites_the_ownership_tag() {
    let patch = EventPatch {
        title: Some("Renamed".to_owned()),
        start: None,
        end: Some(at(16)),
        notes: None,
        location: None,
    };
    let payload = to_google_patch_payload(&patch);
    assert_eq!(payload["summary"], json!("Renamed"));
    assert_eq!(payload["end"]["dateTime"], json!("2026-12-15T16:00:00Z"));
    assert!(payload.get("extendedProperties").is_none());
    assert!(payload.get("start").is_none());
}

#[test]
fn google_freebusy_and_event_list_map_google_payloads() {
    let freebusy = json!({
        "calendars": {
            "primary": {
                "busy": [
                    { "start": "2026-12-15T10:00:00Z", "end": "2026-12-15T10:30:00Z" },
                    { "start": "2026-12-15T09:00:00Z", "end": "2026-12-15T09:30:00Z" }
                ]
            }
        }
    });
    let busy = parse_freebusy(&freebusy).unwrap();
    assert_eq!(busy.len(), 2);
    assert_eq!(busy[0].start, at(9));
    assert_eq!(busy[0].end, at(9) + chrono::Duration::minutes(30));
    assert_eq!(busy[0].calendar_id.as_deref(), Some("primary"));
    assert_eq!(busy[1].start, at(10));

    let list = json!({
        "items": [{
            "id": "all-day-1",
            "summary": "Conference",
            "start": { "date": "2026-12-20" },
            "end": { "date": "2026-12-21" }
        }]
    });
    let events = parse_event_list(&list, "primary").unwrap();
    assert_eq!(events.len(), 1);
    assert!(events[0].all_day);
    assert_eq!(events[0].title, "Conference");
    assert_eq!(events[0].kind(), CalendarEventKind::External);
    // Google omits `items` for an empty window.
    assert!(parse_event_list(&json!({}), "primary").unwrap().is_empty());
}

async fn stub_revoke() -> axum::http::StatusCode {
    axum::http::StatusCode::OK
}

async fn stub_token_endpoint(body: Bytes) -> Json<Value> {
    let form = String::from_utf8_lossy(&body);
    if form.contains("grant_type=refresh_token") {
        Json(json!({
            "access_token": "refreshed-token",
            "token_type": "Bearer",
            "expires_in": 3600
        }))
    } else {
        let claims =
            URL_SAFE_NO_PAD.encode(r#"{"email":"stub-user@example.com","email_verified":true}"#);
        Json(json!({
            "access_token": "code-token",
            "token_type": "Bearer",
            "expires_in": 3600,
            "refresh_token": "refresh-1",
            "id_token": format!("stub.{claims}.sig")
        }))
    }
}

#[tokio::test]
async fn google_oauth_exchanges_and_refreshes_credentials() {
    let base = start_stub(
        Router::new()
            .route("/token", post(stub_token_endpoint))
            .route("/revoke", post(stub_revoke)),
    )
    .await;
    let config = GoogleOAuthConfig::new(
        format!("{base}/auth"),
        format!("{base}/token"),
        Some("client-id".to_owned()),
        Some("client-secret".to_owned()),
        "http://lifeos.test/callback",
    );
    assert_eq!(config.revoke_url, format!("{base}/revoke"));
    let now = at(12);
    let oauth = HttpGoogleOAuth::new(config, Arc::new(FixedClock(now)));

    let url = oauth
        .authorization_url(uuid::Uuid::from_u128(1), "user:state")
        .unwrap();
    assert!(url.starts_with(&format!("{base}/auth?")));
    assert!(url.contains("client_id=client-id"));
    assert!(url.contains("access_type=offline"));
    assert!(url.contains("state=user%3Astate"));

    let exchanged = oauth.exchange_code("auth-code-1").await.unwrap();
    assert_eq!(exchanged.access_token, "code-token");
    assert_eq!(exchanged.refresh_token.as_deref(), Some("refresh-1"));
    assert_eq!(exchanged.expires_at_unix, now.timestamp() + 3600);
    assert_eq!(exchanged.email.as_deref(), Some("stub-user@example.com"));

    oauth.revoke("refresh-1").await.unwrap();

    let credentials = ConnectorCredentials {
        workspace_tag: "google_calendar".to_owned(),
        pillar_key: "time_focus".to_owned(),
        api_token: String::new(),
        refresh_token: Some("refresh-1".to_owned()),
        expires_at_unix: Some(now.timestamp()),
        webhook_secret: String::new(),
        team_id: "primary".to_owned(),
        list_ids: Vec::new(),
        webhook_endpoint: None,
        oauth_client_id: None,
        oauth_client_secret: None,
    };
    let refreshed = oauth.refresh(&credentials, now).await.unwrap();
    assert_eq!(refreshed.access_token, "refreshed-token");
    assert_eq!(refreshed.refresh_token, None);
    assert_eq!(refreshed.expires_at_unix, now.timestamp() + 3600);
}

#[tokio::test]
async fn google_oauth_without_client_credentials_reports_configuration_error() {
    let config = GoogleOAuthConfig::new(
        "https://accounts.google.test/auth",
        "https://oauth2.google.test/token",
        None,
        None,
        "http://lifeos.test/callback",
    );
    let oauth = HttpGoogleOAuth::new(config, Arc::new(FixedClock(at(12))));
    let error = oauth
        .authorization_url(uuid::Uuid::from_u128(1), "state")
        .unwrap_err();
    assert!(matches!(error, CalendarServiceError::ConfigMissing));

    let exchange_error = oauth.exchange_code("code").await.unwrap_err();
    assert!(matches!(
        exchange_error,
        CalendarServiceError::ConfigMissing
    ));
}
