/// Localization quality-gate scanner for the LifeOS Flutter client (T-P6-11).
///
/// Run from `client/apps/lifeos_app`:
///
/// ```bash
/// dart run tool/l10n_scanner.dart
/// ```
///
/// The scanner enforces the gates documented in `docs/ARABIC_STYLE_GUIDE.md`
/// and `docs/LOCALIZATION_MIGRATION.md`:
///
/// - ARB key, placeholder and ICU plural parity between `app_en.arb` and
///   `app_ar.arb` (with mandatory Arabic plural categories).
/// - Banned Arabic patterns (`فشل` openers, vague `حدث خطأ ما`, passive
///   `تم/سيتم`, literal calques, noun-only buttons) with explicit allowlists
///   that name the owning wave task.
/// - Latin-token allowlist for Arabic values (brands and physical keys only).
/// - Feature-local `*_strings.dart` `_t(en, ar)` pair quality: placeholder
///   parity, identical values, banned patterns, Latin tokens and a frozen
///   pair budget so no new `_t` pairs can be added outside ARB.
/// - Hardcoded-English scanner across Dart UI literals (text, semantics,
///   tooltips, labels, dialogs) and native resources (`Info.plist`, Android
///   manifest, `MainMenu.xib`, SwiftUI copy constants) with explicit
///   allowlists for pre-existing native copy owned by T-P6-10.
library;

import 'dart:convert';
import 'dart:io';

// ----------------------------------------------------------------- rules

const String _arbKeyParity = 'arb-key-parity';
const String _arbEmptyValue = 'arb-empty-value';
const String _arbIdenticalValue = 'arb-identical-value';
const String _arbPlaceholderParity = 'arb-placeholder-parity';
const String _arbPlaceholderMetadata = 'arb-placeholder-metadata';
const String _arbPluralRequired = 'arb-plural-required';
const String _arbPluralParity = 'arb-plural-parity';
const String _arbArabicPluralCategories = 'arb-arabic-plural-categories';
const String _arbEnglishPluralCategories = 'arb-english-plural-categories';
const String _arbBannedPattern = 'arb-banned-pattern';
const String _arbLatinToken = 'arb-latin-token';
const String _featurePairBudgetRule = 'feature-pair-budget';
const String _featureEmptyValue = 'feature-empty-value';
const String _featurePlaceholderParity = 'feature-placeholder-parity';
const String _featureIdenticalValue = 'feature-identical-value';
const String _featureBannedPattern = 'feature-banned-pattern';
const String _featureLatinToken = 'feature-latin-token';
const String _dartUiLiteral = 'dart-ui-literal';
const String _nativeUnlocalized = 'native-unlocalized';

// ------------------------------------------------------- public contract

/// A single localization quality-gate failure.
class L10nViolation {
  /// Creates a violation.
  const L10nViolation({
    required this.rule,
    required this.file,
    required this.message,
    this.line,
  });

  /// Stable rule id (for example `arb-key-parity`).
  final String rule;

  /// Package-relative file path (for example `lib/l10n/app_ar.arb`).
  final String file;

  /// Human-readable explanation of the failure.
  final String message;

  /// 1-based line number when known.
  final int? line;

  @override
  String toString() {
    final location = line == null ? file : '$file:$line';
    return '$location [$rule] $message';
  }
}

/// Result of running every localization quality gate.
class L10nScanReport {
  /// Creates a scan report.
  const L10nScanReport({
    required this.violations,
    required this.scannedDartFiles,
    required this.scannedStringsFiles,
    required this.arbKeyCount,
  });

  /// Violations found, in scan order.
  final List<L10nViolation> violations;

  /// Number of Dart source files inspected by the hardcoded-English scanner.
  final int scannedDartFiles;

  /// Number of feature `*_strings.dart` files inspected.
  final int scannedStringsFiles;

  /// Number of ARB message keys checked.
  final int arbKeyCount;

  /// Whether the workspace passes every localization gate.
  bool get isClean => violations.isEmpty;
}

/// Scans the Flutter app package rooted at [appRoot] (normally
/// `client/apps/lifeos_app`) and returns every gate violation.
L10nScanReport scanL10n(Directory appRoot) {
  final violations = <L10nViolation>[];
  final stringsFiles = _scanFeatureStrings(appRoot, violations);
  final dartFiles = _scanDartUiLiterals(appRoot, violations);
  final keyCount = _scanArb(appRoot, violations);
  _scanNativeResources(appRoot, violations);
  return L10nScanReport(
    violations: violations,
    scannedDartFiles: dartFiles,
    scannedStringsFiles: stringsFiles,
    arbKeyCount: keyCount,
  );
}

/// CLI entry point: exits non-zero when any gate violation is found.
void main(List<String> args) {
  final root = Directory.current;
  final report = scanL10n(root);
  for (final violation in report.violations) {
    stdout.writeln(violation);
  }
  stdout.writeln(
    'l10n scanner: ${report.violations.length} violation(s) across '
    '${report.arbKeyCount} ARB keys, ${report.scannedStringsFiles} feature '
    'string files and ${report.scannedDartFiles} Dart files.',
  );
  if (!report.isClean) {
    exitCode = 1;
  }
}

// -------------------------------------------------------------- allowlists

/// One allowlist entry: who owns the follow-up and why it is tolerated.
class _Allow {
  const _Allow(this.owner, this.reason);

  final String owner;
  final String reason;
}

/// ARB keys whose Arabic value may legitimately equal the English value.
const Set<String> _allowedIdenticalKeys = <String>{
  'appTitle',
  'languageEnglish',
  'languageArabic',
};

/// Brand/technical Latin tokens allowed inside Arabic copy.
const Set<String> _allowedLatinTokens = <String>{
  'LifeOS',
  'Mac',
  'macOS',
  'iPhone',
  'iPad',
  'iOS',
  'Android',
  'Windows',
  'Apple',
  'Health',
  'HealthKit',
  'Watch',
  'Siri',
  'Shortcuts',
  'Google',
  'Calendar',
  'ClickUp',
  'Coursera',
  'Brave',
  'Chrome',
  'Safari',
  'Arc',
  'CIB',
  'MCP',
  'NFC',
  'QR',
  'ISBN',
  'URL',
  'JSON',
  'SMS',
  'HRV',
  'EGP',
  'USD',
  'Laya',
  'Face',
  'Touch',
  'ID',
  'English',
  'K',
  'Space',
};

