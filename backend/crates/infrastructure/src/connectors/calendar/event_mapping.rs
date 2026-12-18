//! Google Calendar API v3 payload <-> domain mapping (TASK-205B; Doc 02
//! §2.4). Every LifeOS-written event carries the idempotent
//! `extendedProperties.private.lifeos_event_id` tag.

use chrono::{DateTime, NaiveDate, SecondsFormat, Utc};
use lifeos_domain::connectors::calendar::{
    BusyInterval, CalendarEvent, EventPatch, LifeOsEventId, NewCalendarEvent,
};
use lifeos_domain::connectors::NetError;
use serde_json::{json, Map, Value};

/// Private extended-property key carrying the Ownership Guardrail tag.
pub const LIFEOS_EVENT_ID_KEY: &str = "lifeos_event_id";

fn invalid(detail: impl Into<String>) -> NetError {
    NetError::InvalidResponse(detail.into())
}

fn parse_rfc3339(raw: &str, field: &str) -> Result<DateTime<Utc>, NetError> {
    DateTime::parse_from_rfc3339(raw)
        .map(|parsed| parsed.with_timezone(&Utc))
        .map_err(|error| invalid(format!("google {field} is not RFC3339: {error}")))
}

fn parse_event_time(value: Option<&Value>, field: &str) -> Result<(DateTime<Utc>, bool), NetError> {
    let time = value.ok_or_else(|| invalid(format!("google event is missing {field}")))?;
    if let Some(date_time) = time.get("dateTime").and_then(Value::as_str) {
        return Ok((parse_rfc3339(date_time, field)?, false));
    }
    if let Some(date) = time.get("date").and_then(Value::as_str) {
        let naive = NaiveDate::parse_from_str(date, "%Y-%m-%d")
            .map_err(|error| invalid(format!("google {field} date is invalid: {error}")))?;
        let midnight = naive
            .and_hms_opt(0, 0, 0)
            .ok_or_else(|| invalid("google date could not be materialized"))?;
        return Ok((midnight.and_utc(), true));
    }
    Err(invalid(format!(
        "google event {field} has neither dateTime nor date"
    )))
}

/// Parses one Google Calendar event resource. A malformed or missing
/// `lifeos_event_id` tag fails closed to `None` (the event is treated as
/// external and cannot be mutated by LifeOS).
pub fn parse_google_event(value: &Value, calendar_id: &str) -> Result<CalendarEvent, NetError> {
    let provider_event_id = value
        .get("id")
        .and_then(Value::as_str)
        .filter(|id| !id.is_empty())
        .ok_or_else(|| invalid("google event is missing id"))?
        .to_owned();
    let title = value
        .get("summary")
        .and_then(Value::as_str)
        .unwrap_or("Untitled event")
        .to_owned();
    let (start, start_all_day) = parse_event_time(value.get("start"), "start")?;
    let (end, _) = parse_event_time(value.get("end"), "end")?;
    let lifeos_event_id = value
        .get("extendedProperties")
        .and_then(|extended| extended.get("private"))
        .and_then(|private| private.get(LIFEOS_EVENT_ID_KEY))
        .and_then(Value::as_str)
        .and_then(|raw| LifeOsEventId::parse(raw).ok());
    Ok(CalendarEvent {
        provider_event_id: Some(provider_event_id),
        calendar_id: Some(calendar_id.to_owned()),
        lifeos_event_id,
        title,
        start,
        end,
        notes: value
            .get("description")
            .and_then(Value::as_str)
            .map(str::to_owned),
        location: value
            .get("location")
            .and_then(Value::as_str)
            .map(str::to_owned),
        all_day: start_all_day,
    })
}

/// Parses a Google `events.list` response (`items` may be absent when empty).
pub fn parse_event_list(value: &Value, calendar_id: &str) -> Result<Vec<CalendarEvent>, NetError> {
    let items = match value.get("items") {
        None | Some(Value::Null) => Vec::new(),
        Some(Value::Array(items)) => items.clone(),
        Some(_) => return Err(invalid("google events.list items must be an array")),
    };
    items
        .iter()
        .map(|item| parse_google_event(item, calendar_id))
        .collect()
}

/// Parses a Google `freebusy.query` response into sorted busy intervals.
pub fn parse_freebusy(value: &Value) -> Result<Vec<BusyInterval>, NetError> {
    let calendars = value
        .get("calendars")
        .and_then(Value::as_object)
        .ok_or_else(|| invalid("google freebusy response is missing calendars"))?;
    let mut intervals = Vec::new();
    for (calendar_id, calendar) in calendars {
        let Some(busy) = calendar.get("busy").and_then(Value::as_array) else {
            continue;
        };
        for block in busy {
            let start = parse_rfc3339(
                block
                    .get("start")
                    .and_then(Value::as_str)
                    .ok_or_else(|| invalid("freebusy block is missing start"))?,
                "freebusy start",
            )?;
            let end = parse_rfc3339(
                block
                    .get("end")
                    .and_then(Value::as_str)
                    .ok_or_else(|| invalid("freebusy block is missing end"))?,
                "freebusy end",
            )?;
            intervals.push(BusyInterval {
                start,
                end,
                calendar_id: Some(calendar_id.clone()),
            });
        }
    }
    intervals.sort_by_key(|interval| interval.start);
    Ok(intervals)
}

/// Serializes a LifeOS-owned draft with the idempotent ownership tag.
#[must_use]
pub fn to_google_event_payload(draft: &NewCalendarEvent) -> Value {
    let (start_wire, end_wire) = if draft.all_day {
        (
            json!({ "date": draft.start.date_naive().format("%Y-%m-%d").to_string() }),
            json!({ "date": draft.end.date_naive().format("%Y-%m-%d").to_string() }),
        )
    } else {
        (
            json!({ "dateTime": draft.start.to_rfc3339_opts(SecondsFormat::Secs, true) }),
            json!({ "dateTime": draft.end.to_rfc3339_opts(SecondsFormat::Secs, true) }),
        )
    };
    let mut payload = json!({
        "summary": draft.title,
        "start": start_wire,
        "end": end_wire,
        "extendedProperties": {
            "private": { LIFEOS_EVENT_ID_KEY: draft.lifeos_event_id.tag() }
        },
    });
    if let Some(notes) = &draft.notes {
        payload["description"] = json!(notes);
    }
    if let Some(location) = &draft.location {
        payload["location"] = json!(location);
    }
    payload
}

/// Serializes a partial update (omitted fields stay untouched, the
/// `lifeos_event_id` tag is never rewritten).
#[must_use]
pub fn to_google_patch_payload(patch: &EventPatch) -> Value {
    let mut payload = Map::new();
    if let Some(title) = &patch.title {
        payload.insert("summary".to_owned(), json!(title));
    }
    if let Some(start) = patch.start {
        payload.insert(
            "start".to_owned(),
            json!({ "dateTime": start.to_rfc3339_opts(SecondsFormat::Secs, true) }),
        );
    }
    if let Some(end) = patch.end {
        payload.insert(
            "end".to_owned(),
            json!({ "dateTime": end.to_rfc3339_opts(SecondsFormat::Secs, true) }),
        );
    }
    if let Some(notes) = &patch.notes {
        payload.insert("description".to_owned(), json!(notes));
    }
    if let Some(location) = &patch.location {
        payload.insert("location".to_owned(), json!(location));
    }
    Value::Object(payload)
}
