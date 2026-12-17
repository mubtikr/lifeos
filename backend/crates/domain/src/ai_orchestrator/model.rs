//! ZDR model tiering for OpenCode Go System 2 calls (Doc 04 §3.2, Doc 09 v3.3).

use super::error::AiOrchestratorError;

/// Default fast-tier System 2 model for every call (Doc 09 v3.3 addendum).
pub const DEFAULT_SYSTEM2_MODEL: &str = "deepseek-v4.1-flash";

/// Fast daily synthesis tier (Doc 04 §3.2-25).
pub const FAST_TIER_MODELS: [&str; 2] = ["deepseek-v4.1-flash", "glm-5.3-flash"];

/// Heavy strategy & correlation tier (Doc 04 §3.2-26).
pub const HEAVY_TIER_MODELS: [&str; 3] = ["kimi-k3", "qwen3.8-max", "glm-5.3"];

/// Every routable System 2 model is a 0-Day ZDR model on OpenCode Go
/// (Doc 04 §3.1-23).
#[must_use]
pub fn zdr_model_allowlist() -> Vec<&'static str> {
    let mut models = Vec::with_capacity(FAST_TIER_MODELS.len() + HEAVY_TIER_MODELS.len());
    models.extend(FAST_TIER_MODELS);
    models.extend(HEAVY_TIER_MODELS);
    models
}

/// The two System 2 model tiers (Doc 04 §3.2).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ModelTier {
    /// Fast daily synthesis (morning briefing, chat replies, rituals).
    Fast,
    /// Heavy strategy & correlation (weekly review, quarterly recalibration).
    Heavy,
}

impl ModelTier {
    /// Stable wire string used in logs and tests.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Fast => "fast",
            Self::Heavy => "heavy",
        }
    }

    /// Default ZDR model for this tier.
    #[must_use]
    pub const fn default_model(self) -> &'static str {
        match self {
            Self::Fast => DEFAULT_SYSTEM2_MODEL,
            Self::Heavy => "kimi-k3",
        }
    }
}

/// Validates a model name against the ZDR allowlist and resolves its tier.
///
/// # Errors
///
/// [`AiOrchestratorError::ModelNotAllowed`] when the model is not a 0-Day ZDR
/// OpenCode Go model (Doc 04 §3.1-23; Doc 08 §4 security rule).
pub fn validate_model(model: &str) -> Result<ModelTier, AiOrchestratorError> {
    let trimmed = model.trim();
    if FAST_TIER_MODELS.contains(&trimmed) {
        return Ok(ModelTier::Fast);
    }
    if HEAVY_TIER_MODELS.contains(&trimmed) {
        return Ok(ModelTier::Heavy);
    }
    Err(AiOrchestratorError::ModelNotAllowed(trimmed.to_owned()))
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn allowlist_resolves_every_zdr_tier_and_rejects_others() {
        assert_eq!(
            validate_model("deepseek-v4.1-flash").unwrap(),
            ModelTier::Fast
        );
        assert_eq!(validate_model("glm-5.3-flash").unwrap(), ModelTier::Fast);
        assert_eq!(validate_model("kimi-k3").unwrap(), ModelTier::Heavy);
        assert_eq!(validate_model("qwen3.8-max").unwrap(), ModelTier::Heavy);
        assert_eq!(validate_model("glm-5.3").unwrap(), ModelTier::Heavy);
        assert_eq!(
            validate_model("gpt-4o"),
            Err(AiOrchestratorError::ModelNotAllowed("gpt-4o".to_owned()))
        );
        assert_eq!(zdr_model_allowlist().len(), 5);
        assert_eq!(ModelTier::Fast.default_model(), DEFAULT_SYSTEM2_MODEL);
    }
}