/// Placeholder names that count a noun and therefore require ICU `plural`.
const Set<String> _countPlaceholders = <String>{
  'count',
  'minutes',
  'hours',
  'seconds',
  'days',
  'weeks',
  'months',
  'years',
  'pending',
  'value',
  'sessions',
  'cards',
  'dialogs',
  'items',
  'proposals',
};

/// Arabic plural categories every `{var, plural, …}` must define.
const List<String> _arabicPluralCategories = <String>[
  'zero',
  'one',
  'two',
  'few',
  'many',
  'other',
];

/// Banned Arabic patterns applied to ARB values and feature `_t` pairs.
class _BannedPattern {
  const _BannedPattern(this.rule, this.pattern, this.hint);

  final String rule;
  final RegExp pattern;
  final String hint;
}

final List<_BannedPattern> _bannedPatterns = <_BannedPattern>[
  _BannedPattern(
    'banned-opener',
    RegExp(r'(^|\s)فشل\s'),
    'Do not open with فشل; use تعذّر … + next step.',
  ),
  _BannedPattern(
    'banned-vague-error',
    RegExp('حدث خطأ ما'),
    'Replace vague حدث خطأ ما with a specific تعذّر … sentence.',
  ),
  _BannedPattern(
    'banned-passive',
    RegExp(r'(^|\s)(سيتم|يتم|تم)\s'),
    'Use active voice instead of passive تم/سيتم/يتم.',
  ),
  _BannedPattern(
    'banned-calque',
    RegExp(
      'سلال|سلة النية|المدرج|مدرج|الرؤية المضادة|الرؤية السلبية|'
      'البحث عن القيمة|عائد الاستحواذ|النجم المرشد|الدين والصلة|'
      'مراسل الصلاة|مراسي الصلاة|مرتكزات الصلاة|وضع الراحة|'
      'المكتبة المعرفية|التقاط سريع|حول الزكاة|اكتمل حولك|مهمة اليوم|'
      'المسار والدخل|الركيزة|الركائز|غرفة الحرب|الأفق الزمني|'
      'شريط الذاكرة|قابلة للفوز|على بعد نقرتين|استخدامك للحياة|'
      'لنبدأ الحفر|قاطعنا شيء ما|ألغِ ووفّر|انقر هنا|اضغط هنا',
    ),
    'Use the canonical glossary term from docs/ARABIC_STYLE_GUIDE.md.',
  ),
  _BannedPattern(
    'banned-noun-button',
    RegExp(r'(^|\s)(إعادة المحاولة|ليس الآن|نزّل|رجوع)(\s|$)'),
    'Buttons use verb + object (أعد المحاولة، إلغاء، صدّر، عودة).',
  ),
];

/// ARB keys still carrying a banned pattern; each entry names its wave task.
final Map<String, Map<String, _Allow>>
_arbBannedAllow = <String, Map<String, _Allow>>{
  'banned-opener': <String, _Allow>{
    'pairingFailedMessage': const _Allow('T-P6-04', 'Ch1 auth rewrite pending'),
  },
  'banned-vague-error': <String, _Allow>{
    'errorTitle': const _Allow('T-P6-04', 'Ch1 global overlay rewrite pending'),
    'settingsErrorTitle': const _Allow('T-P6-10', 'Ch7 settings rewrite'),
  },
  'banned-passive': <String, _Allow>{
    'confirmPairingBody': const _Allow('T-P6-04', 'Ch1 pairing rewrite'),
    'devicesRevokeBody': const _Allow('T-P6-04', 'Ch1 devices rewrite'),
    'settingsExportDone': const _Allow('T-P6-10', 'Ch7 settings rewrite'),
    'macSignInConnected': const _Allow('T-P6-04', 'Ch1 pairing rewrite'),
    'scannerInvalidTitle': const _Allow('T-P6-04', 'Ch1 QR scanner rewrite'),
    'pairingConnectedTitle': const _Allow('T-P6-04', 'Ch1 pairing rewrite'),
    'pairingConnectedBody': const _Allow('T-P6-04', 'Ch1 pairing rewrite'),
    'devicesRevoked': const _Allow('T-P6-10', 'Ch7 settings devices'),
    'devicesRevokedSnack': const _Allow('T-P6-10', 'Ch7 settings devices'),
    'onboardingCompleteFailed': const _Allow('T-P6-04', 'Ch1 onboarding'),
    'ritualLockedTitle': const _Allow('T-P6-04', 'Ch1 rituals'),
    'horizonGoogleConnected': const _Allow('T-P6-09', 'Ch6 horizon rewrite'),
    'horizonAppleAllowed': const _Allow('T-P6-09', 'Ch6 horizon rewrite'),
  },
  'banned-calque': <String, _Allow>{
    'onboardingAntiVisionLabel': const _Allow('T-P6-04', 'Ch1 onboarding'),
    'onboardingStage1Incomplete': const _Allow('T-P6-04', 'Ch1 onboarding'),
    'ritualSlotSubtitle': const _Allow('T-P6-04', 'Ch1 prayer anchors'),
    'horizonTabEmptyMessage': const _Allow('T-P6-09', 'Ch6 horizon rewrite'),
    'horizonPrayerAnchors': const _Allow('T-P6-09', 'Ch6 horizon rewrite'),
    'horizonPrayerUnset': const _Allow('T-P6-09', 'Ch6 horizon rewrite'),
    'settingsGraceTitle': const _Allow('T-P6-10', 'Ch7 settings rewrite'),
    'quickCaptureTitle': const _Allow('T-P6-04', 'Ch1 quick capture'),
    'horizonHighlightTitle': const _Allow('T-P6-09', 'Ch6 horizon rewrite'),
    'horizonNoHighlight': const _Allow('T-P6-09', 'Ch6 horizon rewrite'),
    'onboardingPillarCareer': const _Allow('T-P6-04', 'Ch1 onboarding'),
    'onboardingBossFightPillar': const _Allow('T-P6-04', 'Ch1 onboarding'),
    'horizonTitle': const _Allow('T-P6-09', 'Ch6 horizon rewrite'),
    'onboardingStage2Subtitle': const _Allow('T-P6-04', 'Ch1 onboarding'),
    'onboardingCapacityCap': const _Allow('T-P6-04', 'Ch1 onboarding'),
    'onboardingEmptyTitle': const _Allow('T-P6-04', 'Ch1 onboarding'),
    'onboardingErrorTitle': const _Allow('T-P6-04', 'Ch1 onboarding'),
  },
  'banned-noun-button': <String, _Allow>{
    'permissionNotNow': const _Allow('T-P6-04', 'Ch1 permissions rewrite'),
    'settingsExportSubtitle': const _Allow('T-P6-10', 'Ch7 export rewrite'),
    'ritualBack': const _Allow('T-P6-04', 'Ch1 header back label'),
  },
};

