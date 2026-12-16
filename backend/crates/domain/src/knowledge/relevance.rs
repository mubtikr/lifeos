//! Deterministic Goal Relevance Score against the Active Season
//! (Doc 04 §4.2 GoalImpact bands; Doc 03 §5.2-8/9).
//!
//! Tokens of the Active Season name and Boss Fight titles are matched against
//! the resource title and topic tags: a direct overlap lands in the 0.7–1.0
//! band (advancing the season), no overlap lands at 0.1 (discretionary).

use rust_decimal::Decimal;

/// Words ignored when tokenizing titles and season goals.
const STOPWORDS: &[&str] = &[
    "the", "and", "for", "with", "from", "into", "your", "this", "that", "are", "was", "were",
    "have", "has", "had", "how", "why", "what", "when", "where", "who", "will", "can", "not",
    "but", "you", "our", "their", "its", "to", "of", "in", "on", "at", "by", "or", "is", "it",
    "as", "be", "my", "an", "a", "up", "out", "over", "more", "most", "all", "one", "two",
];

/// Lowercases and splits text into deduped topical tokens (length ≥ 2,
/// stopwords dropped). Used for scoring, RAG queries and catalog matching.
#[must_use]
pub fn tokenize(text: &str) -> Vec<String> {
    let mut tokens: Vec<String> = Vec::new();
    for word in text.split(|character: char| !character.is_alphanumeric()) {
        let lowered = word.to_lowercase();
        if lowered.chars().count() < 2
            || STOPWORDS.contains(&lowered.as_str())
            || tokens.contains(&lowered)
        {
            continue;
        }
        tokens.push(lowered);
    }
    tokens
}

/// Deterministic Goal Relevance Score in `0.1..=1.0`, rounded to 4 decimals
/// (`knowledge_items.goal_relevance_score NUMERIC(5,4)`).
///
/// * Any token overlap with the Active Season / Boss Fight titles → `0.7 + 0.3 × coverage`.
/// * No overlap (or no goal context) → `0.1`.
#[must_use]
pub fn score(
    item_title: &str,
    item_topics: &[String],
    active_season: Option<&str>,
    boss_fights: &[String],
) -> Decimal {
    let mut goal_tokens: Vec<String> = Vec::new();
    if let Some(season) = active_season {
        goal_tokens.extend(tokenize(season));
    }
    for fight in boss_fights {
        goal_tokens.extend(tokenize(fight));
    }
    goal_tokens.sort();
    goal_tokens.dedup();

    let mut item_tokens = tokenize(item_title);
    for topic in item_topics {
        item_tokens.extend(tokenize(topic));
    }
    item_tokens.sort();
    item_tokens.dedup();

    if goal_tokens.is_empty() || item_tokens.is_empty() {
        return Decimal::new(1, 1);
    }
    let matched = item_tokens
        .iter()
        .filter(|token| goal_tokens.contains(token))
        .count();
    if matched == 0 {
        return Decimal::new(1, 1);
    }
    let matched = Decimal::from(u32::try_from(matched).unwrap_or(u32::MAX));
    let total = Decimal::from(u32::try_from(item_tokens.len()).unwrap_or(u32::MAX));
    let coverage = matched / total;
    (Decimal::new(7, 1) + Decimal::new(3, 1) * coverage).round_dp(4)
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn relevance_scores_directly_advancing_items_high() {
        let fights = vec!["Launch B2B pricing and customer acquisition".to_owned()];
        let score = score(
            "The Lean Startup",
            &["pricing".to_owned(), "customer acquisition".to_owned()],
            Some("Build My Business"),
            &fights,
        );
        assert!(
            score >= Decimal::new(7, 1),
            "score {score} must be in 0.7–1.0"
        );
        assert!(score <= Decimal::from(1));
    }

    #[test]
    fn relevance_scores_unrelated_items_low() {
        let fights = vec!["Launch B2B pricing and customer acquisition".to_owned()];
        let score = score(
            "General History Vol. 1",
            &["history".to_owned(), "civilisations".to_owned()],
            Some("Build My Business"),
            &fights,
        );
        assert_eq!(score, Decimal::new(1, 1));
        assert!(
            score <= Decimal::new(3, 1),
            "score {score} must be in 0.1–0.3"
        );
    }

    #[test]
    fn relevance_without_goal_context_is_low_and_deterministic() {
        let first = score("Chess Openings", &["chess".to_owned()], None, &[]);
        let second = score("Chess Openings", &["chess".to_owned()], None, &[]);
        assert_eq!(first, Decimal::new(1, 1));
        assert_eq!(first, second);
    }

    #[test]
    fn tokenize_drops_stopwords_and_dedupes_arabic_and_english() {
        let tokens = tokenize("The Pricing of the Pricing & التسعير");
        assert_eq!(tokens, vec!["pricing".to_owned(), "التسعير".to_owned()]);
    }
}
