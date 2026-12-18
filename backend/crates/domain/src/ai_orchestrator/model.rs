//! ZDR model tiering for OpenCode Go System 2 calls (Doc 04 §3.2, Doc 09 v3.3).

use super::error::AiOrchestratorError;

/// Default System 2 model for every call: the free OpenCode Go model
/// `subq-savant-1.4-free` ($0 on the Go endpoint, 4M-token context).
pub const DEFAULT_SYSTEM2_MODEL: &str = "subq-savant-1.4-free";

/// Fast daily synthesis tier (Doc 04 §3.2-25).
pub const FAST_TIER_MODELS: [&str; 3] = [
    "subq-savant-1.4-free",
    "deepseek-v4.1-flash",
    "glm-5.3-flash",
];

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

    /// Default ZDR model for this tier. Both tiers default to the free OpenCode
    /// Go model; the paid models stay opt-in overrides.
    #[must_use]
    pub const fn default_model(self) -> &'static str {
        match self {
            Self::Fast => DEFAULT_SYSTEM2_MODEL,
            Self::Heavy => DEFAULT_SYSTEM2_MODEL,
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

/// Validates a model for a specific tier when picking a default. The free
/// default model is routable on both tiers; paid models are limited to the
/// tier that lists them.
///
/// # Errors
///
/// [`AiOrchestratorError::ModelNotAllowed`] when the model is not routable on
/// `tier`.
pub fn validate_model_for_tier(
    model: &str,
    tier: ModelTier,
) -> Result<ModelTier, AiOrchestratorError> {
    let trimmed = model.trim();
    if trimmed == DEFAULT_SYSTEM2_MODEL {
        return Ok(tier);
    }
    let allowed = match tier {
        ModelTier::Fast => FAST_TIER_MODELS.contains(&trimmed),
        ModelTier::Heavy => HEAVY_TIER_MODELS.contains(&trimmed),
    };
    if allowed {
        Ok(tier)
    } else {
        Err(AiOrchestratorError::ModelNotAllowed(trimmed.to_owned()))
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn allowlist_resolves_every_zdr_tier_and_rejects_others() {
        assert_eq!(
            validate_model("subq-savant-1.4-free").unwrap(),
            ModelTier::Fast
        );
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
        assert_eq!(zdr_model_allowlist().len(), 6);
        assert_eq!(ModelTier::Fast.default_model(), "subq-savant-1.4-free");
        assert_eq!(ModelTier::Heavy.default_model(), "subq-savant-1.4-free");
        assert_eq!(
            validate_model_for_tier("subq-savant-1.4-free", ModelTier::Heavy).unwrap(),
            ModelTier::Heavy
        );
        assert!(validate_model_for_tier("deepseek-v4.1-flash", ModelTier::Heavy).is_err());
    }
}