/// ARB keys that still concatenate a counted number without ICU plurals.
final Map<String, _Allow> _arbPluralAllow = <String, _Allow>{
  'pairingExpiresIn': const _Allow(
    'T-P6-04',
    'Legacy {seconds}s countdown; pluralized in Ch1 rewrite',
  ),
};

/// Feature `*_strings.dart` frozen `_t(en, ar)` pair budgets.
///
/// Migrated files are pinned to zero (copy must live in ARB); legacy files
/// may not grow until their owning wave task migrates them.
const Map<String, int> _featurePairBudget = <String, int>{
  'menubar_strings.dart': 0,
  'pulse_strings.dart': 0,
  'supervisor_strings.dart': 0,
  'memory_inspector_strings.dart': 54,
  'focus_shield_strings.dart': 55,
  'future_self_strings.dart': 40,
  'knowledge_strings.dart': 104,
  'finance_strings.dart': 103,
  'assets_strings.dart': 83,
  'war_room_strings.dart': 68,
  'health_strings.dart': 258,
  'spiritual_relations_strings.dart': 68,
  'mcp_hub_strings.dart': 94,
  'sensory_strings.dart': 75,
};

/// Legacy banned-pattern counts tolerated per feature file and rule.
const Map<String, Map<String, int>> _featureBannedBudget =
    <String, Map<String, int>>{
      'memory_inspector_strings.dart': <String, int>{
        'banned-noun-button': 1,
      },
      'focus_shield_strings.dart': <String, int>{
        'banned-noun-button': 2,
        'banned-passive': 1,
        'banned-calque': 3,
      },
      'future_self_strings.dart': <String, int>{
        'banned-calque': 4,
        'banned-noun-button': 1,
      },
      'knowledge_strings.dart': <String, int>{
        'banned-calque': 3,
        'banned-passive': 1,
      },
      'finance_strings.dart': <String, int>{
        'banned-calque': 6,
        'banned-noun-button': 1,
        'banned-passive': 3,
      },
      'war_room_strings.dart': <String, int>{
        'banned-calque': 6,
      },
      'health_strings.dart': <String, int>{
        'banned-passive': 3,
      },
      'spiritual_relations_strings.dart': <String, int>{
        'banned-calque': 6,
        'banned-passive': 1,
      },
    };

/// Owning wave task per legacy feature string file (allowlist justification).
const Map<String, String> _featureFileOwner = <String, String>{
  'memory_inspector_strings.dart': 'T-P6-10',
  'focus_shield_strings.dart': 'T-P6-07',
  'future_self_strings.dart': 'T-P6-08',
  'knowledge_strings.dart': 'T-P6-08',
  'finance_strings.dart': 'T-P6-05',
  'assets_strings.dart': 'TASK-503B',
  'war_room_strings.dart': 'T-P6-09',
  'health_strings.dart': 'T-P6-06',
  'spiritual_relations_strings.dart': 'T-P6-07',
  'mcp_hub_strings.dart': 'TASK-504B',
  'sensory_strings.dart': 'TASK-505B',
};

/// Legacy Latin tokens tolerated per feature file (owner = file owner).
const Map<String, Set<String>> _featureLatinAllow = <String, Set<String>>{
  'health_strings.dart': <String>{
    'YYYY',
    'MM',
    'DD',
    'DIY',
    'tsh',
    'vitamin_d',
  },
  'spiritual_relations_strings.dart': <String>{'YYYY', 'MM', 'DD'},
  'knowledge_strings.dart': <String>{'https'},
  'finance_strings.dart': <String>{'Pay'},
};

/// Literal-level allowlist for Dart UI files (path -> literal -> reason).
final Map<String, Map<String, _Allow>>
_dartLiteralAllow = <String, Map<String, _Allow>>{
  'lib/core/widgets/directional_icon.dart': <String, _Allow>{
    'IconData already sets matchTextDirection; use Icon instead.': const _Allow(
      'T-P6-03',
      'Developer assertion text; never rendered',
    ),
  },
  'lib/core/platform/device_identity.dart': <String, _Allow>{
    'My Mac': const _Allow('T-P6-10', 'Fallback device label; Ch7 rewrite'),
    'My PC': const _Allow('T-P6-10', 'Fallback device label; Ch7 rewrite'),
    'My Phone': const _Allow('T-P6-10', 'Fallback device label; Ch7 rewrite'),
  },
  'lib/features/focus_shield/domain/bypass.dart': <String, _Allow>{
    'I am actively breaking focus on ': const _Allow(
      'T-P6-07',
      'P0 English friction audit template; localized in Ch4 rewrite',
    ),
    ' in order to open ': const _Allow(
      'T-P6-07',
      'P0 English friction audit template; localized in Ch4 rewrite',
    ),
    'I am actively breaking focus on [Highlight Name] in order to open ':
        const _Allow(
          'T-P6-07',
          'P0 English friction audit template; localized in Ch4 rewrite',
        ),
    '[Application Name] because [Reason].': const _Allow(
      'T-P6-07',
      'P0 English friction audit template; localized in Ch4 rewrite',
    ),
  },
};

