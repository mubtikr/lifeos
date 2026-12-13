//! Deterministic Egyptian SMS parser (Doc 03 §4.2 Channel 2, Doc 07 §4.1).
//!
//! Regex-first and fully deterministic — the Laya multilingual fallback only
//! classifies intent when the regexes abstain (Doc 04 §2.1-3). Amounts are
//! parsed with `Decimal`, never floats.

use std::sync::LazyLock;

use regex::Regex;
use rust_decimal::Decimal;

use super::intent::IntentBucket;
use super::ledger::Direction;
use super::money::Currency;

/// Financial institution recognised by the parser (Doc 03 §4.2-4).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Institution {
    /// Banque Misr.
    BanqueMisr,
    /// Commercial International Bank.
    Cib,
    /// National Bank of Egypt.
    Nbe,
    /// QNB Alahli.
    Qnb,
    /// The national instant payment network.
    Instapay,
    /// Vodafone Cash mobile wallet.
    VodafoneCash,
    /// No institution token in the message.
    Unknown,
}

impl Institution {
    /// Stable wire string.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::BanqueMisr => "banque_misr",
            Self::Cib => "cib",
            Self::Nbe => "nbe",
            Self::Qnb => "qnb",
            Self::Instapay => "instapay",
            Self::VodafoneCash => "vodafone_cash",
            Self::Unknown => "unknown",
        }
    }
}

/// Everything the deterministic parser can extract from one SMS.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ParsedSms {
    /// debit or credit.
    pub direction: Direction,
    /// Exact decimal amount.
    pub amount: Decimal,
    /// Denomination.
    pub currency: Currency,
    /// Merchant / counterparty display name when present.
    pub merchant: Option<String>,
    /// InstaPay handle or wallet phone number when present.
    pub counterparty: Option<String>,
    /// Last four digits of the source card when present.
    pub card_last4: Option<String>,
    /// Balance quoted after the movement when present.
    pub remaining_balance: Option<Decimal>,
    /// Recognised institution.
    pub institution: Institution,
    /// True for InstaPay alerts.
    pub is_instapay_transfer: bool,
}

/// Typed parse failures (no panics, no silent guesses).
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum SmsParseError {
    /// The text does not look like a financial SMS.
    #[error("message is not a recognisable Egyptian financial SMS")]
    Unrecognized,
    /// No amount/currency pair was found.
    #[error("no amount with a supported currency was found")]
    MissingAmount,
    /// No debit/credit keyword was found.
    #[error("no debit or credit keyword was found")]
    MissingDirection,
    /// The amount was present but not a valid decimal literal.
    #[error("invalid decimal amount: {0}")]
    InvalidAmount(String),
}

const AMOUNT: &str = r"(?:[0-9]{1,3}(?:,[0-9]{3})+(?:\.[0-9]{1,4})?|[0-9]+(?:\.[0-9]{1,4})?)";
const AR_CURRENCY: &str = r"(?:ج\.م|جنيه|جم)";
const EN_CURRENCY: &str = r"(?i:EGP|USD|EUR|SAR)";

static AMOUNT_THEN_CURRENCY: LazyLock<Result<Regex, regex::Error>> = LazyLock::new(|| {
    Regex::new(&format!(
        r"(?P<num>{AMOUNT})\s*(?P<cur>{AR_CURRENCY}|{EN_CURRENCY})"
    ))
});

static CURRENCY_THEN_AMOUNT: LazyLock<Result<Regex, regex::Error>> =
    LazyLock::new(|| Regex::new(&format!(r"(?P<cur>{EN_CURRENCY})\s*(?P<num>{AMOUNT})")));

static INSTAPAY_HANDLE: LazyLock<Result<Regex, regex::Error>> =
    LazyLock::new(|| Regex::new(r"(?i)([A-Za-z0-9._%+\-]+@instapay)"));

static PHONE_AFTER_LIRAQM: LazyLock<Result<Regex, regex::Error>> =
    LazyLock::new(|| Regex::new(r"لرقم\s*([0-9]{6,15})"));

static CARD_ENDING: LazyLock<Result<Regex, regex::Error>> =
    LazyLock::new(|| Regex::new(r"(?i)ending\s+([0-9]{4})"));

static CARD_MASNA: LazyLock<Result<Regex, regex::Error>> =
    LazyLock::new(|| Regex::new(r"المنتهية\s*(?:بـ|ب)?\s*([0-9]{4})"));

static CARD_BEFORE_CHARGE: LazyLock<Result<Regex, regex::Error>> =
    LazyLock::new(|| Regex::new(r"(?i)card\s+([0-9]{4})"));

