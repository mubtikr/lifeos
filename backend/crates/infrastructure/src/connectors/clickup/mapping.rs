//! ClickUp API v2 payload mapping (pure functions, unit-tested).
//!
//! Delta mapping reads the task object returned by
//! `GET /api/v2/team/{team_id}/task`; webhook mapping reads the
//! `{ "task": { … } }` body posted to
//! `/api/v1/connectors/clickup/webhook/{connector_id}`.

use chrono::{DateTime, Utc};
use lifeos_domain::connectors::{
    ExternalTaskDelta, ExternalTaskStatus, NetError, TaskPriorityHint,
};
use serde_json::Value;

/// ClickUp status name used when pushing a status mutation.
#[must_use]
pub const fn clickup_status_wire(status: ExternalTaskStatus) -> &'static str {
    match status {
        ExternalTaskStatus::Open => "to do",
        ExternalTaskStatus::InProgress => "in progress",
        ExternalTaskStatus::Complete => "complete",
        ExternalTaskStatus::Cancelled => "cancelled",
    }
}

/// Maps a ClickUp status name onto the closed LifeOS status vocabulary.
#[must_use]
pub fn status_from_clickup(raw: &str) -> ExternalTaskStatus {
    match raw.trim().to_ascii_lowercase().as_str() {
        "complete" | "done" | "closed" => ExternalTaskStatus::Complete,
        "in progress" | "in_progress" | "in-progress" => ExternalTaskStatus::InProgress,
        "cancelled" | "canceled" => ExternalTaskStatus::Cancelled,
        _ => ExternalTaskStatus::Open,
    }
}

/// Maps the ClickUp `priority` object (`{"id": "1", "priority": "urgent"}`)
/// onto the priority hint vocabulary.
#[must_use]
pub fn priority_from_clickup(value: Option<&Value>) -> Option<TaskPriorityHint> {
    let value = value?;
    if value.is_null() {
        return None;
    }
    let raw = value
        .as_str()
        .map(str::to_owned)
        .or_else(|| {
            value
                .get("priority")
                .and_then(Value::as_str)
                .map(str::to_owned)
        })
        .or_else(|| value.get("id").and_then(Value::as_str).map(str::to_owned))?;
    match raw.trim().to_ascii_lowercase().as_str() {
        "urgent" | "1" => Some(TaskPriorityHint::Urgent),
        "high" | "2" => Some(TaskPriorityHint::High),
        "normal" | "3" => Some(TaskPriorityHint::Normal),
        "low" | "4" => Some(TaskPriorityHint::Low),
        _ => None,
    }
}

fn parse_millis(raw: &Value) -> Option<DateTime<Utc>> {
    let millis = raw
        .as_str()
        .and_then(|text| text.trim().parse::<i64>().ok())
        .or_else(|| raw.as_i64())?;
    DateTime::from_timestamp_millis(millis)
}

fn status_name(task: &Value) -> Option<&str> {
    let status = task.get("status")?;
    if let Some(name) = status.as_str() {
        return Some(name);
    }
    status.get("status").and_then(Value::as_str)
}

/// Maps one ClickUp task object to an [`ExternalTaskDelta`].
pub fn parse_task(value: &Value) -> Result<ExternalTaskDelta, NetError> {
    let external_id = value
        .get("id")
        .and_then(Value::as_str)
        .map(str::trim)
        .filter(|id| !id.is_empty())
        .ok_or_else(|| NetError::InvalidResponse("ClickUp task id is missing".to_owned()))?;
    let title = value
        .get("name")
        .and_then(Value::as_str)
        .ok_or_else(|| NetError::InvalidResponse("ClickUp task name is missing".to_owned()))?;
    let status = status_name(value).map_or(ExternalTaskStatus::Open, status_from_clickup);
    let list = value.get("list");
    let list_id = list
        .and_then(|list| list.get("id"))
        .and_then(Value::as_str)
        .map(str::to_owned);
    let list_name = list
        .and_then(|list| list.get("name"))
        .and_then(Value::as_str)
        .map(str::to_owned);
    let assignee_name = value
        .get("assignees")
        .and_then(Value::as_array)
        .and_then(|assignees| assignees.first())
        .and_then(|assignee| {
            assignee
                .get("username")
                .and_then(Value::as_str)
                .or_else(|| assignee.get("email").and_then(Value::as_str))
        })
        .map(str::to_owned)
        .or_else(|| {
            value
                .get("assignee")
                .and_then(|assignee| {
                    assignee
                        .get("username")
                        .and_then(Value::as_str)
                        .or_else(|| assignee.get("email").and_then(Value::as_str))
                })
                .map(str::to_owned)
        });
    let parent_id = value.get("parent").and_then(|parent| {
        parent
            .as_str()
            .map(str::to_owned)
            .or_else(|| parent.get("id").and_then(Value::as_str).map(str::to_owned))
    });
    Ok(ExternalTaskDelta {
        external_id: external_id.to_owned(),
        title: title.to_owned(),
        due_at: value.get("due_date").and_then(parse_millis),
        status,
        priority_hint: priority_from_clickup(value.get("priority")),
        updated_at: value.get("date_updated").and_then(parse_millis),
        list_id,
        list_name,
        url: value.get("url").and_then(Value::as_str).map(str::to_owned),
        description: value
            .get("description")
            .and_then(Value::as_str)
            .filter(|text| !text.trim().is_empty())
            .map(str::to_owned),
        assignee_name,
        completed_at: value
            .get("date_closed")
            .and_then(parse_millis)
            .or_else(|| value.get("date_done").and_then(parse_millis)),
        parent_id,
    })
}