/// Native plist entries tolerated until T-P6-10 adds `ar.lproj` resources.
final Map<String, Set<String>> _nativePlistAllow = <String, Set<String>>{
  'ios/Runner/Info.plist': <String>{
    'NSHealthShareUsageDescription',
    'NSHealthUpdateUsageDescription',
    'NSLocationWhenInUseUsageDescription',
    'NSPhotoLibraryUsageDescription',
    'NSFaceIDUsageDescription',
    'NSCameraUsageDescription',
    'NSCalendarsUsageDescription',
    'NSCalendarsFullAccessUsageDescription',
    'NSCalendarsWriteOnlyAccessUsageDescription',
  },
  'macos/Runner/Info.plist': <String>{
    'NSAppleEventsUsageDescription',
    'NSMicrophoneUsageDescription',
  },
  'ios/FocusShieldExtensions/DeviceActivityMonitor/Info.plist': <String>{
    'CFBundleDisplayName',
  },
  'ios/FocusShieldExtensions/ShieldAction/Info.plist': <String>{
    'CFBundleDisplayName',
  },
  'ios/FocusShieldExtensions/ShieldConfiguration/Info.plist': <String>{
    'CFBundleDisplayName',
  },
};

/// Native files tolerated until T-P6-10 localizes them.
const Set<String> _nativeFileAllow = <String>{
  'macos/Runner/Base.lproj/MainMenu.xib',
  'ios/FocusShieldExtensions/ShieldConfigurationBuilder.swift',
  'ios/FocusShieldExtensions/ShieldSelectionPicker.swift',
  'ios/FocusShieldExtensions/ShieldSurfaceView.swift',
  'ios/LifeOSWidgets/HighlightSnapshotStore.swift',
  'ios/LifeOSWidgets/LaserActivityIntents.swift',
  'ios/LifeOSWidgets/LaserLiveActivityView.swift',
};

// ------------------------------------------------------------- ARB gates

Map<String, Object?> _readJsonMap(File file) {
  final decoded = jsonDecode(file.readAsStringSync());
  if (decoded is! Map<String, Object?>) {
    throw FormatException('Expected a JSON object in ${file.path}');
  }
  return decoded;
}

Map<String, String> _messages(Map<String, Object?> raw) => <String, String>{
  for (final entry in raw.entries)
    if (!entry.key.startsWith('@') && entry.value is String)
      entry.key: entry.value! as String,
};

int _scanArb(Directory appRoot, List<L10nViolation> violations) {
  const enPath = 'lib/l10n/app_en.arb';
  const arPath = 'lib/l10n/app_ar.arb';
  final enRaw = _readJsonMap(File('${appRoot.path}/$enPath'));
  final arRaw = _readJsonMap(File('${appRoot.path}/$arPath'));
  final en = _messages(enRaw);
  final ar = _messages(arRaw);

  for (final key in en.keys) {
    if (!ar.containsKey(key)) {
      violations.add(
        L10nViolation(
          rule: _arbKeyParity,
          file: arPath,
          message: 'Missing Arabic value for "$key"',
        ),
      );
    }
  }
  for (final key in ar.keys) {
    if (!en.containsKey(key)) {
      violations.add(
        L10nViolation(
          rule: _arbKeyParity,
          file: enPath,
          message: 'Arabic key "$key" is missing from the English template',
        ),
      );
    }
  }

  for (final key in en.keys) {
    final value = en[key]!;
    if (value.trim().isEmpty) {
      violations.add(
        L10nViolation(
          rule: _arbEmptyValue,
          file: enPath,
          message: 'Empty English value for "$key"',
        ),
      );
    }
    final arValue = ar[key];
    if (arValue == null) continue;
    if (arValue.trim().isEmpty) {
      violations.add(
        L10nViolation(
          rule: _arbEmptyValue,
          file: arPath,
          message: 'Empty Arabic value for "$key"',
        ),
      );
      continue;
    }
    if (arValue == value && !_allowedIdenticalKeys.contains(key)) {
      violations.add(
        L10nViolation(
          rule: _arbIdenticalValue,
          file: arPath,
          message: 'Arabic value for "$key" is identical to English',
        ),
      );
    }

    final enAnalysis = _analyseIcu(value);
    final arAnalysis = _analyseIcu(arValue);
    if (enAnalysis.malformed || arAnalysis.malformed) {
      violations.add(
        L10nViolation(
          rule: _arbPlaceholderParity,
          file: arAnalysis.malformed ? arPath : enPath,
          message: 'Unbalanced ICU braces in "$key"',
        ),
      );
    }

    final declared = _declaredPlaceholders(enRaw, key);
    if (declared != null) {
      final mismatch = <String>{
        ...declared.difference(enAnalysis.variables),
        ...enAnalysis.variables.difference(declared),
      };
      if (mismatch.isNotEmpty) {
        violations.add(
          L10nViolation(
            rule: _arbPlaceholderMetadata,
            file: enPath,
            message:
                'Placeholder metadata for "$key" disagrees with its value: '
                '${mismatch.join(', ')}',
          ),
        );
      }
    }

    final missing = enAnalysis.variables.difference(arAnalysis.variables);
    final extra = arAnalysis.variables.difference(enAnalysis.variables);
    if (missing.isNotEmpty || extra.isNotEmpty) {
      violations.add(
        L10nViolation(
          rule: _arbPlaceholderParity,
          file: arPath,
          message:
              'Placeholder mismatch for "$key" '
              '(missing: ${missing.join(', ')}, extra: ${extra.join(', ')})',
        ),
      );
    }

    for (final name in enAnalysis.variables) {
      final counted = _countPlaceholders.contains(name);
      if (counted && !enAnalysis.plurals.contains(name)) {
        final allow = _arbPluralAllow[key];
        if (allow == null) {
          violations.add(
            L10nViolation(
              rule: _arbPluralRequired,
              file: enPath,
              message:
                  'Count placeholder {$name} in "$key" must use ICU plural '
                  '(owner: T-P6-02)',
            ),
          );
        }
      }
      if (enAnalysis.plurals.contains(name) &&
          !arAnalysis.plurals.contains(name) &&
          !missing.contains(name)) {
        violations.add(
          L10nViolation(
            rule: _arbPluralParity,
            file: arPath,
            message: 'Arabic "$key" must use ICU plural for {$name}',
          ),
        );
      }
    }

    for (final entry in arAnalysis.pluralSelectors.entries) {
      final missingCategories = _arabicPluralCategories
          .where((category) => !entry.value.contains(category))
          .toList();
      if (missingCategories.isNotEmpty) {
        violations.add(
          L10nViolation(
            rule: _arbArabicPluralCategories,
            file: arPath,
            message:
                'Arabic plural "${entry.key}" in "$key" is missing '
                'categories: ${missingCategories.join(', ')}',
          ),
        );
      }
    }
    for (final entry in enAnalysis.pluralSelectors.entries) {
      if (!entry.value.contains('one') || !entry.value.contains('other')) {
        violations.add(
          L10nViolation(
            rule: _arbEnglishPluralCategories,
            file: enPath,
            message:
                'English plural "${entry.key}" in "$key" needs one and other',
          ),
        );
      }
    }

    for (final pattern in _bannedPatterns) {
      if (!pattern.pattern.hasMatch(arValue)) continue;
      final allowed = _arbBannedAllow[pattern.rule]?[key];
      if (allowed != null) continue;
      violations.add(
        L10nViolation(
          rule: _arbBannedPattern,
          file: arPath,
          message: '"$key": ${pattern.hint}',
        ),
      );
    }

    for (final token in _latinTokens(arAnalysis.textOnly)) {
      if (_allowedLatinTokens.contains(token)) continue;
      violations.add(
        L10nViolation(
          rule: _arbLatinToken,
          file: arPath,
          message:
              'Arabic "$key" contains non-allowlisted Latin token "$token"',
        ),
      );
    }
  }

  return en.length;
}

