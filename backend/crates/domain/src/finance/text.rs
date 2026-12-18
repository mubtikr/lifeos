//! Arabic-aware text helpers shared by quick-add parsing and ledger search.

/// Converts Arabic-Indic / Extended Arabic-Indic digits and separators to
/// their ASCII equivalents, leaving every other character untouched.
#[must_use]
pub fn normalise_digits(input: &str) -> String {
    input
        .chars()
        .map(|character| match character {
            '\u{0660}'..='\u{0669}' | '\u{06F0}'..='\u{06F9}' => {
                let base = if character <= '\u{0669}' {
                    u32::from('\u{0660}')
                } else {
                    u32::from('\u{06F0}')
                };
                char::from_u32(u32::from(character) - base + u32::from(b'0')).unwrap_or(character)
            }
            '\u{066B}' | '\u{06D4}' => '.',
            '\u{066C}' => ',',
            other => other,
        })
        .collect()
}

/// Normalises text for case- and diacritic-insensitive substring search.
///
/// Mirrors the PostgreSQL `finance_normalize_text` function from migration
/// `20261219000001_finance_ledger_expansion`: strips harakat/tatweel,
/// unifies alef/yeh/teh-marbuta/keheh variants, converts Arabic-Indic digits
/// and lowercases.
#[must_use]
pub fn normalize_for_search(input: &str) -> String {
    let folded: String = input
        .chars()
        .filter(|character| !matches!(character, '\u{064B}'..='\u{065F}' | '\u{0670}' | '\u{0640}'))
        .map(|character| match character {
            '\u{0623}' | '\u{0625}' | '\u{0622}' | '\u{0671}' => '\u{0627}',
            '\u{0649}' | '\u{0626}' | '\u{06CC}' => '\u{064A}',
            '\u{0624}' => '\u{0648}',
            '\u{0629}' => '\u{0647}',
            '\u{06A9}' => '\u{0643}',
            other => other,
        })
        .collect();
    normalise_digits(&folded).to_lowercase()
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn converts_arabic_indic_digits_and_separators() {
        assert_eq!(normalise_digits("٥٠٫٢٥"), "50.25");
        assert_eq!(normalise_digits("۱٬۲۰۰"), "1,200");
    }

    #[test]
    fn folds_arabic_variants_and_strips_diacritics() {
        assert_eq!(normalize_for_search("أُوْبَر"), "اوبر");
        assert_eq!(normalize_for_search("قهوة"), "قهوه");
        assert_eq!(normalize_for_search("مصطفى"), "مصطفي");
        assert_eq!(normalize_for_search("٥٠ تاكسي"), "50 تاكسي");
        assert_eq!(normalize_for_search("ZAYED COFFEE"), "zayed coffee");
    }
}
