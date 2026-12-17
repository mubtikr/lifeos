//! Deterministic JSONPath / structured-field metric extractor (Doc 03 §4.3
//! mode 1: "a deterministic JSONPath / structured-field extractor (e.g.
//! `$.rapid.rating`)").
//!
//! Supported forms (documented subset — every Doc 03 / Doc 08 example):
//! - `$` — the root value
//! - `.key` — object member (bare keys, segments until `.` or `[`)
//! - `['key']` / `["key"]` — quoted object member
//! - `[index]` — array element by zero-based index
//! - `.*` `[*]` — array elements (result is the first element; the metric
//!   extractor requires a scalar, so wildcards are resolved deterministically
//!   to their first element)

use rust_decimal::Decimal;
use serde_json::Value;

use super::error::McpHubError;

/// Extracts the value at `path` from `root`.
///
/// # Errors
///
/// [`McpHubError::ExtractionFailed`] for malformed paths, missing members,
/// out-of-range indices or scalar traversal into a non-container value.
pub fn extract(root: &Value, path: &str) -> Result<Value, McpHubError> {
    let failed = |detail: &str| McpHubError::ExtractionFailed {
        path: path.to_owned(),
        detail: detail.to_owned(),
    };
    let trimmed = path.trim();
    if trimmed.is_empty() {
        return Err(failed("empty JSONPath expression"));
    }
    let tokens = tokenize(trimmed, &failed)?;
    let mut current = root;
    for token in tokens {
        current = match token {
            Token::Key(key) => current
                .get(&key)
                .ok_or_else(|| failed("member not found"))?,
            Token::Index(index) => current
                .as_array()
                .ok_or_else(|| failed("index applied to a non-array value"))?
                .get(index)
                .ok_or_else(|| failed("array index out of range"))?,
            Token::Wildcard => match current {
                Value::Array(items) => items.first().ok_or_else(|| failed("empty array"))?,
                Value::Object(map) => map.values().next().ok_or_else(|| failed("empty object"))?,
                _ => return Err(failed("wildcard applied to a scalar value")),
            },
        };
    }
    Ok(current.clone())
}

/// Extracts a decimal number at `path` (JSON numbers and numeric strings are
/// accepted; never f64 — `rust_decimal::Decimal` only, Doc 06 §2.3-4).
///
/// # Errors
///
/// [`McpHubError::ExtractionFailed`] when the path fails or the leaf is not a
/// finite decimal.
pub fn extract_decimal(root: &Value, path: &str) -> Result<Decimal, McpHubError> {
    use std::str::FromStr;

    let value = extract(root, path)?;
    let decimal = match value {
        Value::Number(number) => number
            .to_string()
            .parse::<Decimal>()
            .map_err(|_| non_numeric(path))?,
        Value::String(text) => Decimal::from_str(text.trim()).map_err(|_| non_numeric(path))?,
        _ => return Err(non_numeric(path)),
    };
    Ok(decimal)
}

fn non_numeric(path: &str) -> McpHubError {
    McpHubError::ExtractionFailed {
        path: path.to_owned(),
        detail: "value is not a decimal number".to_owned(),
    }
}

enum Token {
    Key(String),
    Index(usize),
    Wildcard,
}

fn tokenize(expr: &str, fail: &dyn Fn(&str) -> McpHubError) -> Result<Vec<Token>, McpHubError> {
    if !expr.starts_with('$') {
        return Err(fail("JSONPath must start with '$'"));
    }
    let mut tokens = Vec::new();
    let mut rest = &expr[1..];
    while !rest.is_empty() {
        if let Some(after) = rest.strip_prefix('.') {
            if let Some(wildcard) = after.strip_prefix('*') {
                tokens.push(Token::Wildcard);
                rest = wildcard;
                continue;
            }
            let end = after.find(['.', '[']).unwrap_or(after.len());
            if end == 0 {
                return Err(fail("empty member name after '.'"));
            }
            tokens.push(Token::Key(after[..end].to_owned()));
            rest = &after[end..];
        } else if let Some(after) = rest.strip_prefix('[') {
            let close = after
                .find(']')
                .ok_or_else(|| fail("unterminated '[' in JSONPath"))?;
            let inner = after[..close].trim();
            if inner == "*" {
                tokens.push(Token::Wildcard);
            } else if let Some(quoted) = inner
                .strip_prefix('\'')
                .and_then(|value| value.strip_suffix('\''))
                .or_else(|| {
                    inner
                        .strip_prefix('"')
                        .and_then(|value| value.strip_suffix('"'))
                })
            {
                tokens.push(Token::Key(quoted.to_owned()));
            } else {
                let index = inner
                    .parse::<usize>()
                    .map_err(|_| fail("array index must be a non-negative integer"))?;
                tokens.push(Token::Index(index));
            }
            rest = &after[close + 1..];
        } else {
            return Err(fail("unexpected character in JSONPath"));
        }
    }
    Ok(tokens)
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;
    use serde_json::json;

    #[test]
    fn jsonpath_extracts_rapid_rating_from_chess_stats_payload() {
        let payload = json!({"rapid": {"rating": 485, "games": 12}});
        assert_eq!(
            extract_decimal(&payload, "$.rapid.rating").unwrap(),
            Decimal::from(485)
        );
        assert_eq!(extract(&payload, "$.rapid.rating").unwrap(), json!(485));
    }

    #[test]
    fn jsonpath_supports_bracket_keys_indices_and_wildcards() {
        let payload = json!({
            "rapid": {"rating": 485},
            "games": [{"result": "win", "elo": 512}, {"result": "loss"}]
        });
        assert_eq!(
            extract(&payload, "$['rapid']['rating']").unwrap(),
            json!(485)
        );
        assert_eq!(extract(&payload, "$.games[0].elo").unwrap(), json!(512));
        assert_eq!(
            extract(&payload, "$.games[*].result").unwrap(),
            json!("win")
        );
        assert_eq!(extract(&payload, "$.games.*.result").unwrap(), json!("win"));
    }

    #[test]
    fn jsonpath_accepts_numeric_strings_and_rejects_missing_or_non_numeric_leaves() {
        let payload = json!({"rapid": {"rating": "485.5"}, "name": "chess"});
        assert_eq!(
            extract_decimal(&payload, "$.rapid.rating").unwrap(),
            "485.5".parse::<Decimal>().unwrap()
        );
        let missing = extract_decimal(&payload, "$.rapid.blitz").unwrap_err();
        assert!(matches!(missing, McpHubError::ExtractionFailed { .. }));
        let non_numeric = extract_decimal(&payload, "$.name").unwrap_err();
        assert!(matches!(non_numeric, McpHubError::ExtractionFailed { .. }));
        assert!(extract(&payload, "rapid.rating").is_err());
        assert!(extract(&payload, "$.games[0]").is_err());
        assert!(extract(&payload, "$.name[0]").is_err());
    }
}