Set<String>? _declaredPlaceholders(Map<String, Object?> raw, String key) {
  final meta = raw['@$key'];
  if (meta is! Map) return null;
  final placeholders = meta['placeholders'];
  if (placeholders is! Map) return null;
  return <String>{
    for (final name in placeholders.keys) name.toString(),
  };
}

List<String> _latinTokens(StringBuffer text) {
  final matches = RegExp(
    '[A-Za-z][A-Za-z0-9_]*',
  ).allMatches(text.toString());
  return <String>[for (final match in matches) match.group(0)!];
}

// ------------------------------------------------------- ICU message model

class _IcuAnalysis {
  final Set<String> variables = <String>{};
  final Map<String, Set<String>> pluralSelectors = <String, Set<String>>{};
  final Set<String> plurals = <String>{};
  final StringBuffer textOnly = StringBuffer();
  bool malformed = false;
}

_IcuAnalysis _analyseIcu(String message) {
  final analysis = _IcuAnalysis();
  _parseIcu(message, analysis);
  return analysis;
}

void _parseIcu(String message, _IcuAnalysis analysis) {
  var index = 0;
  while (index < message.length) {
    final char = message[index];
    if (char == '}') {
      // Stray closing brace: treat as text so select bodies parse cleanly.
      analysis.textOnly.write(' ');
      index++;
      continue;
    }
    if (char != '{') {
      var end = index;
      while (end < message.length && message[end] != '{') {
        end++;
      }
      final chunk = message.substring(index, end).replaceAll('}', ' ');
      analysis.textOnly.write(chunk);
      index = end;
      continue;
    }
    final close = _matchingBrace(message, index);
    if (close < 0) {
      analysis.malformed = true;
      return;
    }
    final inner = message.substring(index + 1, close);
    final firstComma = _topLevelIndexOf(inner, ',');
    if (firstComma < 0) {
      analysis.variables.add(inner.trim());
      index = close + 1;
      continue;
    }
    final name = inner.substring(0, firstComma).trim();
    final rest = inner.substring(firstComma + 1);
    final secondComma = _topLevelIndexOf(rest, ',');
    final kind = (secondComma < 0 ? rest : rest.substring(0, secondComma))
        .trim();
    if (secondComma >= 0 &&
        (kind == 'plural' || kind == 'select' || kind == 'selectordinal')) {
      analysis.variables.add(name);
      final body = rest.substring(secondComma + 1);
      final cases = _parseIcuCases(body);
      if (kind == 'plural') {
        analysis.plurals.add(name);
        analysis.pluralSelectors
            .putIfAbsent(name, () => <String>{})
            .addAll(cases.keys);
      }
      for (final submessages in cases.values) {
        _parseIcu(submessages, analysis);
      }
      index = close + 1;
      continue;
    }
    analysis.variables.add(name);
    index = close + 1;
  }
}

int _matchingBrace(String source, int openIndex) {
  var depth = 0;
  for (var i = openIndex; i < source.length; i++) {
    final char = source[i];
    if (char == '{') {
      depth++;
    } else if (char == '}') {
      depth--;
      if (depth == 0) return i;
    }
  }
  return -1;
}

int _topLevelIndexOf(String source, String needle) {
  var depth = 0;
  for (var i = 0; i < source.length; i++) {
    final char = source[i];
    if (char == '{') {
      depth++;
    } else if (char == '}') {
      depth--;
    } else if (depth == 0 && char == needle) {
      return i;
    }
  }
  return -1;
}

Map<String, String> _parseIcuCases(String body) {
  final cases = <String, String>{};
  var i = 0;
  while (i < body.length) {
    while (i < body.length && body[i].trim().isEmpty) {
      i++;
    }
    if (i >= body.length) break;
    var selectorEnd = i;
    while (selectorEnd < body.length &&
        body[selectorEnd].trim().isNotEmpty &&
        body[selectorEnd] != '{') {
      selectorEnd++;
    }
    final selector = body.substring(i, selectorEnd).trim();
    var braceStart = selectorEnd;
    while (braceStart < body.length && body[braceStart] != '{') {
      braceStart++;
    }
    if (braceStart >= body.length) break;
    final close = _matchingBrace(body, braceStart);
    if (close < 0) break;
    cases[selector] = body.substring(braceStart + 1, close);
    i = close + 1;
  }
  return cases;
}

