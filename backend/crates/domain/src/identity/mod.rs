//! Module 1 identity domain (TASK-101): pillars, weekly-hour budgets,
//! the reality audit and the season plan. Pure value objects and deterministic
//! rules — zero database, HTTP or framework imports (Doc 06 §2.2).

pub mod audit;
pub mod chronotype;
pub mod goal;
pub mod hours;
pub mod onboarding;
pub mod pillar;
pub mod season;
pub mod vision;

pub use audit::{
    enforce_floors, AuditError, DiscretionaryBudget, OverConstraintError, RealityAudit,
};
pub use chronotype::{ChronotypeError, ChronotypePreset};
pub use goal::{
    validate_season_plan, BossFightDraft, DailyLeverDraft, GoalError, HierarchyLevel,
    MAX_BOSS_FIGHTS, MAX_STARTER_HABITS,
};
pub use hours::{WeeklyHours, WeeklyHoursError, HOURS_PER_WEEK};
pub use onboarding::OnboardingCompletion;
pub use pillar::{PillarKey, ALL_PILLARS};
pub use season::{season_changed, ActiveSeason, SeasonError};
pub use vision::{validate_vision, PillarVision, VisionError};
