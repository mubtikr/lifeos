//! The Stage 2 reality audit and the Over-Constraint Protection rule
//! (Doc 02 §1.2: `Total Discretionary Hours = Total Hours − [Sleep + Job +
//! Commute + Baseline Physiology]`; TASK-101 acceptance criterion 1).

use crate::identity::hours::{WeeklyHours, WeeklyHoursError, HOURS_PER_WEEK};

/// The audited weekly commitments captured by Stage 2 of the wizard.
///
/// Non-negotiables are captured for the record; Doc 02's discretionary formula
/// deliberately excludes them, so they never shrink the computed budget.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RealityAudit {
    /// Average weekly sleep.
    pub sleep_hours: WeeklyHours,
    /// Fixed day-job hours.
    pub job_hours: WeeklyHours,
    /// Weekly commute time.
    pub commute_hours: WeeklyHours,
    /// Baseline physiology (meals, hygiene, wind-down).
    pub baseline_physiology_hours: WeeklyHours,
    /// Non-negotiable anchored hours (prayer, family care), recorded only.
    pub non_negotiables_hours: WeeklyHours,
}

impl RealityAudit {
    /// Validates a complete audit against the 168-hour week.
    pub fn discretionary_budget(self) -> Result<DiscretionaryBudget, AuditError> {
        let committed = self
            .sleep_hours
            .checked_add(self.job_hours)?
            .checked_add(self.commute_hours)?
            .checked_add(self.baseline_physiology_hours)?;
        if committed > WeeklyHours::new(HOURS_PER_WEEK)? {
            return Err(AuditError::CommittedBeyondWeek { committed });
        }
        let available = WeeklyHours::new(HOURS_PER_WEEK)?.checked_sub(committed)?;
        Ok(DiscretionaryBudget(available))
    }
}

/// The audited discretionary capacity of one week.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct DiscretionaryBudget(WeeklyHours);

impl DiscretionaryBudget {
    /// Free (discretionary) weekly hours.
    #[must_use]
    pub const fn available(self) -> WeeklyHours {
        self.0
    }
}

/// Sums the pillar floors and rejects the plan when it exceeds the audited
/// budget, reporting the exact mechanical deficit (AC1).
pub fn enforce_floors(
    budget: DiscretionaryBudget,
    floors: &[WeeklyHours],
) -> Result<WeeklyHours, OverConstraintError> {
    let mut total = WeeklyHours::zero();
    for floor in floors {
        total = total
            .checked_add(*floor)
            .map_err(OverConstraintError::Hours)?;
    }
    if total > budget.available() {
        let deficit = total
            .checked_sub(budget.available())
            .map_err(OverConstraintError::Hours)?;
        return Err(OverConstraintError::Exceeded {
            requested: total,
            available: budget.available(),
            deficit,
        });
    }
    Ok(total)
}

/// Audit inputs that cannot describe a real week.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum AuditError {
    /// Sleep + job + commute + baseline exceeds the 168-hour week.
    #[error("audited commitments of {committed} hours exceed the 168-hour week")]
    CommittedBeyondWeek {
        /// Sum of the audited committed hours.
        committed: WeeklyHours,
    },
    /// Hour arithmetic failure (overflow or negative intermediate value).
    #[error(transparent)]
    Hours(#[from] WeeklyHoursError),
}

/// The mechanical over-constraint: the validator's typed 422 payload.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum OverConstraintError {
    /// Pillar floors ask for more hours than the audited week holds.
    #[error(
        "weekly pillar floors of {requested} hours exceed the audited discretionary capacity of {available} hours by {deficit} hours"
    )]
    Exceeded {
        /// Total weekly hours the floors ask for.
        requested: WeeklyHours,
        /// Audited discretionary hours available.
        available: WeeklyHours,
        /// `requested − available`, exact to four decimal places.
        deficit: WeeklyHours,
    },
    /// Hour arithmetic failure.
    #[error(transparent)]
    Hours(WeeklyHoursError),
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;
    use std::str::FromStr;

    fn hours(value: &str) -> WeeklyHours {
        WeeklyHours::from_str(value).expect("test literals are valid hours")
    }

    fn audit(sleep: &str, job: &str, commute: &str, baseline: &str) -> RealityAudit {
        RealityAudit {
            sleep_hours: hours(sleep),
            job_hours: hours(job),
            commute_hours: hours(commute),
            baseline_physiology_hours: hours(baseline),
            non_negotiables_hours: hours("6"),
        }
    }

    #[test]
    fn discretionary_budget_follows_the_doc_formula() {
        let budget = audit("49", "45", "5", "21")
            .discretionary_budget()
            .expect("committed hours fit in a week");
        assert_eq!(budget.available(), hours("48"));
    }

    #[test]
    fn non_negotiables_do_not_shrink_the_budget() {
        let mut with_anchors = audit("49", "45", "5", "21");
        with_anchors.non_negotiables_hours = hours("30");
        let budget = with_anchors
            .discretionary_budget()
            .expect("committed hours fit in a week");
        assert_eq!(budget.available(), hours("48"));
    }

    #[test]
    fn committed_hours_beyond_a_week_are_rejected() {
        let error = audit("60", "50", "10", "60")
            .discretionary_budget()
            .expect_err("180 committed hours cannot fit in a week");
        assert!(matches!(error, AuditError::CommittedBeyondWeek { .. }));
    }

    #[test]
    fn floors_at_the_budget_pass_exactly() {
        let budget = audit("49", "45", "5", "21")
            .discretionary_budget()
            .expect("valid audit");
        let floors = [hours("20"), hours("28")];
        assert_eq!(enforce_floors(budget, &floors), Ok(hours("48")));
    }

    #[test]
    fn over_constraint_reports_the_exact_deficit() {
        let budget = audit("49", "45", "5", "21")
            .discretionary_budget()
            .expect("valid audit");
        // 42.5 + 12 = 54.5 requested vs 48 available → 6.5 exact deficit.
        let floors = [hours("42.5"), hours("12")];
        let error = enforce_floors(budget, &floors).expect_err("54.5 > 48 must be rejected");
        match error {
            OverConstraintError::Exceeded {
                requested,
                available,
                deficit,
            } => {
                assert_eq!(requested, hours("54.5"));
                assert_eq!(available, hours("48"));
                assert_eq!(deficit, hours("6.5"));
            }
            OverConstraintError::Hours(other) => panic!("unexpected arithmetic error: {other}"),
        }
        // The rendered message carries the exact deficit for the UI.
        let rendered = enforce_floors(budget, &floors).unwrap_err().to_string();
        assert!(rendered.contains("6.5"), "deficit missing from: {rendered}");
    }

    #[test]
    fn a_hundredth_of_an_hour_over_is_still_rejected() {
        let budget = audit("49", "45", "5", "21")
            .discretionary_budget()
            .expect("valid audit");
        let floors = [hours("48.01")];
        let error = enforce_floors(budget, &floors).expect_err("48.01 > 48");
        match error {
            OverConstraintError::Exceeded { deficit, .. } => {
                assert_eq!(deficit, hours("0.01"));
            }
            OverConstraintError::Hours(other) => panic!("unexpected arithmetic error: {other}"),
        }
    }
}