// -------------------------------------------------- feature `_t` pairs

class _TPair {
  const _TPair(this.en, this.ar, this.line);

  final String en;
  final String ar;
  final int line;
}

class _StringRead {
  const _StringRead(this.value, this.next);

  final String value;
  final int next;
}

int _scanFeatureStrings(Directory appRoot, List<L10nViolation> violations) {
  final features = Directory('${appRoot.path}/lib/features');
  if (!features.existsSync()) return 0;
  final files =
      features
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('_strings.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in files) {
    final rel = _relative(appRoot, file);
    final base = rel.split('/').last;
    final source = file.readAsStringSync();
    final pairs = _extractTPairs(source);
    final budget = _featurePairBudget[base];
    if (budget == null) {
      if (pairs.isNotEmpty) {
        violations.add(
          L10nViolation(
            rule: _featurePairBudgetRule,
            file: rel,
            message:
                'Unbudgeted feature string file with ${pairs.length} _t pairs; '
                'add a budget entry naming the owning wave task',
          ),
        );
      }
    } else if (pairs.length > budget) {
      violations.add(
        L10nViolation(
          rule: _featurePairBudgetRule,
          file: rel,
          message:
              '_t pair budget exceeded (${pairs.length} > $budget); move new '
              'copy into lib/l10n ARB keys',
        ),
      );
    }

    final bannedCounts = <String, int>{};
    for (final pair in pairs) {
      if (pair.ar.trim().isEmpty) {
        violations.add(
          L10nViolation(
            rule: _featureEmptyValue,
            file: rel,
            line: pair.line,
            message: 'Empty Arabic value for _t pair',
          ),
        );
      }
      final enVars = _dartInterpolations(pair.en);
      final arVars = _dartInterpolations(pair.ar);
      if (enVars.length != arVars.length || !enVars.every(arVars.contains)) {
        violations.add(
          L10nViolation(
            rule: _featurePlaceholderParity,
            file: rel,
            line: pair.line,
            message:
                'Interpolation mismatch: EN {${enVars.join(', ')}} vs '
                'AR {${arVars.join(', ')}}',
          ),
        );
      }
      if (pair.ar.trim() == pair.en.trim()) {
        final residual = _stripInterpolations(pair.ar).replaceAll(
          RegExp('[^A-Za-z]+'),
          ' ',
        );
        final tokens = residual
            .split(' ')
            .where((token) => token.isNotEmpty)
            .toList();
        final allowed =
            tokens.isEmpty || tokens.every(_allowedLatinTokens.contains);
        if (!allowed) {
          violations.add(
            L10nViolation(
              rule: _featureIdenticalValue,
              file: rel,
              line: pair.line,
              message: 'Arabic value is identical to English: "${pair.en}"',
            ),
          );
        }
      }
      final strippedAr = _stripInterpolations(pair.ar);
      for (final match in RegExp(
        '[A-Za-z][A-Za-z0-9_]*',
      ).allMatches(strippedAr)) {
        final token = match.group(0)!;
        if (_allowedLatinTokens.contains(token)) continue;
        if (_featureLatinAllow[base]?.contains(token) ?? false) continue;
        violations.add(
          L10nViolation(
            rule: _featureLatinToken,
            file: rel,
            line: pair.line,
            message:
                'Arabic text contains non-allowlisted Latin token "$token"',
          ),
        );
      }
      for (final pattern in _bannedPatterns) {
        if (pattern.pattern.hasMatch(pair.ar)) {
          bannedCounts.update(
            pattern.rule,
            (value) => value + 1,
            ifAbsent: () => 1,
          );
        }
      }
    }
    for (final entry in bannedCounts.entries) {
      final allowedCount = _featureBannedBudget[base]?[entry.key] ?? 0;
      if (entry.value > allowedCount) {
        violations.add(
          L10nViolation(
            rule: _featureBannedPattern,
            file: rel,
            message:
                '${entry.key}: ${entry.value} occurrence(s) exceed the frozen '
                'budget of $allowedCount '
                '(owner: ${_featureFileOwner[base] ?? 'unassigned'})',
          ),
        );
      }
    }
  }
  return files.length;
}

List<_TPair> _extractTPairs(String src) {
  final pairs = <_TPair>[];
  var pos = 0;
  while (true) {
    final index = src.indexOf('_t(', pos);
    if (index < 0) break;
    final prefix = src.substring(index >= 12 ? index - 12 : 0, index);
    if (RegExp(r'\bString\s+$').hasMatch(prefix)) {
      pos = index + 3;
      continue;
    }
    final en = _readConcatString(src, index + 3);
    if (en == null) {
      pos = index + 3;
      continue;
    }
    var cursor = _skipWhitespace(src, en.next);
    if (cursor >= src.length || src[cursor] != ',') {
      pos = index + 3;
      continue;
    }
    final ar = _readConcatString(src, cursor + 1);
    if (ar == null) {
      pos = index + 3;
      continue;
    }
    cursor = _skipWhitespace(src, ar.next);
    if (cursor >= src.length || src[cursor] != ')') {
      pos = index + 3;
      continue;
    }
    final line = '\n'.allMatches(src.substring(0, index)).length + 1;
    pairs.add(_TPair(en.value, ar.value, line));
    pos = ar.next;
  }
  return pairs;
}

int _skipWhitespace(String source, int index) {
  var cursor = index;
  while (cursor < source.length && source[cursor].trim().isEmpty) {
    cursor++;
  }
  return cursor;
}

_StringRead? _readConcatString(String source, int index) {
  var cursor = _skipWhitespace(source, index);
  if (cursor >= source.length) return null;
  final quote = source[cursor];
  if (quote != "'" && quote != '"') return null;
  final buffer = StringBuffer();
  while (true) {
    final read = _readStringLiteral(source, cursor);
    if (read == null) return null;
    buffer.write(read.value);
    final next = _skipWhitespace(source, read.next);
    if (next < source.length && (source[next] == "'" || source[next] == '"')) {
      cursor = next;
      continue;
    }
    return _StringRead(buffer.toString(), next);
  }
}

