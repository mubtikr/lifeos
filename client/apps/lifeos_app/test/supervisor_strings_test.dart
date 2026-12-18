import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/today/l10n/supervisor_strings.dart';
import 'package:material_ui/material_ui.dart';

Future<SupervisorStrings> _stringsFor(
  WidgetTester tester,
  Locale locale,
) async {
  late SupervisorStrings strings;
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Builder(
        builder: (context) {
          strings = SupervisorStrings.of(context);
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return strings;
}

void main() {
  testWidgets('slotLabel formats the local wall clock with an LTR isolate', (
    tester,
  ) async {
    final strings = await _stringsFor(tester, const Locale('en'));
    final start = DateTime.utc(2026, 12, 17, 14, 15);
    final end = DateTime.utc(2026, 12, 17, 15, 15);
    final localStart = start.toLocal();
    final localEnd = end.toLocal();
    expect(
      strings.slotLabel(start, end),
      '${strings.weekdayShort(localStart.weekday)} '
      '\u2066${strings.clock(localStart)}–${strings.clock(localEnd)}\u2069',
    );
  });

  testWidgets('Arabic slotLabel localizes the weekday and keeps start–end', (
    tester,
  ) async {
    final strings = await _stringsFor(tester, const Locale('ar'));
    final local = DateTime(2026, 12, 17, 16, 15);
    final label = strings.slotLabel(local, DateTime(2026, 12, 17, 17, 15));
    expect(label, startsWith('خم '));
    expect(label, contains('\u206616:15–17:15\u2069'));
  });

  testWidgets('rationale falls back by cognitive profile with calm copy', (
    tester,
  ) async {
    final english = await _stringsFor(tester, const Locale('en'));
    expect(
      english.rationaleCopy(
        rationale: '  ',
        cognitiveProfile: 'deep_creative',
      ),
      'Chosen in a deep-focus window — your clearest energy of the day.',
    );
    expect(
      english.rationaleCopy(
        rationale: 'Post-Asr free gap.',
        cognitiveProfile: 'physical_errand',
      ),
      'Post-Asr free gap.',
    );
    expect(
      english.rationaleCopy(cognitiveProfile: 'unknown_profile'),
      'Suggested in your next free focus window.',
    );
  });

  testWidgets('Arabic copy renders native strings, not English fallbacks', (
    tester,
  ) async {
    final strings = await _stringsFor(tester, const Locale('ar'));
    expect(strings.approveAndAdd, 'موافقة وإضافة إلى التقويم');
    expect(strings.shiftTime, 'تغيير الوقت');
    expect(strings.dismiss, 'تجاهل');
    expect(strings.supervisorSummary(1), 'مقترح جدولة واحد للمراجعة');
    // 3–10 uses the Arabic `few` plural category (`مقترحات`), not a bare noun.
    expect(strings.supervisorSummary(3), '3 مقترحات جدولة للمراجعة');
    expect(strings.supervisorSummary(11), '11 مقترح جدولة للمراجعة');
  });
}
