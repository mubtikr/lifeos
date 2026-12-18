/// Laser Mode bypass channel vocabulary and validation (Doc 02 §2.3,
/// TASK-105; locale-aware Friction Audit T-W4-03).
library;

/// The three bypass channels offered when a Laser Mode shield blocks a
/// distraction (Doc 02 §2.3).
enum BypassChannel {
  /// Channel A — 180-second Thermal Delay: a blank timer.
  thermalDelay,

  /// Channel B — Intentionality Friction Audit: type the statement.
  frictionAudit,

  /// Channel C — Emergency 5-Minute Pass: immediate unlock with a reason.
  emergencyPass,
}

/// The mandatory Emergency pass reason categories (Doc 02 §2.3 channel C).
enum BypassReason {
  /// Family.
  family('family'),

  /// Urgent Work.
  urgentWork('urgent_work'),

  /// Financial.
  financial('financial'),

  /// Boredom/Bypass — named honestly so the Sunday audit can see it.
  boredomBypass('boredom_bypass');

  const BypassReason(this.wireCode);

  /// The wire value persisted in the bypass log and sent to the native host.
  final String wireCode;
}

/// Channel A thermal delay length (Doc 02 §2.3).
const thermalDelayDuration = Duration(seconds: 180);

/// Channel C emergency pass length (Doc 02 §2.3, AC2: 300 s).
const emergencyPassDuration = Duration(minutes: 5);

/// The wire channel code for the Friction Audit bypass.
const frictionAuditChannelCode = 'friction_audit';

/// The exact opening clause the English Intentionality Friction Audit
/// requires (Doc 02 §2.3 channel B).
const frictionStatementPrefix = 'I am actively breaking focus on ';

/// Connector between the Highlight name and the application name.
const frictionStatementConnector = ' in order to open ';

/// Connector before the user's own reason.
const frictionStatementBecause = ' because ';

/// The full English sentence pattern shown as guidance (Doc 02 §2.3
/// channel B).
const frictionStatementTemplate =
    'I am actively breaking focus on [Highlight Name] in order to open '
    '[Application Name] because [Reason].';

/// The Arabic opening clause of the Friction Audit (T-P6-07 / T-W4-03 P0).
const frictionStatementPrefixAr = 'أنا أُنهي تركيزي على ';

/// The Arabic connector before the application name.
const frictionStatementConnectorAr = ' لأفتح ';

/// The Arabic connector before the reason.
const frictionStatementBecauseAr = ' لأن ';

/// The full Arabic sentence pattern (T-P6-07 §7.3 row 56).
const frictionStatementTemplateAr =
    'أنا أُنهي تركيزي على [إنجاز اليوم] لأفتح [اسم التطبيق] لأن [السبب].';

/// The three guided fields of the structured Friction Audit form.
enum FrictionField {
  /// The Highlight the user is stepping away from.
  highlight,

  /// The application about to be opened.
  app,

  /// The honest reason for opening it.
  reason,
}

/// The three parts of a completed Friction Audit sentence.
class FrictionStatementParts {
  /// Creates the parts.
  const FrictionStatementParts({
    required this.highlight,
    required this.app,
    required this.reason,
  });

  /// The Highlight the user is stepping away from.
  final String highlight;

  /// The application about to be opened.
  final String app;

  /// The honest reason.
  final String reason;
}

/// Returns the localized Friction Audit template for [languageCode].
String frictionTemplateFor(String languageCode) => languageCode == 'ar'
    ? frictionStatementTemplateAr
    : frictionStatementTemplate;

/// Composes the full Friction Audit sentence from [parts] in the given
/// language. The sentence is what gets persisted for the weekly review.
String frictionSentence(
  FrictionStatementParts parts, {
  String languageCode = 'en',
}) {
  final highlight = parts.highlight.trim();
  final app = parts.app.trim();
  final reason = parts.reason.trim();
  if (languageCode == 'ar') {
    return '$frictionStatementPrefixAr$highlight'
        '$frictionStatementConnectorAr$app$frictionStatementBecauseAr$reason.';
  }
  return '$frictionStatementPrefix$highlight'
      '$frictionStatementConnector$app$frictionStatementBecause$reason.';
}

/// Validates the structured three-field Friction Audit form.
///
/// Every field must be filled with real content: empty values and the
/// bracketed template placeholders are rejected so the template itself can
/// never be submitted (Doc 02 §2.3).
Set<FrictionField> invalidFrictionFields(FrictionStatementParts parts) {
  final missing = <FrictionField>{};
  if (!_isUsableSegment(parts.highlight)) missing.add(FrictionField.highlight);
  if (!_isUsableSegment(parts.app)) missing.add(FrictionField.app);
  if (!_isUsableSegment(parts.reason)) missing.add(FrictionField.reason);
  return missing;
}

bool _isUsableSegment(String raw) {
  final trimmed = raw.trim();
  return trimmed.isNotEmpty && !trimmed.contains('[') && !trimmed.contains(']');
}

/// Validates the English Intentionality Friction statement.
///
/// The user must type the mandated sentence with a non-empty Highlight name,
/// application name and reason; the bracketed template placeholders are
/// rejected so the template itself can never be submitted (Doc 02 §2.3).
bool isValidFrictionStatement(String raw) => _parseEnglish(raw) != null;

/// Locale-aware Friction Audit validation (T-W4-03 P0).
///
/// Accepts a correctly formed sentence in the active locale and tolerantly
/// accepts the other supported language too, so an Arabic user who types the
/// English pattern (or an English user who types the Arabic one) is never
/// stuck in a loop. Bracketed template placeholders are always rejected.
bool isValidFrictionStatementFor(
  String raw, {
  String languageCode = 'en',
}) => parseFrictionStatement(raw, languageCode: languageCode) != null;