_StringRead? _readStringLiteral(String source, int start) {
  final quote = source[start];
  var i = start + 1;
  final buffer = StringBuffer();
  while (i < source.length) {
    final char = source[i];
    if (char == r'\') {
      if (i + 1 < source.length) {
        buffer.write(source.substring(i, i + 2));
        i += 2;
        continue;
      }
      return null;
    }
    if (char == quote) {
      return _StringRead(buffer.toString(), i + 1);
    }
    buffer.write(char);
    i++;
  }
  return null;
}

Set<String> _dartInterpolations(String value) {
  final names = <String>{};
  for (final match in RegExp(r'\$\{([A-Za-z_][A-Za-z0-9_]*)').allMatches(
    value,
  )) {
    names.add(match.group(1)!);
  }
  final withoutBraced = value.replaceAll(RegExp(r'\$\{[^}]*\}'), ' ');
  for (final match in RegExp(
    r'\$([A-Za-z_][A-Za-z0-9_]*)',
  ).allMatches(withoutBraced)) {
    names.add(match.group(1)!);
  }
  return names;
}

String _stripInterpolations(String value) {
  final withoutBraced = value.replaceAll(RegExp(r'\$\{[^}]*\}'), ' ');
  return withoutBraced.replaceAll(RegExp(r'\$[A-Za-z_][A-Za-z0-9_]*'), ' ');
}

// ------------------------------------------- hardcoded English (Dart UI)

bool _isUiDartFile(String rel) {
  if (rel.startsWith('lib/core/widgets/') ||
      rel.startsWith('lib/core/ui/') ||
      rel.contains('/presentation/')) {
    return true;
  }
  final base = rel.split('/').last;
  return base == 'main.dart' ||
      base == 'app.dart' ||
      base == 'module_route_frame.dart' ||
      base.endsWith('_entry.dart');
}

/// Removes Dart `$name` and `${...}` interpolations (with balanced braces)
/// so only literal copy remains for English-prose checks.
String _stripDartInterpolations(String value) {
  final buffer = StringBuffer();
  var i = 0;
  while (i < value.length) {
    final char = value[i];
    if (char != r'$') {
      buffer.write(char);
      i++;
      continue;
    }
    if (i + 1 < value.length && value[i + 1] == '{') {
      var depth = 0;
      i++;
      while (i < value.length) {
        final current = value[i];
        if (current == '{') {
          depth++;
        } else if (current == '}') {
          depth--;
          if (depth == 0) {
            i++;
            break;
          }
        }
        i++;
      }
      buffer.write(' ');
      continue;
    }
    i++;
    while (i < value.length && RegExp('[A-Za-z0-9_]').hasMatch(value[i])) {
      i++;
    }
    buffer.write(' ');
  }
  return buffer.toString();
}

int _scanDartUiLiterals(Directory appRoot, List<L10nViolation> violations) {
  final lib = Directory('${appRoot.path}/lib');
  if (!lib.existsSync()) return 0;
  final files =
      lib
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  var inspected = 0;
  final literalPattern = RegExp(
    r"'(?:[^'\\\n]|\\.)*'"
    r'|"(?:[^"\\\n]|\\.)*"',
  );
  final prosePattern = RegExp(r'[A-Za-z]{2,}\s+[A-Za-z]{2,}');
  final uiParamPattern = RegExp(
    '''(?:text|label|labelText|hintText|helperText|errorText|tooltip|'''
    '''semanticLabel|title|subtitle|message|hint|content|placeholder)'''
    r'''\s*:\s*(?:const\s+)?(?:Text\(\s*)?'''
    r'''(?:'([^'\\\n]*)'|"([^"\\\n]*)")''',
  );
  final textWidgetPattern = RegExp(
    r'''(?<![A-Za-z0-9_])(?:Text|SelectableText|Tooltip|SnackBar)\(\s*'''
    r'''(?:const\s+)?(?:'([^'\\\n]*)'|"([^"\\\n]*)")''',
  );

  for (final file in files) {
    final rel = _relative(appRoot, file);
    if (rel.contains('/l10n/') ||
        rel.endsWith('_strings.dart') ||
        rel.startsWith('lib/core/l10n/')) {
      continue;
    }
    if (!_isUiDartFile(rel)) continue;
    inspected++;
    final source = _stripDartComments(file.readAsStringSync());
    final allow = _dartLiteralAllow[rel] ?? const <String, _Allow>{};

    void report(int offset, String literal) {
      final line = '\n'.allMatches(source.substring(0, offset)).length + 1;
      violations.add(
        L10nViolation(
          rule: _dartUiLiteral,
          file: rel,
          line: line,
          message: 'Hardcoded English UI literal "$literal" is not allowlisted',
        ),
      );
    }

    for (final match in literalPattern.allMatches(source)) {
      final literal = match.group(0)!;
      final value = literal.substring(1, literal.length - 1);
      final residue = _stripDartInterpolations(value);
      if (!prosePattern.hasMatch(residue)) continue;
      if (allow.containsKey(value)) continue;
      report(match.start, value);
    }
    for (final pattern in <RegExp>[uiParamPattern, textWidgetPattern]) {
      for (final match in pattern.allMatches(source)) {
        final value = match.group(1) ?? match.group(2) ?? '';
        final residue = _stripDartInterpolations(value);
        if (!RegExp('[A-Za-z]').hasMatch(residue)) continue;
        final tokens = RegExp(
          '[A-Za-z][A-Za-z0-9_]*',
        ).allMatches(residue).map((m) => m.group(0)!).toList();
        if (tokens.every(_allowedLatinTokens.contains)) continue;
        if (allow.containsKey(value)) continue;
        report(match.start, value);
      }
    }
  }
  return inspected;
}

