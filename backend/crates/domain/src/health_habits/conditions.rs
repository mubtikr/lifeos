//! Health conditions and the System 2 safety-constraint evaluator
//! (Doc 03 §3.2-4/5).

use uuid::Uuid;

/// Contraindication key for joint injuries that must nullify high-impact work.
pub const NO_HIGH_IMPACT_RUNNING: &str = "no_high_impact_running";

/// One clinical rule attached to a condition row (`safety_constraints` JSONB).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SafetyConstraint {
    /// Stable machine key, e.g. `no_high_impact_running`.
    pub key: String,
}

/// One `health_conditions` row (Doc 07 §2).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HealthCondition {
    /// Primary key.
    pub id: Uuid,
    /// Human label, e.g. "Patellofemoral knee syndrome".
    pub condition_name: String,
    /// chronic | temporary | latent ….
    pub category: Option<String>,
    /// active | recovering ….
    pub severity: Option<String>,
    /// Structured clinical rules evaluated by System 2.
    pub safety_constraints: Vec<SafetyConstraint>,
    /// Only active conditions contribute contraindications.
    pub active: bool,
}

/// One structured rule returned to System 2 suggestion ranking.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Contraindication {
    /// Machine key the ranking engine matches on.
    pub key: String,
    /// Originating condition.
    pub condition_id: Uuid,
    /// Human label for the rationale card.
    pub condition_name: String,
    /// Condition severity when known.
    pub severity: Option<String>,
}

/// Evaluates every active condition into a deterministic contraindication list.
///
/// Inactive conditions never contribute; duplicate `(key, condition_id)` pairs
/// collapse so a condition that lists a rule twice cannot double-rank it.
#[must_use]
pub fn evaluate_contraindications(conditions: &[HealthCondition]) -> Vec<Contraindication> {
    let mut out = Vec::new();
    for condition in conditions.iter().filter(|condition| condition.active) {
        for constraint in &condition.safety_constraints {
            let key = normalise_key(&constraint.key);
            if key.is_empty() {
                continue;
            }
            out.push(Contraindication {
                key,
                condition_id: condition.id,
                condition_name: condition.condition_name.clone(),
                severity: condition.severity.clone(),
            });
        }
    }
    out.sort_by(|left, right| {
        left.key
            .cmp(&right.key)
            .then_with(|| left.condition_name.cmp(&right.condition_name))
    });
    out.dedup_by(|left, right| left.key == right.key && left.condition_id == right.condition_id);
    out
}

/// Lower-cases and snake-cases a rule key so producers cannot split a rule.
fn normalise_key(raw: &str) -> String {
    raw.split_whitespace()
        .filter(|part| !part.is_empty())
        .map(str::to_ascii_lowercase)
        .collect::<Vec<_>>()
        .join("_")
        .replace('-', "_")
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::{
        evaluate_contraindications, HealthCondition, SafetyConstraint, NO_HIGH_IMPACT_RUNNING,
    };

    fn condition(name: &str, constraints: &[&str], active: bool) -> HealthCondition {
        HealthCondition {
            id: uuid::Uuid::new_v4(),
            condition_name: name.to_owned(),
            category: Some("musculoskeletal".to_owned()),
            severity: Some("active".to_owned()),
            safety_constraints: constraints
                .iter()
                .map(|key| SafetyConstraint {
                    key: (*key).to_owned(),
                })
                .collect(),
            active,
        }
    }

    #[test]
    fn knee_injury_yields_structured_contraindication() {
        let knee = condition(
            "Patellofemoral knee syndrome",
            &[NO_HIGH_IMPACT_RUNNING],
            true,
        );
        let rules = evaluate_contraindications(&[knee]);
        assert_eq!(rules.len(), 1);
        assert_eq!(rules[0].key, NO_HIGH_IMPACT_RUNNING);
        assert_eq!(rules[0].condition_name, "Patellofemoral knee syndrome");
        assert_eq!(rules[0].severity.as_deref(), Some("active"));
    }

    #[test]
    fn inactive_conditions_never_contribute() {
        let knee = condition("Healed knee injury", &[NO_HIGH_IMPACT_RUNNING], false);
        let rules = evaluate_contraindications(&[knee]);
        assert!(
            rules.is_empty(),
            "inactive conditions never contribute: {rules:?}"
        );
    }

    #[test]
    fn keys_are_normalised_and_deduplicated() {
        let thigh = condition(
            "Quadriceps strain",
            &["No High-Impact Running", "no_high_impact_running"],
            true,
        );
        let rules = evaluate_contraindications(&[thigh]);
        assert_eq!(rules.len(), 1);
        assert_eq!(rules[0].key, NO_HIGH_IMPACT_RUNNING);
    }

    #[test]
    fn rules_sort_by_key_then_condition() {
        let asthma = condition("Exercise-induced asthma", &["no_cold_air_sprints"], true);
        let knee = condition(
            "Patellofemoral knee syndrome",
            &[NO_HIGH_IMPACT_RUNNING],
            true,
        );
        let rules = evaluate_contraindications(&[knee, asthma]);
        let keys: Vec<&str> = rules.iter().map(|rule| rule.key.as_str()).collect();
        assert_eq!(keys, vec!["no_cold_air_sprints", NO_HIGH_IMPACT_RUNNING]);
    }
}
