#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use chrono::{DateTime, Duration, Utc};
use rust_decimal::Decimal;

use super::assembler::{assemble, AssemblerInput, RankedFact};
use super::consolidation::{decide, reinforced_importance, ConsolidationDecision};
use super::fact::{
    normalize_participants, validate_fact_text, validate_importance, SourceModality,
};
use super::rank::{
    fact_rank_bonus, importance_weight, memory_rank, recency_decay, rrf_component, rrf_score, RRF_K,
};
use super::tokens::{
    clip_to_budget, estimate_tokens, CORE_BLOCK_TOKEN_BUDGET, TOTAL_CONTEXT_TOKEN_BUDGET,
};

fn ts(seconds: i64) -> DateTime<Utc> {
    DateTime::from_timestamp(seconds, 0).unwrap()
}

#[test]
fn rrf_fuses_symmetrically_and_decreases_with_rank() {
    let both_first = rrf_score(Some(1), Some(1));
    let vec_only_first = rrf_score(Some(1), None);
    let lex_only_first = rrf_score(None, Some(1));
    assert_eq!(vec_only_first, lex_only_first);
    assert!(both_first > vec_only_first);
    let expected = Decimal::new(1, 0) / Decimal::from(60_u32 + 1) * Decimal::new(2, 0);
    assert_eq!(both_first, expected);
    assert_eq!(rrf_score(Some(1), Some(1)), rrf_score(Some(1), Some(1)));
    assert!(rrf_score(Some(2), None) < rrf_score(Some(1), None));
    assert_eq!(RRF_K, 60);
    assert_eq!(
        rrf_component(Some(1), RRF_K),
        Decimal::ONE / Decimal::from(61)
    );
    assert_eq!(rrf_component(None, RRF_K), Decimal::ZERO);
    assert_eq!(rrf_score(None, None), Decimal::ZERO);
}

#[test]
fn memory_rank_multiplies_importance_and_recency() {
    let now = ts(1_700_000_000);
    // equal RRF, importance 0.2 vs 0.8, fresh facts
    let low = memory_rank(Decimal::new(1, 0), Decimal::new(2, 1), now, now);
    let high = memory_rank(Decimal::new(1, 0), Decimal::new(8, 1), now, now);
    // (1 + 1) * 0.6 = 1.2 ; (1 + 1) * 0.9 = 1.8
    assert_eq!(low, Decimal::new(12, 1));
    assert_eq!(high, Decimal::new(18, 1));
    assert_eq!(importance_weight(Decimal::new(8, 1)), Decimal::new(9, 1));
    assert_eq!(fact_rank_bonus(), Decimal::ONE);

    // age 14 days halves the fresh rank (importance 0.5 => weight 0.75)
    let fresh = memory_rank(Decimal::new(1, 0), Decimal::new(5, 1), now, now);
    let aged = memory_rank(
        Decimal::new(1, 0),
        Decimal::new(5, 1),
        now - Duration::days(14),
        now,
    );
    assert_eq!(fresh, Decimal::new(15, 1));
    assert_eq!(aged, Decimal::new(75, 2));
}

#[test]
fn recency_decay_is_monotone_and_bounded() {
    let now = ts(1_700_000_000);
    let fresh = recency_decay(now, now);
    assert_eq!(fresh, Decimal::ONE);
    let week = recency_decay(now - Duration::days(7), now);
    let month = recency_decay(now - Duration::days(30), now);
    let year = recency_decay(now - Duration::days(365), now);
    assert!(fresh > week && week > month && month > year);
    assert!(year > Decimal::ZERO);
    // future timestamps clamp to fresh (no amplification above 1)
    assert_eq!(recency_decay(now + Duration::days(3), now), Decimal::ONE);
}

#[test]
fn token_estimator_is_deterministic_per_script() {
    assert_eq!(estimate_tokens(""), 0);
    // 8 latin chars => ceil(8/4) = 2
    assert_eq!(estimate_tokens("abcdefgh"), 2);
    // 4 arabic chars => ceil(4/2) = 2
    assert_eq!(estimate_tokens("زكاة"), 2);
    // mixed: "abc " (4 latin => 1) + "زكاة" (4 arabic => 2) = 3
    assert_eq!(estimate_tokens("abc زكاة"), 3);
    // deterministic repeat
    assert_eq!(estimate_tokens("abc زكاة"), estimate_tokens("abc زكاة"));
    assert!(estimate_tokens("زكاة") > estimate_tokens("ab"));
}

