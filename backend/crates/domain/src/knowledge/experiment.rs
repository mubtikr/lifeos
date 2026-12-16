//! Read/Watch-to-Action Experiment Converter targets (Doc 03 §5.2-5).

/// Length of a converted behavioural experiment in days.
pub const SEVEN_DAY_EXPERIMENT_DAYS: u32 = 7;

/// The three conversion targets of the Experiment Converter.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ExperimentTarget {
    /// [A] A 7-Day Behavioral Experiment.
    SevenDayExperiment,
    /// [B] A New Gradual Micro-Habit (Module 3 capacity-capped).
    MicroHabit,
    /// [C] An Actionable Task Exported to the private ClickUp workspace.
    ClickUpTask,
}

impl ExperimentTarget {
    /// Every accepted conversion target.
    pub const ALL: [Self; 3] = [
        Self::SevenDayExperiment,
        Self::MicroHabit,
        Self::ClickUpTask,
    ];

    /// Wire string stored in `knowledge_experiments.experiment_type`.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::SevenDayExperiment => "seven_day_experiment",
            Self::MicroHabit => "micro_habit",
            Self::ClickUpTask => "clickup_task",
        }
    }

    /// Parses the wire string (case-insensitive).
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        match raw.trim().to_ascii_lowercase().as_str() {
            "seven_day_experiment" => Some(Self::SevenDayExperiment),
            "micro_habit" => Some(Self::MicroHabit),
            "clickup_task" => Some(Self::ClickUpTask),
            _ => None,
        }
    }
}
