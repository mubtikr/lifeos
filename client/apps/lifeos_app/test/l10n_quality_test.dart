import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/l10n_scanner.dart';

Directory _fixture(Map<String, String> files) {
  final root = Directory.systemTemp.createTempSync('l10n_scanner_test_');
  addTearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });
  for (final entry in files.entries) {
    final file = File('${root.path}/${entry.key}');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(entry.value);
  }
  return root;
}

void main() {
  test('workspace passes every localization quality gate', () {
    final report = scanL10n(Directory.current);
    expect(
      report.violations,
      isEmpty,
      reason: report.violations.map((v) => v.toString()).join('\n'),
    );
    expect(report.isClean, isTrue);
    expect(report.arbKeyCount, greaterThan(300));
    expect(report.scannedStringsFiles, greaterThanOrEqualTo(11));
    expect(report.scannedDartFiles, greaterThan(100));
  });

  test('migrated feature string files contain no legacy _t pairs', () {
    const migrated = <String>[
      'lib/features/macos_menubar/l10n/menubar_strings.dart',
      'lib/features/pulse/l10n/pulse_strings.dart',
      'lib/features/today/l10n/supervisor_strings.dart',
    ];
    for (final path in migrated) {
      final source = File(path).readAsStringSync();
      expect(
        RegExp(r'\b_t\s*\(').hasMatch(source),
        isFalse,
        reason: '$path still declares legacy _t(en, ar) pairs',
      );
    }
  });

  test('scanner catches seeded ARB, feature, Dart UI and native defects', () {
    final fixture = _fixture(<String, String>{
      'lib/l10n/app_en.arb': jsonEncode(<String, Object?>{
        'helloTitle': 'Hello there',
        'untranslatedTitle': 'Same value',
        'emptyValue': 'Something useful',
        'failed': 'Could not load',
        'passiveMsg': 'Saved your data',
        'vagueError': 'Something went wrong',
        'calque': 'Horizon title',
        'latinToken': 'Welcome',
        'countBad': 'You have {count} items',
        'pendingCount':
            '{count, plural, one {1 pending} other {{count} pending}}',
        'metaOnly': 'Hello {name}',
        '@metaOnly': <String, Object?>{
          'placeholders': <String, Object?>{
            'person': <String, Object?>{},
          },
        },
        'broken': 'Hello {name',
        'englishOnly': 'Only in English',
      }),
      'lib/l10n/app_ar.arb': jsonEncode(<String, Object?>{
        'helloTitle': 'مرحباً',
        'untranslatedTitle': 'Same value',
        'emptyValue': '',
        'failed': 'فشل تحميل البيانات',
        'passiveMsg': 'تم حفظ بياناتك',
        'vagueError': 'حدث خطأ ما',
        'calque': 'الأفق الزمني',
        'latinToken': 'مرحباً OpenAI',
        'countBad': 'لديك {count} عناصر',
        'pendingCount':
            '{count, plural, =0 {لا شيء} one {عنصر واحد} two {عنصران} '
            'few {{count} عناصر} many {{count} عنصر} '
            'other {{count} عنصر}}',
        'metaOnly': 'مرحباً',
        'broken': 'مرحباً {name',
        'arabicOnly': 'مفتاح إضافي',
      }),
      'lib/features/demo/l10n/demo_strings.dart': '''
String title() => _t('Hello there', 'مرحباً');
String empty() => _t('Empty state', '   ');
String mismatch() => _t('Saved \$count', 'حفظنا \$n');
String same() => _t('Open settings', 'Open settings');
String passive() => _t('Saved', 'تم حفظ البيانات');
''',
      'lib/features/demo/presentation/demo_screen.dart': '''
Widget buildTitle() => const Text('Hardcoded English title');
Widget buildCount(int n) => Text('\$n');
''',
      'lib/features/demo/data/demo_gateway.dart': '''
String errorBody() => 'Expected a JSON object body';
''',
      'ios/Runner/Info.plist': '''
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
  <key>NSMicrophoneUsageDescription</key>
  <string>LifeOS needs your camera to scan pairing codes</string>
</dict>
</plist>
''',
    });

    final report = scanL10n(fixture);
    final rules = report.violations.map((v) => v.rule).toSet();
    expect(
      rules,
      containsAll(<String>[
        'arb-key-parity',
        'arb-empty-value',
        'arb-identical-value',
        'arb-placeholder-parity',
        'arb-placeholder-metadata',
        'arb-plural-required',
        'arb-arabic-plural-categories',
        'arb-banned-pattern',
        'arb-latin-token',
        'feature-pair-budget',
        'feature-empty-value',
        'feature-placeholder-parity',
        'feature-identical-value',
        'feature-banned-pattern',
        'feature-latin-token',
        'dart-ui-literal',
        'native-unlocalized',
      ]),
      reason: report.violations.map((v) => v.toString()).join('\n'),
    );

    // Data-layer exception strings are out of UI scope and must not be
    // reported as hardcoded UI copy.
    expect(
      report.violations.where((v) => v.file.endsWith('demo_gateway.dart')),
      isEmpty,
    );

    // Interpolation-only literals such as Text('$n') are data, not English.
    final screenViolations = report.violations
        .where((v) => v.file.endsWith('demo_screen.dart'))
        .toList();
    expect(screenViolations, isNotEmpty);
    expect(
      screenViolations.every(
        (v) => v.message.contains('Hardcoded English title'),
      ),
      isTrue,
      reason: screenViolations.map((v) => v.toString()).join('\n'),
    );
  });
}