const CREDIT_KEYWORDS: [&str; 11] = [
    "تم ايداع",
    "تم إيداع",
    "ايداع",
    "إيداع",
    "تم استلام",
    "استلمت",
    "credited",
    "deposited",
    "received",
    "credit of",
    "refund",
];

const DEBIT_KEYWORDS: [&str; 15] = [
    "تم خصم",
    "خصم",
    "تم سحب",
    "سحب",
    "مدين",
    "تم تحويل",
    "محول",
    "charged",
    "debited",
    "was used for",
    "used for",
    "transferred",
    "payment of",
    "you paid",
    "purchase",
];

const BALANCE_KEYWORDS: [&str; 5] = [
    "الرصيد",
    "رصيدك",
    "available balance",
    "balance",
    "الرصيد المتاح",
];

/// Normalises Arabic-Indic digits and the Arabic decimal separator.
fn normalise(text: &str) -> String {
    text.chars()
        .map(|character| match character {
            '\u{0660}'..='\u{0669}' => {
                char::from_u32(u32::from(character) - 0x0660 + u32::from(b'0')).unwrap_or(character)
            }
            '\u{066B}' => '.',
            '\u{066C}' => ',',
            other => other,
        })
        .collect()
}

#[derive(Debug)]
struct AmountHit {
    start: usize,
    amount: Decimal,
    currency: Currency,
}

fn currency_from_token(token: &str) -> Option<Currency> {
    match token.trim() {
        "ج.م" | "جنيه" | "جم" => Some(Currency::Egp),
        other => Currency::parse_char3(other).ok(),
    }
}

fn parse_decimal(raw: &str) -> Result<Decimal, SmsParseError> {
    let canonical = raw.replace(',', "");
    canonical
        .parse::<Decimal>()
        .map_err(|_| SmsParseError::InvalidAmount(raw.to_owned()))
}

fn push_hits(
    regex: &Result<Regex, regex::Error>,
    text: &str,
    currency_first: bool,
    hits: &mut Vec<AmountHit>,
) -> Result<(), SmsParseError> {
    let Ok(regex) = regex else {
        return Err(SmsParseError::Unrecognized);
    };
    for captures in regex.captures_iter(text) {
        let (Some(number), Some(currency)) = (
            captures.name("num"),
            captures
                .name("cur")
                .and_then(|matched| currency_from_token(matched.as_str())),
        ) else {
            continue;
        };
        let start = captures
            .name(if currency_first { "cur" } else { "num" })
            .map_or(0, |matched| matched.start());
        let amount = parse_decimal(number.as_str())?;
        hits.push(AmountHit {
            start,
            amount,
            currency,
        });
    }
    Ok(())
}

fn find_amounts(text: &str) -> Result<Vec<AmountHit>, SmsParseError> {
    let mut hits = Vec::new();
    push_hits(&AMOUNT_THEN_CURRENCY, text, false, &mut hits)?;
    push_hits(&CURRENCY_THEN_AMOUNT, text, true, &mut hits)?;
    hits.sort_by_key(|hit| hit.start);
    hits.dedup_by(|left, right| left.start == right.start);
    Ok(hits)
}

fn find_direction(lower: &str) -> Option<Direction> {
    if CREDIT_KEYWORDS
        .iter()
        .any(|keyword| lower.contains(keyword))
    {
        return Some(Direction::Credit);
    }
    if DEBIT_KEYWORDS.iter().any(|keyword| lower.contains(keyword)) {
        return Some(Direction::Debit);
    }
    None
}

fn detect_institution(lower: &str) -> Institution {
    if lower.contains("instapay") || lower.contains("انستاباي") || lower.contains("إنستاباي")
    {
        return Institution::Instapay;
    }
    if lower.contains("vodafone") || lower.contains("فودافون") {
        return Institution::VodafoneCash;
    }
    if lower.contains("cib") {
        return Institution::Cib;
    }
    if lower.contains("qnb") {
        return Institution::Qnb;
    }
    if lower.contains("nbe")
        || lower.contains("البنك الاهلي")
        || lower.contains("البنك الأهلي")
        || lower.contains("national bank")
    {
        return Institution::Nbe;
    }
    if lower.contains("banque misr") || lower.contains("بنك مصر") {
        return Institution::BanqueMisr;
    }
    Institution::Unknown
}

fn first_capture(regex: &Result<Regex, regex::Error>, text: &str) -> Option<String> {
    regex
        .as_ref()
        .ok()?
        .captures(text)?
        .get(1)
        .map(|matched| matched.as_str().to_owned())
}

