//! System 2 tool definition for the Calendar Supervisor (TASK-501; TASK-404
//! pluggable `System2Tool` registry, Doc 04 §3.3-30).
//!
//! The tool only proposes approval-first Schedule Proposal Cards; external
//! calendar writes always stay behind the explicit approve action.

use serde_json::json;

use crate::ai_orchestrator::tool::{System2Tool, ToolDefinition};

/// Owning server name exposed to the model (`lifeos` for built-in tools).
pub const SUPERVISOR_TOOL_SERVER: &str = "lifeos";
/// Tool name passed to the model.
pub const SUPERVISOR_TOOL_NAME: &str = "calendar_supervisor_propose_schedule";

/// Static tool that lets System 2 propose a calendar slot through the
/// Optimal Slot Scorer.
#[derive(Debug, Clone, Copy, Default)]
pub struct SupervisorScheduleTool;

impl System2Tool for SupervisorScheduleTool {
    fn definition(&self) -> ToolDefinition {
        ToolDefinition {
            server: SUPERVISOR_TOOL_SERVER.to_owned(),
            name: SUPERVISOR_TOOL_NAME.to_owned(),
            description: "Propose an approval-first calendar slot: scans the next 7 days for open 15-minute slots that never overlap prayer windows, sleep hours or busy calendar events, matches the cognitive profile against the Hourly Focus Curve, Energy Readiness and PriorityScore, and creates a pending Schedule Proposal Card (Approve / Shift / Dismiss). Never writes the external calendar before the user approves.".to_owned(),
            input_schema: json!({
                "type": "object",
                "properties": {
                    "source_module": {
                        "type": "string",
                        "description": "Module that produced the action (e.g. time_focus, finance_assets, clickup)"
                    },
                    "title": {
                        "type": "string",
                        "description": "Action title shown on the proposal card"
                    },
                    "cognitive_profile": {
                        "type": "string",
                        "enum": [
                            "deep_creative",
                            "operational_work",
                            "light_admin",
                            "physical_errand",
                            "social_relational"
                        ]
                    },
                    "duration_minutes": {
                        "type": "integer",
                        "minimum": 15,
                        "maximum": 480,
                        "multipleOf": 15
                    }
                },
                "required": ["source_module", "title", "cognitive_profile"]
            }),
            read_only: true,
        }
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn supervisor_tool_definition_is_a_read_only_proposal_tool() {
        let definition = SupervisorScheduleTool.definition();
        assert_eq!(definition.server, SUPERVISOR_TOOL_SERVER);
        assert_eq!(definition.name, SUPERVISOR_TOOL_NAME);
        assert!(definition.read_only);
        assert!(definition.description.contains("approval-first"));
        let required = definition.input_schema["required"].as_array().unwrap();
        assert!(required.iter().any(|value| value == "cognitive_profile"));
        let profiles = definition.input_schema["properties"]["cognitive_profile"]["enum"]
            .as_array()
            .unwrap();
        assert_eq!(profiles.len(), 5);
    }
}
