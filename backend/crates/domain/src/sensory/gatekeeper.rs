//! Laya Schema #5 Utterance Gatekeeper (Doc 03 §5 Stage 3, Doc 04 §4).
//!
//! Classifies bilingual Arabic/English transcripts locally so smalltalk and
//! noise can be dropped in RAM before any System 2 token is spent.

use chrono::{
    DateTime, Datelike, Duration, FixedOffset, NaiveDate, Offset, TimeZone, Timelike, Utc,
};
use serde::{Deserialize, Serialize};

/// The eight Schema #5 gatekeeper classes.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum GatekeeperClass {
    /// A concrete meeting decision.
    MeetingDecision,
    /// The user promised to do something.
    CommitmentByMe,
    /// Someone else promised the user something.
    CommitmentToMe,
    /// A captured idea for the second brain.
    IdeaSecondBrain,
    /// An insight about another person.
    PeopleInsight,
    /// A family moment worth remembering.
    FamilyMoment,
    /// Small talk that should never reach System 2.
    CasualSmalltalk,
    /// Noise/empty speech ignored immediately.
    NoiseIgnore,
}

impl GatekeeperClass {
    /// Stable wire label.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::MeetingDecision => "meeting_decision",
            Self::CommitmentByMe => "commitment_by_me",
            Self::CommitmentToMe => "commitment_to_me",
            Self::IdeaSecondBrain => "idea_second_brain",
            Self::PeopleInsight => "people_insight",
            Self::FamilyMoment => "family_moment",
            Self::CasualSmalltalk => "casual_smalltalk",
            Self::NoiseIgnore => "noise_ignore",
        }
    }

    /// Whether the utterance deserves System 2 distillation.
    #[must_use]
    pub const fn worth_remembering(self) -> bool {
        !matches!(self, Self::CasualSmalltalk | Self::NoiseIgnore)
    }

    /// Live whisper urgency (`0..3`, Doc 03 §5 Stage 3).
    #[must_use]
    pub const fn urgency(self) -> u8 {
        match self {
            Self::CommitmentByMe | Self::CommitmentToMe => 2,
            Self::MeetingDecision | Self::FamilyMoment | Self::PeopleInsight => 1,
            Self::IdeaSecondBrain | Self::CasualSmalltalk | Self::NoiseIgnore => 0,
        }
    }
}

/// Result of gating one transcript utterance.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Classification {
    /// Predicted Schema #5 class.
    pub class: GatekeeperClass,
    /// Whether System 2 should distill it.
    pub worth_remembering: bool,
    /// Live whisper urgency (`0..3`).
    pub live_whisper_urgency: u8,
}

/// Normalizes Arabic/English transcript text for keyword matching.
#[must_use]
pub fn normalize(text: &str) -> String {
    let mut out = String::with_capacity(text.len());
    for ch in text.chars() {
        // Drop Arabic diacritics and tatweel.
        if ('\u{064B}'..='\u{065F}').contains(&ch)
            || ch == '\u{0670}'
            || ch == '\u{0640}'
            || ch.is_control()
        {
            continue;
        }
        let mapped = match ch {
            'أ' | 'إ' | 'آ' | 'ٱ' => 'ا',
            'ى' | 'ئ' => 'ي',
            'ة' => 'ه',
            'ؤ' => 'و',
            other => other,
        };
        for lower in mapped.to_lowercase() {
            out.push(lower);
        }
    }
    out.split_whitespace().collect::<Vec<_>>().join(" ")
}

/// Lexicon of Schema #5 keyword rules.
struct RuleSet {
    to_me: &'static [&'static str],
    by_me: &'static [&'static str],
    meeting: &'static [&'static str],
    family: &'static [&'static str],
    people: &'static [&'static str],
    idea: &'static [&'static str],
}