/// Institution phrases are counterparties, not merchants (Doc 07 §4.1-16 has
/// no merchant: "لدى البنك الاهلي المصري" is the bank itself).
fn is_institution_phrase(candidate: &str) -> bool {
    let lower = candidate.to_lowercase();
    [
        "البنك",
        "بنك مصر",
        "national bank",
        "banque misr",
        "instapay",
        "انستاباي",
        "إنستاباي",
        "vodafone",
        "فودافون",
        "cib",
        "qnb",
        "nbe",
    ]
    .iter()
    .any(|token| lower.contains(token))
}

fn extract_merchant(text: &str, lower: &str) -> Option<String> {
    if let Some(position) = text.find("لدى") {
        let tail = &text[position + "لدى".len()..];
        let cut = ["الرصيد", "رصيدك"]
            .iter()
            .filter_map(|marker| tail.find(marker))
            .min()
            .unwrap_or(tail.len());
        let merchant = tail[..cut].trim().trim_matches('.').trim();
        if !merchant.is_empty() && !is_institution_phrase(merchant) {
            return Some(merchant.to_owned());
        }
    }
    if let Some(position) = lower.find(" at ") {
        let tail = &text[position + " at ".len()..];
        let tail_lower = &lower[position + " at ".len()..];
        let cut = [" on ", " ref "]
            .iter()
            .filter_map(|marker| tail_lower.find(marker))
            .min()
            .unwrap_or(tail.len());
        let merchant = tail[..cut].trim().trim_matches(|character: char| {
            character == '.' || character == ',' || character.is_whitespace()
        });
        if !merchant.is_empty() {
            return Some(merchant.to_owned());
        }
    }
    None
}

fn extract_counterparty(text: &str) -> Option<String> {
    if let Some(handle) = first_capture(&INSTAPAY_HANDLE, text) {
        return Some(handle);
    }
    first_capture(&PHONE_AFTER_LIRAQM, text)
}

/// Parses one Egyptian bank / InstaPay / Vodafone Cash SMS.
pub fn parse_sms(raw: &str) -> Result<ParsedSms, SmsParseError> {
    let text = normalise(raw);
    let lower = text.to_lowercase();

    let direction = find_direction(&lower).ok_or(SmsParseError::MissingDirection)?;
    let counterparty = extract_counterparty(&text);
    // Egyptian mobile prefix 010 is Vodafone (Doc 03 §4.2-4 Vodafone Cash).
    let institution = match detect_institution(&lower) {
        Institution::Unknown => match counterparty.as_deref() {
            Some(phone) if phone.starts_with("010") => Institution::VodafoneCash,
            _ => Institution::Unknown,
        },
        known => known,
    };
    let hits = find_amounts(&text)?;
    if hits.is_empty() {
        return Err(SmsParseError::MissingAmount);
    }

    let balance_position = BALANCE_KEYWORDS
        .iter()
        .filter_map(|keyword| lower.find(keyword))
        .min();
    let transaction_hit = balance_position
        .and_then(|position| hits.iter().find(|hit| hit.start < position))
        .or_else(|| hits.first())
        .ok_or(SmsParseError::MissingAmount)?;
    let remaining_balance = balance_position
        .and_then(|position| hits.iter().find(|hit| hit.start > position))
        .map(|hit| hit.amount);

    let merchant = extract_merchant(&text, &lower);
    let card_last4 = first_capture(&CARD_MASNA, &text)
        .or_else(|| first_capture(&CARD_ENDING, &text))
        .or_else(|| first_capture(&CARD_BEFORE_CHARGE, &text));

    Ok(ParsedSms {
        direction,
        amount: transaction_hit.amount,
        currency: transaction_hit.currency,
        merchant,
        counterparty,
        card_last4,
        remaining_balance,
        institution,
        is_instapay_transfer: institution == Institution::Instapay,
    })
}

