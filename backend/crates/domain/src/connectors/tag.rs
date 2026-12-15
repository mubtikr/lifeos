//! `WorkspaceTag`: the isolated label of one connected external workspace
//! (Doc 03 §2: `career_income`, `business_mission`).

use std::fmt;
use std::str::FromStr;

/// Upper bound for a workspace tag (matches the natural length of the
/// documented examples while remaining readable in UI pills).
pub const MAX_WORKSPACE_TAG_LEN: usize = 64;

/// Validated workspace tag stored in `external_tasks.workspace_tag`.
#[derive(Debug, Clone, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct WorkspaceTag(String);

/// Why a candidate tag was rejected.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("invalid workspace tag: {0}")]
pub struct WorkspaceTagError(pub String);

impl WorkspaceTag {
    /// Parses and validates a workspace tag: lowercase ASCII letters, digits,
    /// `_` or `-`, at most [`MAX_WORKSPACE_TAG_LEN`] characters.
    pub fn parse(value: &str) -> Result<Self, WorkspaceTagError> {
        let trimmed = value.trim();
        if trimmed.is_empty() {
            return Err(WorkspaceTagError(
                "workspace tag must not be empty".to_owned(),
            ));
        }
        if trimmed.len() > MAX_WORKSPACE_TAG_LEN {
            return Err(WorkspaceTagError(format!(
                "workspace tag must be at most {MAX_WORKSPACE_TAG_LEN} characters"
            )));
        }
        if !trimmed
            .chars()
            .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '_' || c == '-')
        {
            return Err(WorkspaceTagError(
                "workspace tag must use lowercase letters, digits, '_' or '-'".to_owned(),
            ));
        }
        Ok(Self(trimmed.to_owned()))
    }

    /// The validated tag.
    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

impl fmt::Display for WorkspaceTag {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.0)
    }
}

impl FromStr for WorkspaceTag {
    type Err = WorkspaceTagError;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        Self::parse(value)
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn documented_examples_roundtrip() {
        for raw in ["career_income", "business_mission"] {
            let tag = WorkspaceTag::parse(raw).unwrap();
            assert_eq!(tag.as_str(), raw);
            assert_eq!(tag.to_string(), raw);
            assert_eq!(raw.parse::<WorkspaceTag>().unwrap(), tag);
        }
    }

    #[test]
    fn trims_surrounding_whitespace() {
        let tag = WorkspaceTag::parse("  work_2026  ").unwrap();
        assert_eq!(tag.as_str(), "work_2026");
    }

    #[test]
    fn rejects_empty_invalid_and_overlong_tags() {
        assert!(WorkspaceTag::parse("").is_err());
        assert!(WorkspaceTag::parse("   ").is_err());
        assert!(WorkspaceTag::parse("Career Income").is_err());
        assert!(WorkspaceTag::parse("career.income").is_err());
        assert!(WorkspaceTag::parse(&"a".repeat(MAX_WORKSPACE_TAG_LEN + 1)).is_err());
        assert!(WorkspaceTag::parse(&"a".repeat(MAX_WORKSPACE_TAG_LEN)).is_ok());
    }
}