String _stripDartComments(String source) {
  final buffer = StringBuffer();
  var i = 0;
  while (i < source.length) {
    final char = source[i];
    final next = i + 1 < source.length ? source[i + 1] : '';
    if (char == '/' && next == '/') {
      while (i < source.length && source[i] != '\n') {
        i++;
      }
      continue;
    }
    if (char == '/' && next == '*') {
      i += 2;
      while (i + 1 < source.length &&
          !(source[i] == '*' && source[i + 1] == '/')) {
        if (source[i] == '\n') buffer.write('\n');
        i++;
      }
      i += 2;
      continue;
    }
    if (char == "'" || char == '"') {
      final quote = char;
      buffer.write(char);
      i++;
      while (i < source.length) {
        final current = source[i];
        if (current == r'\' && i + 1 < source.length) {
          buffer.write(source.substring(i, i + 2));
          i += 2;
          continue;
        }
        buffer.write(current);
        i++;
        if (current == quote) break;
      }
      continue;
    }
    buffer.write(char);
    i++;
  }
  return buffer.toString();
}

// ------------------------------------------- native resource scanning

void _scanNativeResources(Directory appRoot, List<L10nViolation> violations) {
  final root = appRoot.path;
  void scanPlistTree(String directory) {
    final dir = Directory('$root/$directory');
    if (!dir.existsSync()) return;
    for (final file
        in dir
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('Info.plist'))) {
      final rel = _relative(appRoot, file);
      final source = file.readAsStringSync();
      final allow = _nativePlistAllow[rel] ?? const <String>{};
      final pattern = RegExp(
        r'<key>([^<]+)</key>\s*<string>([^<]*)</string>',
      );
      for (final match in pattern.allMatches(source)) {
        final key = match.group(1)!;
        final value = match.group(2)!;
        final userFacing =
            key.endsWith('UsageDescription') || key == 'CFBundleDisplayName';
        if (!userFacing) continue;
        if (!_hasUnapprovedEnglish(value)) continue;
        if (allow.contains(key)) continue;
        final line =
            '\n'
                .allMatches(
                  source.substring(0, match.start),
                )
                .length +
            1;
        violations.add(
          L10nViolation(
            rule: _nativeUnlocalized,
            file: rel,
            line: line,
            message:
                '$key is English-only; add ar.lproj/InfoPlist.strings '
                '(owner: T-P6-10)',
          ),
        );
      }
    }
  }

  scanPlistTree('ios');
  scanPlistTree('macos');

  final manifest = File('$root/android/app/src/main/AndroidManifest.xml');
  if (manifest.existsSync()) {
    final rel = _relative(appRoot, manifest);
    for (final match in RegExp(
      'android:label="([^"]*)"',
    ).allMatches(manifest.readAsStringSync())) {
      final value = match.group(1)!;
      if (!_hasUnapprovedEnglish(value)) continue;
      violations.add(
        L10nViolation(
          rule: _nativeUnlocalized,
          file: rel,
          message: 'android:label "$value" is not brand-only',
        ),
      );
    }
  }

  final xib = File('$root/macos/Runner/Base.lproj/MainMenu.xib');
  if (xib.existsSync()) {
    const rel = 'macos/Runner/Base.lproj/MainMenu.xib';
    final hasArabicMenu = Directory(
      '$root/macos/Runner/ar.lproj',
    ).existsSync();
    final titles =
        RegExp(
              'title="([^"]*)"',
            )
            .allMatches(xib.readAsStringSync())
            .where(
              (match) => _hasUnapprovedEnglish(match.group(1)!),
            );
    if (titles.isNotEmpty &&
        !hasArabicMenu &&
        !_nativeFileAllow.contains(rel)) {
      violations.add(
        L10nViolation(
          rule: _nativeUnlocalized,
          file: rel,
          message:
              '${titles.length} English menu titles without ar.lproj '
              '(owner: T-P6-10)',
        ),
      );
    }
  }

  final uiCall = RegExp(
    '(?:Text|LocalizedStringResource|Button|Label|Toggle|Section|'
    r'accessibilityLabel)\(\s*"((?:[^"\\]|\\.)*)"',
  );
  final copyConstant = RegExp(
    r'(?:static\s+)?let\s+\w+\s*(?::\s*[\w<>\.]+)?\s*=\s*"((?:[^"\\]|\\.)*)"',
  );
  for (final directory in const <String>[
    'ios/LifeOSWidgets',
    'ios/FocusShieldExtensions',
    'macos/Runner/Telemetry',
  ]) {
    final dir = Directory('$root/$directory');
    if (!dir.existsSync()) continue;
    for (final file
        in dir
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.swift'))) {
      final rel = _relative(appRoot, file);
      final source = file.readAsStringSync();
      final hasEnglish = <RegExp>[uiCall, copyConstant].any(
        (pattern) => pattern.allMatches(source).any((match) {
          final literal = match.group(1)!;
          if (literal.contains(r'\(') || literal.contains(r'\"')) {
            return false;
          }
          if (RegExp(r'^[a-z][A-Za-z0-9_.\-]*$').hasMatch(literal)) {
            return false;
          }
          if (RegExp(r'^[A-Z][A-Za-z0-9_]*$').hasMatch(literal) &&
              !RegExp(r'^[A-Z][a-z]+$').hasMatch(literal)) {
            return false;
          }
          return _hasUnapprovedEnglish(literal);
        }),
      );
      if (!hasEnglish) continue;
      if (_nativeFileAllow.contains(rel)) continue;
      violations.add(
        L10nViolation(
          rule: _nativeUnlocalized,
          file: rel,
          message: 'English SwiftUI copy without ar.lproj (owner: T-P6-10)',
        ),
      );
    }
  }
}

bool _hasUnapprovedEnglish(String value) {
  if (!RegExp('[A-Za-z]').hasMatch(value)) return false;
  final tokens = RegExp(
    '[A-Za-z][A-Za-z0-9_]*',
  ).allMatches(value).map((m) => m.group(0)!).toList();
  return tokens.any((token) => !_allowedLatinTokens.contains(token));
}

String _relative(Directory root, File file) {
  String normalize(String value) => value.replaceAll(r'\', '/');
  final rootPath = normalize(root.absolute.path);
  final rootTrimmed = rootPath.endsWith('/')
      ? rootPath.substring(0, rootPath.length - 1)
      : rootPath;
  final path = normalize(file.absolute.path);
  if (path == rootTrimmed) return '';
  return path.startsWith('$rootTrimmed/')
      ? path.substring(rootTrimmed.length + 1)
      : path;
}