/// Maps a `GET /team/{team_id}/task` response page to deltas + `last_page`.
pub fn parse_delta_page(value: &Value) -> Result<(Vec<ExternalTaskDelta>, bool), NetError> {
    let tasks = value
        .get("tasks")
        .and_then(Value::as_array)
        .ok_or_else(|| {
            NetError::InvalidResponse("ClickUp delta page has no tasks array".to_owned())
        })?;
    let mut deltas = Vec::with_capacity(tasks.len());
    for task in tasks {
        deltas.push(parse_task(task)?);
    }
    let last_page = value
        .get("last_page")
        .and_then(Value::as_bool)
        .unwrap_or(true);
    Ok((deltas, last_page))
}

/// Decodes a ClickUp task webhook body into the affected platform task ids.
///
/// Real ClickUp task webhooks carry `{ "event", "task_id", "webhook_id",
/// "history_items": [...] }` — never a full task object — so the service
/// fetches each task snapshot through `GET /task/{id}`. `taskDeleted` events
/// have no snapshot to fetch and decode to an empty list.
pub fn decode_webhook_task_ids(body: &[u8]) -> Result<Vec<String>, NetError> {
    let payload: Value = serde_json::from_slice(body)
        .map_err(|error| NetError::InvalidResponse(format!("webhook body is not JSON: {error}")))?;
    let event = payload.get("event").and_then(Value::as_str).unwrap_or("");
    if event == "taskDeleted" {
        return Ok(Vec::new());
    }
    let task_id = payload
        .get("task_id")
        .and_then(Value::as_str)
        .map(str::trim)
        .filter(|id| !id.is_empty())
        .ok_or_else(|| NetError::InvalidResponse("webhook body carries no task_id".to_owned()))?;
    Ok(vec![task_id.to_owned()])
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use serde_json::json;

    use super::*;

    #[test]
    fn statuses_map_bidirectionally() {
        assert_eq!(
            status_from_clickup("Complete"),
            ExternalTaskStatus::Complete
        );
        assert_eq!(status_from_clickup("done"), ExternalTaskStatus::Complete);
        assert_eq!(
            status_from_clickup("in progress"),
            ExternalTaskStatus::InProgress
        );
        assert_eq!(status_from_clickup("To Do"), ExternalTaskStatus::Open);
        assert_eq!(
            clickup_status_wire(ExternalTaskStatus::Complete),
            "complete"
        );
        assert_eq!(
            clickup_status_wire(ExternalTaskStatus::InProgress),
            "in progress"
        );
    }

    #[test]
    fn priority_objects_and_ids_map_to_hints() {
        assert_eq!(
            priority_from_clickup(Some(&json!({"id": "1", "priority": "urgent"}))),
            Some(TaskPriorityHint::Urgent)
        );
        assert_eq!(
            priority_from_clickup(Some(&json!({"id": "3", "priority": "normal"}))),
            Some(TaskPriorityHint::Normal)
        );
        assert_eq!(priority_from_clickup(Some(&json!(null))), None);
        assert_eq!(priority_from_clickup(None), None);
    }

    #[test]
    fn task_object_maps_fields() {
        let task = json!({
            "id": "86a1",
            "name": "Ship the plan",
            "due_date": "1797379200000",
            "date_updated": "1797379260000",
            "status": {"status": "in progress", "type": "custom"},
            "priority": {"id": "2", "priority": "high"}
        });
        let delta = parse_task(&task).unwrap();
        assert_eq!(delta.external_id, "86a1");
        assert_eq!(delta.title, "Ship the plan");
        assert_eq!(delta.status, ExternalTaskStatus::InProgress);
        assert_eq!(delta.priority_hint, Some(TaskPriorityHint::High));
        assert!(delta.due_at.is_some());
        assert_eq!(
            delta.updated_at.map(|at| at.timestamp_millis()),
            Some(1_797_379_260_000)
        );
    }

    #[test]
    fn malformed_tasks_and_pages_are_typed_errors() {
        assert!(matches!(
            parse_task(&json!({"name": "no id"})),
            Err(NetError::InvalidResponse(_))
        ));
        assert!(matches!(
            parse_delta_page(&json!({})),
            Err(NetError::InvalidResponse(_))
        ));
        assert!(matches!(
            decode_webhook_task_ids(b"not json"),
            Err(NetError::InvalidResponse(_))
        ));
        assert!(matches!(
            decode_webhook_task_ids(&serde_json::to_vec(&json!({"event": "x"})).unwrap()),
            Err(NetError::InvalidResponse(_))
        ));
    }

    #[test]
    fn webhook_body_decodes_clickup_task_ids() {
        let updated = serde_json::to_vec(&json!({
            "event": "taskUpdated",
            "webhook_id": "hook-1",
            "task_id": "t1",
            "history_items": [{"field": "status", "before": "open", "after": "complete"}]
        }))
        .unwrap();
        assert_eq!(decode_webhook_task_ids(&updated).unwrap(), vec!["t1"]);

        let deleted = serde_json::to_vec(&json!({
            "event": "taskDeleted",
            "task_id": "t2"
        }))
        .unwrap();
        assert!(decode_webhook_task_ids(&deleted).unwrap().is_empty());
    }
}