/// Deterministic intent hint from a merchant name (regex-first; Laya only
/// classifies when this abstains — Doc 04 §2.1-3).
#[must_use]
pub fn intent_hint(merchant: &str) -> Option<IntentBucket> {
    let upper = merchant.to_uppercase();
    let contains_any = |needles: &[&str]| needles.iter().any(|needle| upper.contains(needle));

    if contains_any(&[
        "OPENCODE",
        "UDEMY",
        "COURSERA",
        "AWS",
        "GITHUB",
        "NOTION",
        "FIGMA",
        "HOSTINGER",
        "NAMECHEAP",
        "VERCEL",
        "ANTHROPIC",
    ]) {
        return Some(IntentBucket::BusinessInvestment);
    }
    if contains_any(&[
        "PETROL", "FUEL", "WATANIYA", "CHILLOUT", "MOBIL", "TOTAL", "EMARAT", "PHARMACY", "EZABY",
        "SEIF", "19011", "UBER", "CAREEM", "TAXI", "METRO", "ELECTRIC", "WATER",
    ]) {
        return Some(IntentBucket::EssentialNeed);
    }
    if contains_any(&[
        "ZAKAT", "SADAQAH", "CHARITY", "DONATION", "MASJID", "MOSQUE",
    ]) {
        return Some(IntentBucket::CharityFamily);
    }
    if contains_any(&[
        "COFFEE",
        "CAFE",
        "ZAYED",
        "RESTAURANT",
        "CINEMA",
        "MALL",
        "BOOKSTORE",
        "ASFAR",
    ]) {
        return Some(IntentBucket::LifestyleWant);
    }
    None
}

