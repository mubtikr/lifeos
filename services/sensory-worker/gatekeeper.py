"""Laya Schema #5 Utterance Gatekeeper (Doc 03 §5 Stage 3, Doc 04 §2.2).

Local bilingual Arabic/English classifier that drops smalltalk and noise in RAM
before any System 2 token is spent. Mirrors the Rust domain gatekeeper used by
the backend so edge and server classifications stay identical.
"""

from __future__ import annotations

from dataclasses import asdict, dataclass

CLASSES = (
    "meeting_decision",
    "commitment_by_me",
    "commitment_to_me",
    "idea_second_brain",
    "people_insight",
    "family_moment",
    "casual_smalltalk",
    "noise_ignore",
)

URGENCY = {
    "commitment_by_me": 2,
    "commitment_to_me": 2,
    "meeting_decision": 1,
    "family_moment": 1,
    "people_insight": 1,
    "idea_second_brain": 0,
    "casual_smalltalk": 0,
    "noise_ignore": 0,
}

TO_ME = (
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
)

BY_ME = (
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
)

MEETING = (
    "اتفقنا",
    "قرار",
    "القرار",
    "خلصنا",
    "we decided",
    "decision is",
    "agreed to",
    "let's go with",
    "we agreed",
)

FAMILY = (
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
)

PEOPLE = (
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
)

IDEA = (
    "فكره",
    "فكرة",
    "idea",
    "note to self",
    "خطر ببالي",
    "لازم نجرب",
    "maybe we should",
)

FILLERS = frozenset(
    (
        "اه",
        "اها",
        "امم",
        "اممم",
        "طيب",
        "تمام",
        "ماشي",
        "اوك",
        "اوكي",
        "ok",
        "okay",
        "uh",
        "um",
        "umm",
        "hmm",
        "yes",
        "no",
    )
)

_ARABIC_MAP = {
    "أ": "ا",
    "إ": "ا",
    "آ": "ا",
    "ٱ": "ا",
    "ى": "ي",
    "ئ": "ي",
    "ة": "ه",
    "ؤ": "و",
}

PAUSE_PHRASES = (
    "pause listening",
    "stop listening",
    "pause capture",
    "lifeos pause",
    "توقف عن الاستماع",
    "اوقف الاستماع",
    "ايقاف الاستماع",
    "وقف الاستماع",
    "اسكت",
)

FORGET_PHRASES = (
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
)


def normalize(text: str) -> str:
    """Normalize Arabic/English transcript text for keyword matching."""
    out: list[str] = []
    for ch in text:
        code = ord(ch)
        if 0x064B <= code <= 0x065F or code in (0x0670, 0x0640) or ord(ch) < 32:
            continue
        mapped = _ARABIC_MAP.get(ch, ch)
        out.append(mapped.lower())
    return " ".join("".join(out).split())


def _contains_any(haystack: str, needles: tuple[str, ...]) -> bool:
    return any(needle in haystack for needle in needles)


def _classify_normalized(normalized: str) -> str:
    words = normalized.split()
    if not normalized or all(word.strip(".,!?؛،؟\"'()[]{}:") in FILLERS for word in words):
        return "noise_ignore"
    if _contains_any(normalized, TO_ME):
        return "commitment_to_me"
    if _contains_any(normalized, BY_ME):
        return "commitment_by_me"
    if _contains_any(normalized, MEETING):
        return "meeting_decision"
    if _contains_any(normalized, FAMILY):
        return "family_moment"
    if _contains_any(normalized, PEOPLE):
        return "people_insight"
    if _contains_any(normalized, IDEA):
        return "idea_second_brain"
    return "casual_smalltalk"


@dataclass(frozen=True)
class Classification:
    """Result of gating one transcript utterance."""

    segment_type: str
    worth_remembering: bool
    live_whisper_urgency: int

    def to_dict(self) -> dict:
        return asdict(self)


def classify(text: str) -> Classification:
    """Classifies one utterance (Arabic or English)."""
    segment_type = _classify_normalized(normalize(text))
    return Classification(
        segment_type=segment_type,
        worth_remembering=segment_type not in ("casual_smalltalk", "noise_ignore"),
        live_whisper_urgency=URGENCY[segment_type],
    )


def pause_requested(text: str) -> bool:
    """Detects the Pause Listening voice command (Arabic/English)."""
    normalized = normalize(text)
    return any(normalize(phrase) in normalized for phrase in PAUSE_PHRASES)


def forget_requested(text: str) -> bool:
    """Detects the Forget Last 5 Minutes voice command (Arabic/English)."""
    normalized = normalize(text)
    return any(normalize(phrase) in normalized for phrase in FORGET_PHRASES)


def privacy_command(text: str) -> str | None:
    """Returns the local privacy command carried by an utterance, if any."""
    if forget_requested(text):
        return "forget_last_5_minutes"
    if pause_requested(text):
        return "pause_listening"
    return None


def _trim_word(word: str) -> str:
    start = 0
    end = len(word)
    while start < end and not word[start].isalnum() and not ("\u0600" <= word[start] <= "\u06FF"):
        start += 1
    while end > start and not word[end - 1].isalnum() and not (
        "\u0600" <= word[end - 1] <= "\u06FF"
    ):
        end -= 1
    return word[start:end]


def extract_person(text: str) -> str | None:
    """Extracts a person name from Arabic/English meeting phrasing."""
    cleaned = [_trim_word(word) for word in text.split()]
    normalized_words = [normalize(word) for word in cleaned]
    for index, word in enumerate(normalized_words):
        if word == "يا" and index + 1 < len(cleaned) and cleaned[index + 1]:
            return cleaned[index + 1]
        if word in ("قالت", "قال") and index > 0:
            previous = cleaned[index - 1]
            if len(previous) > 1 and normalized_words[index - 1] not in FILLERS:
                return previous
        if word in ("with", "from") and index + 1 < len(cleaned):
            candidate = cleaned[index + 1]
            if candidate and candidate[0].isupper():
                return candidate
        if word == "said" and index > 0:
            candidate = cleaned[index - 1]
            if candidate and candidate[0].isupper():
                return candidate
    return None


def extract_focus_terms(text: str) -> list[str]:
    """Extracts ID-like tokens (Q3, API, spec) from a promise."""
    terms: list[str] = []
    for raw in text.split():
        word = _trim_word(raw)
        if (
            len(word) >= 2
            and (any(ch.isupper() for ch in word) or any(ch.isdigit() for ch in word))
            and word not in terms
        ):
            terms.append(word)
    return terms


def gate_utterance(text: str, sequence_id: str = "", speaker_role_or_id: str | None = None) -> dict:
    """Classifies one utterance and attaches person/focus metadata."""
    classification = classify(text)
    payload = classification.to_dict()
    payload["sequence_id"] = sequence_id
    payload["text"] = text
    payload["speaker_role_or_id"] = speaker_role_or_id
    payload["person"] = extract_person(text)
    payload["focus_terms"] = extract_focus_terms(text)
    payload["privacy_command"] = privacy_command(text)
    return payload
