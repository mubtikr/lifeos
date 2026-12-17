//! Structured inline coach cards rendered inside Future Self replies
//! (Doc 07 §6.4 #47–51).

use serde::{Deserialize, Serialize};
use serde_json::Value;

/// One pillar's momentum line inside a Weekly Scorecard.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct PillarMomentum {
    /// Pillar key (`deen`, `health`, `finance`, …).
    pub pillar: String,
    /// Momentum score shown as a ring percentage (0..100).
    pub momentum: f64,
}

/// A structured inline card returned by System 2 (Doc 07 §6.4).
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(tag = "kind", rename_all = "snake_case")]
pub enum CoachCard {
    /// Acquisition ROI comparison (Doc 07 §6.4-49).
    AcquisitionRoi {
        /// Free path label.
        free_option: String,
        /// Best-value paid path label.
        paid_option: String,
        /// Budget check outcome line.
        budget_check: String,
    },
    /// Weekly Life Review scorecard (Doc 07 §6.4-51).
    WeeklyScorecard {
        /// Short headline for the week.
        headline: String,
        /// Per-pillar momentum summary.
        pillar_momentum: Vec<PillarMomentum>,
        /// Memory Strip day thumbnails rendered with the card.
        memory_strip_days: u32,
    },
    /// Supervisor schedule proposal (Doc 07 §6.4-48; Phase 5 plugs in).
    SupervisorProposal {
        /// Card title.
        title: String,
        /// Proposed schedule summary.
        summary: String,
    },
    /// Approval-gated MCP write tool card (Doc 07 §6.4-50).
    McpApproval {
        /// Explicit MCP server name.
        server: String,
        /// Explicit tool name.
        tool: String,
        /// JSON arguments shown before execution.
        arguments: Value,
        /// True when the tool is read-only (auto-executed by the host).
        read_only: bool,
    },
}

/// One System 2 reply: prose plus zero or more inline cards.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize, Default)]
pub struct CoachMessage {
    /// Assistant prose (card payload stripped).
    pub text: String,
    /// Structured inline cards in render order.
    pub cards: Vec<CoachCard>,
}

#[derive(Deserialize)]
struct CardsEnvelope {
    #[serde(default)]
    cards: Vec<CoachCard>,
}

/// Splits a model reply into prose and its fenced `json` card envelope.
///
/// The gateway prompt instructs the model to append one ```json``` block with
/// `{"cards": [...]}` when a structured card applies. A malformed or absent
/// block leaves the reply as plain text (never an error).
#[must_use]
pub fn split_cards(content: &str) -> (String, Vec<CoachCard>) {
    const START: &str = "```json";
    const END: &str = "```";
    if let Some(start) = content.find(START) {
        let after = start + START.len();
        if let Some(relative_end) = content[after..].find(END) {
            let end = after + relative_end;
            let payload = content[after..end].trim();
            if let Ok(parsed) = serde_json::from_str::<CardsEnvelope>(payload) {
                let mut text = String::with_capacity(content.len());
                text.push_str(&content[..start]);
                text.push_str(&content[end + END.len()..]);
                return (text.trim().to_owned(), parsed.cards);
            }
        }
    }
    (content.trim().to_owned(), Vec::new())
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;
    use serde_json::json;

    #[test]
    fn split_cards_parses_the_fenced_envelope_and_keeps_prose() {
        let reply = "Here is your comparison.\n```json\n{\"cards\":[{\"kind\":\"acquisition_roi\",\
                     \"free_option\":\"Free guide\",\"paid_option\":\"Course 500 EGP\",\
                     \"budget_check\":\"Within learning budget\"}]}\n```";
        let (text, cards) = split_cards(reply);
        assert_eq!(text, "Here is your comparison.");
        assert_eq!(cards.len(), 1);
        assert_eq!(
            cards[0],
            CoachCard::AcquisitionRoi {
                free_option: "Free guide".to_owned(),
                paid_option: "Course 500 EGP".to_owned(),
                budget_check: "Within learning budget".to_owned(),
            }
        );
    }

    #[test]
    fn split_cards_round_trips_every_card_kind_and_ignores_broken_json() {
        let cards = vec![
            CoachCard::WeeklyScorecard {
                headline: "Steady week".to_owned(),
                pillar_momentum: vec![PillarMomentum {
                    pillar: "health".to_owned(),
                    momentum: 72.0,
                }],
                memory_strip_days: 7,
            },
            CoachCard::SupervisorProposal {
                title: "Shift deep work".to_owned(),
                summary: "Move the 9am block to 10am".to_owned(),
            },
            CoachCard::McpApproval {
                server: "chess".to_owned(),
                tool: "log_game".to_owned(),
                arguments: json!({"result": "win"}),
                read_only: false,
            },
        ];
        let payload = json!({ "cards": cards });
        let reply = format!("Done.\n```json\n{payload}\n```");
        let (text, parsed) = split_cards(&reply);
        assert_eq!(text, "Done.");
        assert_eq!(parsed, cards);

        let broken = "Just prose\n```json\n{not json}\n```";
        let (broken_text, none) = split_cards(broken);
        assert_eq!(none.len(), 0);
        assert_eq!(broken_text, broken.trim());
    }
}