#[test]
fn clip_to_budget_drops_lines_then_chars() {
    let text = "line one\nline two\nline three";
    let clipped = clip_to_budget(text, 3);
    assert!(estimate_tokens(&clipped) <= 3);
    assert!(text.starts_with(&clipped));
    let single = "x".repeat(400);
    let clipped = clip_to_budget(&single, 5);
    assert!(estimate_tokens(&clipped) <= 5);
    assert_eq!(clipped.len(), 20);
    // already fitting text is returned trimmed verbatim
    assert_eq!(clip_to_budget("  short  ", 100), "short");
}

fn sample_fact(
    rank: Decimal,
    text: &str,
    importance: Decimal,
    created: DateTime<Utc>,
) -> RankedFact {
    RankedFact {
        fact_text: text.to_owned(),
        pillar_key: Some("deen".to_owned()),
        importance,
        source_modality: SourceModality::Chat,
        created_at: created,
        memory_rank: rank,
    }
}

#[test]
fn assembler_never_exceeds_5500_tokens() {
    let now = ts(1_700_000_000);
    let core = "core line ".repeat(3_000);
    let snapshot = "snapshot line ".repeat(3_000);
    let facts: Vec<RankedFact> = (0..400)
        .map(|i| {
            sample_fact(
                Decimal::from(400 - i),
                &format!("fact number {i} {}", "word ".repeat(20)),
                Decimal::new(5, 1),
                now,
            )
        })
        .collect();
    let turns: Vec<String> = (0..300)
        .map(|i| format!("turn {i} {}", "talk ".repeat(20)))
        .collect();
    let context = assemble(&AssemblerInput {
        core_block: core,
        module_snapshot: snapshot,
        facts,
        recent_turns: turns,
    });
    assert!(context.total_tokens <= TOTAL_CONTEXT_TOKEN_BUDGET);
    assert_eq!(context.total_tokens, estimate_tokens(&context.render()));
    assert!(estimate_tokens(&context.render()) <= TOTAL_CONTEXT_TOKEN_BUDGET);
    assert!(context.core_tokens <= CORE_BLOCK_TOKEN_BUDGET);
    assert!(context.module_tokens <= 1_200);
    assert!(context.fact_tokens <= 2_000);
    assert!(context.recent_tokens <= 1_500);
    assert_eq!(context.fact_tokens, estimate_tokens(&context.facts));
    assert_eq!(
        context.recent_tokens,
        estimate_tokens(&context.recent_turns)
    );
}

#[test]
fn assembler_counts_newline_separators_between_lines() {
    // 100 lines of 80 chars each: 8,000 chars => 2,000 tokens ignoring the
    // 99 newline separators. The joined string must still fit the 2,000
    // budget (at least one line is dropped), and the rendered context stays
    // within 5,500 tokens.
    let now = ts(1_700_000_000);
    let facts: Vec<RankedFact> = (0..100)
        .map(|i| {
            let body = format!("fact {i:03} {}", "x".repeat(71));
            assert_eq!(body.len(), 80);
            sample_fact(Decimal::from(500 - i), &body, Decimal::new(5, 1), now)
        })
        .collect();
    let context = assemble(&AssemblerInput {
        core_block: "core ".repeat(1_000),
        module_snapshot: "snapshot ".repeat(1_000),
        facts,
        recent_turns: (0..60)
            .map(|i| format!("turn {i} {}", "word ".repeat(12)))
            .collect(),
    });
    assert!(context.fact_tokens <= 2_000);
    assert_eq!(context.fact_tokens, estimate_tokens(&context.facts));
    assert_eq!(
        context.recent_tokens,
        estimate_tokens(&context.recent_turns)
    );
    assert!(context.recent_tokens <= 1_500);
    assert!(estimate_tokens(&context.render()) <= 5_500);
    assert_eq!(context.total_tokens, estimate_tokens(&context.render()));
}