/// True when a merchant looks like a software subscription (Doc 07 §4.1-21).
#[must_use]
pub fn is_subscription_merchant(merchant: &str) -> bool {
    let upper = merchant.to_uppercase();
    let suffix = [".AI", ".COM", ".NET", ".IO", ".APP", ".DEV", ".CO", ".ORG"]
        .iter()
        .any(|suffix| upper.ends_with(suffix));
    suffix
        || [
            "NETFLIX",
            "SPOTIFY",
            "COURSERA",
            "UDEMY",
            "OPENCODE",
            "CHATGPT",
            "NOTION",
            "GITHUB",
            "FIGMA",
            "ADOBE",
            "DROPBOX",
            "ICLOUD",
            "CHESS.COM",
            "YOUTUBE",
        ]
        .iter()
        .any(|brand| upper.contains(brand))
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::str::FromStr;

    use super::*;

    fn decimal(value: &str) -> Decimal {
        Decimal::from_str(value).unwrap()
    }

    // Doc 07 §4.1 fixture 13.
    #[test]
    fn fixture_01_banque_misr_ar_debit() {
        let parsed = parse_sms(
            "تم خصم مبلغ 450.00 ج.م من بطاقتك المنتهية بـ 4821 لدى ZAYED COFFEE الرصيد المتاح 12,350.50 ج.م",
        )
        .unwrap();
        assert_eq!(parsed.direction, Direction::Debit);
        assert_eq!(parsed.amount, decimal("450.00"));
        assert_eq!(parsed.currency, Currency::Egp);
        assert_eq!(parsed.merchant.as_deref(), Some("ZAYED COFFEE"));
        assert_eq!(parsed.card_last4.as_deref(), Some("4821"));
        assert_eq!(parsed.remaining_balance, Some(decimal("12350.50")));
    }

    // Doc 07 §4.1 fixture 14.
    #[test]
    fn fixture_02_banque_misr_en_credit() {
        let parsed = parse_sms(
            "Your account ending 9912 has been credited with EGP 25,000.00. Available balance EGP 41,200.00",
        )
        .unwrap();
        assert_eq!(parsed.direction, Direction::Credit);
        assert_eq!(parsed.amount, decimal("25000.00"));
        assert_eq!(parsed.currency, Currency::Egp);
        assert_eq!(parsed.card_last4.as_deref(), Some("9912"));
        assert_eq!(parsed.remaining_balance, Some(decimal("41200.00")));
    }

    // Doc 07 §4.1 fixture 15.
    #[test]
    fn fixture_03_cib_en_card_purchase() {
        let parsed = parse_sms(
            "Your CIB card ending 1104 was used for EGP 1,240.75 at WATANIYA PETROL on 12/12/2026",
        )
        .unwrap();
        assert_eq!(parsed.direction, Direction::Debit);
        assert_eq!(parsed.amount, decimal("1240.75"));
        assert_eq!(parsed.currency, Currency::Egp);
        assert_eq!(parsed.merchant.as_deref(), Some("WATANIYA PETROL"));
        assert_eq!(parsed.institution, Institution::Cib);
        assert_eq!(parsed.card_last4.as_deref(), Some("1104"));
    }

    // Doc 07 §4.1 fixture 16.
    #[test]
    fn fixture_04_nbe_ar_debit() {
        let parsed = parse_sms("تم سحب مبلغ 800 جم من حسابكم لدى البنك الاهلي المصري").unwrap();
        assert_eq!(parsed.direction, Direction::Debit);
        assert_eq!(parsed.amount, decimal("800"));
        assert_eq!(parsed.currency, Currency::Egp);
        assert_eq!(parsed.institution, Institution::Nbe);
        assert_eq!(
            parsed.merchant, None,
            "the bank itself is not a merchant (Doc 07 §4.1-16)"
        );
    }

    // Doc 07 §4.1 fixture 17.
    #[test]
    fn fixture_05_instapay_outgoing() {
        let parsed =
            parse_sms("InstaPay: You transferred EGP 1,500.00 to ahmed.ali@instapay Ref 982341")
                .unwrap();
        assert_eq!(parsed.direction, Direction::Debit);
        assert_eq!(parsed.amount, decimal("1500.00"));
        assert_eq!(parsed.currency, Currency::Egp);
        assert_eq!(parsed.counterparty.as_deref(), Some("ahmed.ali@instapay"));
        assert!(parsed.is_instapay_transfer);
    }

    // Doc 07 §4.1 fixture 18.
    #[test]
    fn fixture_06_instapay_incoming() {
        let parsed =
            parse_sms("انستاباي: تم ايداع مبلغ 3,200.00 جنيه من mohamed@instapay في حسابك")
                .unwrap();
        assert_eq!(parsed.direction, Direction::Credit);
        assert_eq!(parsed.amount, decimal("3200.00"));
        assert_eq!(parsed.currency, Currency::Egp);
        assert_eq!(parsed.counterparty.as_deref(), Some("mohamed@instapay"));
    }

    // Doc 07 §4.1 fixture 19.
    #[test]
    fn fixture_07_vodafone_cash_outgoing() {
        let parsed =
            parse_sms("تم تحويل مبلغ 350 جنيه لرقم 01012345678 بنجاح. رصيدك الحالي 1,120 جنيه")
                .unwrap();
        assert_eq!(parsed.direction, Direction::Debit);
        assert_eq!(parsed.amount, decimal("350"));
        assert_eq!(parsed.currency, Currency::Egp);
        assert_eq!(parsed.counterparty.as_deref(), Some("01012345678"));
        assert_eq!(parsed.institution, Institution::VodafoneCash);
        assert_eq!(parsed.remaining_balance, Some(decimal("1120")));
    }

    // Doc 07 §4.1 fixture 20.
    #[test]
    fn fixture_08_vodafone_cash_deposit() {
        let parsed = parse_sms("تم ايداع مبلغ 2,000 جنيه في محفظة فودافون كاش بنجاح").unwrap();
        assert_eq!(parsed.direction, Direction::Credit);
        assert_eq!(parsed.amount, decimal("2000"));
        assert_eq!(parsed.currency, Currency::Egp);
        assert_eq!(parsed.institution, Institution::VodafoneCash);
    }

    // Doc 07 §4.1 fixture 21.
    #[test]
    fn fixture_09_usd_saas_charge() {
        let parsed = parse_sms("Card 4821 charged USD 10.00 at OPENCODE.AI").unwrap();
        assert_eq!(parsed.direction, Direction::Debit);
        assert_eq!(parsed.amount, decimal("10.00"));
        assert_eq!(parsed.currency, Currency::Usd);
        assert_eq!(parsed.merchant.as_deref(), Some("OPENCODE.AI"));
        assert_eq!(parsed.card_last4.as_deref(), Some("4821"));
        assert!(is_subscription_merchant("OPENCODE.AI"));
        assert_eq!(
            intent_hint("OPENCODE.AI"),
            Some(IntentBucket::BusinessInvestment)
        );
    }

    #[test]
    fn normalises_arabic_indic_digits() {
        let parsed = parse_sms("تم خصم مبلغ ٤٥٠٫٠٠ جنيه لدى COSTA COFFEE").unwrap();
        assert_eq!(parsed.direction, Direction::Debit);
        assert_eq!(parsed.amount, decimal("450.00"));
        assert_eq!(parsed.merchant.as_deref(), Some("COSTA COFFEE"));
    }

    #[test]
    fn rejects_non_financial_text_without_guessing() {
        assert_eq!(
            parse_sms("Good morning, don't forget the milk"),
            Err(SmsParseError::MissingDirection)
        );
    }

    #[test]
    fn intent_hints_cover_the_documented_merchant_classes() {
        assert_eq!(
            intent_hint("WATANIYA PETROL"),
            Some(IntentBucket::EssentialNeed)
        );
        assert_eq!(
            intent_hint("ZAYED COFFEE"),
            Some(IntentBucket::LifestyleWant)
        );
        assert_eq!(
            intent_hint("EL EZABY PHARMACY"),
            Some(IntentBucket::EssentialNeed)
        );
        assert_eq!(intent_hint("UNKNOWN SHOP"), None);
    }
}