const RULES: RuleSet = RuleSet {
    to_me: &[
        "قالت هتبعت",
        "قال هيبعت",
        "قالت هترسل",
        "قال هيرسل",
        "هتبعتلي",
        "هتبعت لي",
        "هترسلي",
        "وعدني",
        "وعدتني",
        "said she will send",
        "said he will send",
        "said she would send",
        "said he would send",
        "will send me",
        "would send me",
        "promised me",
        "told me she will",
        "told me he will",
    ],
    by_me: &[
        "هبعتلك",
        "هبعت لك",
        "هبعت",
        "هرسل",
        "هراسلك",
        "هكلم",
        "هخلص",
        "هجهز",
        "هعمل",
        "i'll send",
        "i will send",
        "i'll share",
        "i will share",
        "i'll finish",
        "i will finish",
        "i'll get back",
        "i will get back",
        "i'll follow up",
        "i will follow up",
        "i promise",
        "i'll deliver",
        "i will deliver",
    ],
    meeting: &[
        "اتفقنا",
        "قرار",
        "القرار",
        "خلصنا",
        "we decided",
        "decision is",
        "agreed to",
        "let's go with",
        "we agreed",
    ],
    family: &[
        "العيله",
        "العائله",
        "ماما",
        "بابا",
        "امي",
        "ابي",
        "عيد ميلاد",
        "family",
        "mom",
        "dad",
        "birthday",
    ],
    people: &[
        "بيفضل",
        "بيحب",
        "بيكره",
        "بيحبش",
        "بيرتاح",
        "شخصيته",
        "prefers",
        "likes",
        "dislikes",
        "doesn't like",
        "personality",
    ],
    idea: &[
        "فكره",
        "فكرة",
        "idea",
        "note to self",
        "خطر ببالي",
        "لازم نجرب",
        "maybe we should",
    ],
};

const FILLERS: &[&str] = &[
    "اه", "اها", "امم", "اممم", "طيب", "تمام", "ماشي", "اوك", "اوكي", "ok", "okay", "uh", "um",
    "umm", "hmm", "yes", "no",
];

fn contains_any(haystack: &str, needles: &[&str]) -> bool {
    needles.iter().any(|needle| haystack.contains(needle))
}

/// Classifies one utterance (Arabic or English).
#[must_use]
pub fn classify(text: &str) -> Classification {
    let normalized = normalize(text);
    let words: Vec<&str> = normalized.split_whitespace().collect();
    let class = if normalized.is_empty()
        || words
            .iter()
            .all(|word| FILLERS.contains(&word.trim_matches(|ch: char| !ch.is_alphanumeric())))
    {
        GatekeeperClass::NoiseIgnore
    } else if contains_any(&normalized, RULES.to_me) {
        GatekeeperClass::CommitmentToMe
    } else if contains_any(&normalized, RULES.by_me) {
        GatekeeperClass::CommitmentByMe
    } else if contains_any(&normalized, RULES.meeting) {
        GatekeeperClass::MeetingDecision
    } else if contains_any(&normalized, RULES.family) {
        GatekeeperClass::FamilyMoment
    } else if contains_any(&normalized, RULES.people) {
        GatekeeperClass::PeopleInsight
    } else if contains_any(&normalized, RULES.idea) {
        GatekeeperClass::IdeaSecondBrain
    } else {
        GatekeeperClass::CasualSmalltalk
    };
    Classification {
        class,
        worth_remembering: class.worth_remembering(),
        live_whisper_urgency: class.urgency(),
    }
}

/// Detects the "Pause Listening" voice command (Arabic/English).
#[must_use]
pub fn pause_requested(text: &str) -> bool {
    let normalized = normalize(text);
    [
        "pause listening",
        "stop listening",
        "pause capture",
        "lifeos pause",
        "توقف عن الاستماع",
        "اوقف الاستماع",
        "ايقاف الاستماع",
        "وقف الاستماع",
        "اسكت",
    ]
    .iter()
    .any(|needle| normalized.contains(&normalize(needle)))
}

/// Detects the "Forget Last 5 Minutes" voice command (Arabic/English).
#[must_use]
pub fn forget_requested(text: &str) -> bool {
    let normalized = normalize(text);
    [
        "forget the last 5 minutes",
        "forget last 5 minutes",
        "forget the last five minutes",
        "forget last five minutes",
        "delete the last 5 minutes",
        "erase the last 5 minutes",
        "lifeos forget",
        "انسى اخر 5 دقايق",
        "انسى اخر خمس دقايق",
        "انسى اخر 5 دقائق",
        "انسى اخر خمس دقائق",
        "امسح اخر 5 دقايق",
        "امسح اخر خمس دقايق",
        "امسح اخر 5 دقائق",
        "امسح اخر خمس دقائق",
        "انسي اخر",
    ]
    .iter()
    .any(|needle| normalized.contains(&normalize(needle)))
}