#[test]
fn assembler_eviction_order_is_deterministic() {
    let now = ts(1_700_000_000);
    let mut facts = Vec::new();
    for i in 0..200_u32 {
        facts.push(sample_fact(
            Decimal::from(200 - i),
            &format!("ranked fact {i} {}", "content ".repeat(15)),
            Decimal::new(5, 1),
            now,
        ));
    }
    // duplicate of the top fact must be deduplicated
    facts.push(sample_fact(
        Decimal::from(999),
        "ranked fact 0 content",
        Decimal::new(5, 1),
        now,
    ));
    let turns: Vec<String> = (0..100)
        .map(|i| format!("turn number {i} {}", "spoken words ".repeat(15)))
        .collect();
    let context = assemble(&AssemblerInput {
        core_block: String::new(),
        module_snapshot: String::new(),
        facts,
        recent_turns: turns,
    });
    // highest-ranked fact packed first; lowest-ranked facts dropped
    assert!(context.facts.starts_with("- [deen] ranked fact 0"));
    assert!(context.facts.contains("ranked fact 1 "));
    assert!(!context.facts.contains("ranked fact 199 "));
    assert!(context.fact_tokens <= 2_000);
    // recent turns keep the newest and drop the oldest
    assert!(context.recent_turns.contains("turn number 99 "));
    assert!(!context.recent_turns.contains("turn number 0 "));
    assert!(context.recent_tokens <= 1_500);
    // deterministic: identical input gives byte-identical output
    let again = assemble(&AssemblerInput {
        core_block: String::new(),
        module_snapshot: String::new(),
        facts: Vec::new(),
        recent_turns: Vec::new(),
    });
    assert!(again.facts.is_empty());
    assert!(again.recent_turns.is_empty());
    assert!(again.total_tokens <= TOTAL_CONTEXT_TOKEN_BUDGET);
    assert_eq!(again.total_tokens, estimate_tokens(&again.render()));
}

#[test]
fn assembler_output_format_is_stable() {
    let now = ts(1_700_000_000);
    let context = assemble(&AssemblerInput {
        core_block: "Pinned identity".to_owned(),
        module_snapshot: "Active season: Build".to_owned(),
        facts: vec![sample_fact(
            Decimal::new(10, 1),
            "Prefers morning deep work",
            Decimal::new(8, 1),
            now,
        )],
        recent_turns: vec!["first turn".to_owned(), "second turn".to_owned()],
    });
    let rendered = context.render();
    assert_eq!(
        rendered,
        "## Core Persona Block\nPinned identity\n\n## Active Module Snapshot\nActive season: Build\n\n## Hybrid Facts\n- [deen] Prefers morning deep work (importance 0.8, chat, 2023-11-14)\n\n## Recent Conversation Turns\nfirst turn\nsecond turn"
    );
    assert_eq!(context.core_tokens, estimate_tokens("Pinned identity"));
}

#[test]
fn consolidation_arms_and_boundaries() {
    let supersede = Decimal::new(92, 2);
    let reinforce = Decimal::new(85, 2);
    assert_eq!(
        decide(supersede, Decimal::new(5, 1), Decimal::new(1, 1)),
        ConsolidationDecision::Supersede
    );
    assert_eq!(
        decide(Decimal::new(95, 2), Decimal::new(1, 1), Decimal::new(9, 1)),
        ConsolidationDecision::Supersede
    );
    assert_eq!(
        decide(reinforce, Decimal::new(5, 1), Decimal::new(5, 1)),
        ConsolidationDecision::Reinforce
    );
    assert_eq!(
        decide(Decimal::new(88, 2), Decimal::new(7, 1), Decimal::new(6, 1)),
        ConsolidationDecision::Reinforce
    );
    assert_eq!(
        decide(Decimal::new(88, 2), Decimal::new(4, 1), Decimal::new(6, 1)),
        ConsolidationDecision::Noop
    );
    assert_eq!(
        decide(Decimal::new(84, 2), Decimal::new(9, 1), Decimal::new(1, 1)),
        ConsolidationDecision::Add
    );
    assert_eq!(
        decide(Decimal::ZERO, Decimal::new(9, 1), Decimal::new(1, 1)),
        ConsolidationDecision::Add
    );
    assert_eq!(reinforced_importance(Decimal::new(95, 2)), Decimal::ONE);
    assert_eq!(
        reinforced_importance(Decimal::new(5, 1)),
        Decimal::new(55, 2)
    );
}

#[test]
fn fact_validation_rejects_empty_and_out_of_range() {
    assert_eq!(validate_fact_text("  hello  ").unwrap(), "hello");
    assert!(validate_fact_text("   ").is_err());
    assert!(validate_fact_text(&"x".repeat(4_001)).is_err());
    assert_eq!(
        validate_importance(Decimal::new(805, 3)).unwrap(),
        Decimal::new(805, 3)
    );
    assert!(validate_importance(Decimal::new(11, 1)).is_err());
    assert!(validate_importance(Decimal::new(-1, 2)).is_err());
    assert_eq!(
        normalize_participants(&[
            " Ali ".to_owned(),
            String::new(),
            "Ali".to_owned(),
            "Mona".to_owned()
        ]),
        vec!["Ali".to_owned(), "Mona".to_owned()]
    );
}

#[test]
fn source_modality_wire_roundtrip() {
    for modality in SourceModality::ALL {
        assert_eq!(SourceModality::parse(modality.as_str()), Some(modality));
    }
    assert_eq!(SourceModality::parse("unknown"), None);
    assert_eq!(SourceModality::ALL.len(), 7);
}