/// Parses [raw] into its three parts using the active locale first and the
/// other supported locale as a tolerant fallback. Returns null when the
/// sentence is incomplete or still contains template placeholders.
FrictionStatementParts? parseFrictionStatement(
  String raw, {
  String languageCode = 'en',
}) {
  final primary = languageCode == 'ar' ? _parseArabic(raw) : _parseEnglish(raw);
  if (primary != null) return primary;
  return languageCode == 'ar' ? _parseEnglish(raw) : _parseArabic(raw);
}

FrictionStatementParts? _parseEnglish(String raw) {
  final statement = raw.trim();
  // Match case-insensitively while slicing the original text.
  final lower = statement.toLowerCase();
  if (!lower.startsWith(frictionStatementPrefix.toLowerCase())) return null;
  final rest = statement.substring(frictionStatementPrefix.length);
  final restLower = rest.toLowerCase();
  final openIndex = restLower.indexOf(frictionStatementConnector);
  if (openIndex <= 0) return null;
  final highlight = rest.substring(0, openIndex);
  if (!_isUsableSegment(highlight)) return null;
  final afterOpen = rest.substring(
    openIndex + frictionStatementConnector.length,
  );
  final afterOpenLower = afterOpen.toLowerCase();
  final becauseIndex = afterOpenLower.indexOf(frictionStatementBecause);
  if (becauseIndex <= 0) return null;
  final app = afterOpen.substring(0, becauseIndex);
  if (!_isUsableSegment(app)) return null;
  final reason = afterOpen
      .substring(becauseIndex + frictionStatementBecause.length)
      .trim();
  if (!_isUsableSegment(reason)) return null;
  return FrictionStatementParts(
    highlight: highlight.trim(),
    app: app.trim(),
    reason: _stripTrailingPeriod(reason),
  );
}

/// Strips Arabic diacritics, tatweel, zero-width marks and unifies alef/ya/
/// ta-marbuta so common keyboard variants validate identically.
String normalizeArabicForFriction(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    // Arabic diacritics (tashkeel) and Quranic annotation marks.
    if ((rune >= 0x064B && rune <= 0x065F) ||
        rune == 0x0670 ||
        (rune >= 0x06D6 && rune <= 0x06ED)) {
      continue;
    }
    // Tatweel and zero-width joiners.
    if (rune == 0x0640 || rune == 0x200C || rune == 0x200D || rune == 0xFEFF) {
      continue;
    }
    final char = switch (rune) {
      0x0623 || 0x0625 || 0x0622 || 0x0671 => 'ا', // أ إ آ ٱ → ا
      0x0649 => 'ي', // ى → ي
      0x0629 => 'ه', // ة → ه
      0x0660 => '0',
      0x0661 => '1',
      0x0662 => '2',
      0x0663 => '3',
      0x0664 => '4',
      0x0665 => '5',
      0x0666 => '6',
      0x0667 => '7',
      0x0668 => '8',
      0x0669 => '9',
      _ => String.fromCharCode(rune),
    };
    buffer.write(char);
  }
  return buffer
      .toString()
      .replaceAll(RegExp('[\u00A0\u2000-\u200A]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

const _arabicPrefixes = <String>[
  'انا انهي تركيزي علي ',
  'انا اوقف تركيزي علي ',
  'انا اكسر تركيزي علي ',
  'انا اقطع تركيزي علي ',
];

const _arabicConnectors = <String>[
  ' لافتح ',
  ' لفتح ',
  ' كي افتح ',
  ' حتي افتح ',
  ' باشر افتح ',
];

const _arabicBecauses = <String>[' لان '];

FrictionStatementParts? _parseArabic(String raw) {
  final normalized = normalizeArabicForFriction(raw);
  if (normalized.isEmpty) return null;
  String? prefix;
  for (final candidate in _arabicPrefixes) {
    if (normalized.startsWith(candidate)) {
      prefix = candidate;
      break;
    }
  }
  if (prefix == null) return null;
  final rest = normalized.substring(prefix.length);
  int? connectorIndex;
  String? connector;
  for (final candidate in _arabicConnectors) {
    final index = rest.indexOf(candidate);
    if (index > 0 && (connectorIndex == null || index < connectorIndex)) {
      connectorIndex = index;
      connector = candidate;
    }
  }
  if (connectorIndex == null || connector == null) return null;
  final highlight = rest.substring(0, connectorIndex);
  if (!_isUsableSegment(highlight)) return null;
  final afterOpen = rest.substring(connectorIndex + connector.length);
  int? becauseIndex;
  String? because;
  for (final candidate in _arabicBecauses) {
    final index = afterOpen.indexOf(candidate);
    if (index > 0 && (becauseIndex == null || index < becauseIndex)) {
      becauseIndex = index;
      because = candidate;
    }
  }
  if (becauseIndex == null || because == null) return null;
  final app = afterOpen.substring(0, becauseIndex);
  if (!_isUsableSegment(app)) return null;
  final reason = _stripTrailingPeriod(
    afterOpen.substring(becauseIndex + because.length).trim(),
  );
  if (!_isUsableSegment(reason)) return null;
  return FrictionStatementParts(
    highlight: highlight.trim(),
    app: app.trim(),
    reason: reason,
  );
}

String _stripTrailingPeriod(String value) {
  var result = value.trim();
  while (result.endsWith('.') || result.endsWith('۔') || result.endsWith('。')) {
    result = result.substring(0, result.length - 1).trimRight();
  }
  return result;
}