/// Extracts a person name from Arabic `يا <name>` / `<name> قالت` or English
/// `with <Name>` / `<Name> said` phrasing.
#[must_use]
pub fn extract_person(text: &str) -> Option<String> {
    let raw_words: Vec<&str> = text.split_whitespace().collect();
    let cleaned: Vec<String> = raw_words
        .iter()
        .map(|word| {
            word.trim_matches(|ch: char| {
                !ch.is_alphanumeric() && !('\u{0600}'..='\u{06FF}').contains(&ch)
            })
            .to_owned()
        })
        .collect();
    let normalized: Vec<String> = cleaned.iter().map(|word| normalize(word)).collect();
    for (index, word) in normalized.iter().enumerate() {
        if word == "يا" {
            if let Some(next) = cleaned.get(index + 1).filter(|name| !name.is_empty()) {
                return Some(next.clone());
            }
        }
        if matches!(word.as_str(), "قالت" | "قال") {
            let candidate = index.checked_sub(1).and_then(|prev| {
                let previous = cleaned.get(prev)?;
                let eligible =
                    previous.chars().count() > 1 && !FILLERS.contains(&normalized[prev].as_str());
                eligible.then(|| previous.clone())
            });
            if let Some(name) = candidate {
                return Some(name);
            }
        }
        if matches!(word.as_str(), "with" | "from") {
            if let Some(next) = cleaned
                .get(index + 1)
                .filter(|name| name.chars().next().is_some_and(char::is_uppercase))
            {
                return Some(next.clone());
            }
        }
        if word == "said" && index > 0 {
            if let Some(previous) = cleaned
                .get(index - 1)
                .filter(|name| name.chars().next().is_some_and(char::is_uppercase))
            {
                return Some(previous.clone());
            }
        }
    }
    None
}

/// Extracts an ID token (`Q3`, `API`, `spec`) mentioned in the promise for the
/// distilled title when present.
#[must_use]
pub fn extract_focus_terms(text: &str) -> Vec<String> {
    text.split_whitespace()
        .map(|word| {
            word.trim_matches(|ch: char| {
                !ch.is_alphanumeric() && !('\u{0600}'..='\u{06FF}').contains(&ch)
            })
        })
        .filter(|word| {
            let has_latin_upper = word.chars().any(|ch| ch.is_ascii_uppercase());
            let has_digit = word.chars().any(|ch| ch.is_ascii_digit());
            word.chars().count() >= 2 && (has_latin_upper || has_digit)
        })
        .map(str::to_owned)
        .collect()
}

/// Resolves a due instant from Arabic/English day and time hints, falling back
/// to tomorrow 09:00 local.
#[must_use]
pub fn extract_due_at(text: &str, now: DateTime<Utc>, utc_offset_minutes: i32) -> DateTime<Utc> {
    let normalized = normalize(text);
    let offset = match FixedOffset::east_opt(utc_offset_minutes.clamp(-14 * 60, 14 * 60) * 60) {
        Some(offset) => offset,
        None => Utc.fix(),
    };
    let local_now = now.with_timezone(&offset);
    let today = local_now.date_naive();
    let weekday = i64::from(local_now.weekday().num_days_from_sunday());
    let day_ahead = |target: i64| -> i64 {
        let delta = (target - weekday).rem_euclid(7);
        if delta == 0 {
            7
        } else {
            delta
        }
    };
    let weekday_needles: [(&str, i64); 14] = [
        ("الاحد", 0),
        ("الاتنين", 1),
        ("الاثنين", 1),
        ("التلات", 2),
        ("الثلاثاء", 2),
        ("الاربع", 3),
        ("الاربعاء", 3),
        ("الخميس", 4),
        ("الجمعة", 5),
        ("الجمعه", 5),
        ("السبت", 6),
        ("sunday", 0),
        ("monday", 1),
        ("tuesday", 2),
    ];
    let english_days: [(&str, i64); 4] = [
        ("wednesday", 3),
        ("thursday", 4),
        ("friday", 5),
        ("saturday", 6),
    ];
    let date = if normalized.contains("النهارده") || normalized.contains("today") {
        today
    } else if normalized.contains("بكرة")
        || normalized.contains("بكره")
        || normalized.contains("tomorrow")
    {
        today + Duration::days(1)
    } else {
        let matched = weekday_needles
            .iter()
            .chain(english_days.iter())
            .find(|(needle, _)| normalized.contains(needle))
            .map(|(_, target)| *target);
        match matched {
            Some(target) => today + Duration::days(day_ahead(target)),
            None => today + Duration::days(1),
        }
    };
    let hour: u32 = if normalized.contains("بعد الضهر")
        || normalized.contains("afternoon")
        || normalized.contains("pm")
    {
        15
    } else if normalized.contains("بالليل") || normalized.contains("evening") {
        19
    } else {
        9
    };
    let local = NaiveDate::from_ymd_opt(date.year(), date.month(), date.day())
        .and_then(|date| date.and_hms_opt(hour, 0, 0));
    match local.and_then(|naive| offset.from_local_datetime(&naive).single()) {
        Some(datetime) => datetime.with_timezone(&Utc),
        None => now + Duration::days(1),
    }
}

/// Human label for a commitment direction stored on `commitments.direction`.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum CommitmentDirection {
    /// `owed_by_me` — the user promised someone.
    OwedByMe,
    /// `waiting_for` — someone promised the user.
    WaitingFor,
}

impl CommitmentDirection {
    /// Database/wire value.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::OwedByMe => "owed_by_me",
            Self::WaitingFor => "waiting_for",
        }
    }
}

/// Builds a short commitment description from the utterance.
#[must_use]
pub fn commitment_title(text: &str) -> String {
    let trimmed = text.trim();
    let chars: Vec<char> = trimmed.chars().collect();
    if chars.len() <= 160 {
        trimmed.to_owned()
    } else {
        let mut short: String = chars.into_iter().take(157).collect();
        short.push('…');
        short
    }
}

/// Formats a local-time hour for tests/helpers without exposing timezones.
#[must_use]
pub fn local_hour(now: DateTime<Utc>, utc_offset_minutes: i32) -> u32 {
    let shifted = now + Duration::minutes(i64::from(utc_offset_minutes));
    shifted.hour()
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used)]

    use super::*;

    fn fixed_now() -> DateTime<Utc> {
        Utc.with_ymd_and_hms(2026, 12, 18, 10, 0, 0).unwrap()
    }

    #[test]
    fn doc07_fixture_1_is_commitment_by_me() {
        let text = "تمام يا خالد هبعتلك الـ API spec يوم التلات الصبح إن شاء الله";
        let result = classify(text);
        assert_eq!(result.class, GatekeeperClass::CommitmentByMe);
        assert!(result.worth_remembering);
        assert_eq!(result.live_whisper_urgency, 2);
        assert_eq!(extract_person(text).as_deref(), Some("خالد"));
        let due = extract_due_at(text, fixed_now(), 120);
        // Tuesday 2026-12-22 09:00 Cairo (UTC+2) -> 07:00 UTC.
        assert_eq!(due, Utc.with_ymd_and_hms(2026, 12, 22, 7, 0, 0).unwrap());
    }

    #[test]
    fn doc07_fixture_2_is_commitment_to_me() {
        let text = "دينا قالت هتبعت الـ Q3 roadmap يوم الجمعة";
        let result = classify(text);
        assert_eq!(result.class, GatekeeperClass::CommitmentToMe);
        assert!(result.worth_remembering);
        assert_eq!(extract_person(text).as_deref(), Some("دينا"));
        let due = extract_due_at(text, fixed_now(), 120);
        assert_eq!(due, Utc.with_ymd_and_hms(2026, 12, 25, 7, 0, 0).unwrap());
    }

    #[test]
    fn doc07_fixture_3_smalltalk_is_dropped_before_system2() {
        let text = "الجو النهاردة حر أوي، تشرب شاي ولا قهوة؟";
        let result = classify(text);
        assert_eq!(result.class, GatekeeperClass::CasualSmalltalk);
        assert!(!result.worth_remembering);
        assert_eq!(result.live_whisper_urgency, 0);
    }

    #[test]
    fn noise_and_fillers_are_ignored() {
        assert_eq!(classify("اممم").class, GatekeeperClass::NoiseIgnore);
        assert_eq!(classify("   ").class, GatekeeperClass::NoiseIgnore);
        assert_eq!(classify("يعني اه").worth_remembering, false);
    }

    #[test]
    fn voice_commands_are_detected_in_arabic_and_english() {
        assert!(pause_requested("يا لايف أوس وقف الاستماع"));
        assert!(pause_requested("LifeOS pause"));
        assert!(!pause_requested("هبعتلك الملف بكرة"));
        assert!(forget_requested("يا لايف أوس انسى آخر 5 دقايق"));
        assert!(forget_requested("forget the last 5 minutes"));
        assert!(!forget_requested("تمام يا خالد"));
    }

    #[test]
    fn normalized_arabic_keeps_words_matchable() {
        let normalized = normalize("إزاي  حَالِك يا أحمد؟");
        assert_eq!(normalized, "ازاي حالك يا احمد؟");
    }
}
