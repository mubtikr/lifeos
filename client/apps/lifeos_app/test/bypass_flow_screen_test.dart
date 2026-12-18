import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/application/bypass_controller.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_events_gateway.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_outbox_store.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass_flow_state.dart';
import 'package:lifeos_app/features/focus_shield/domain/focus_shield_state.dart';
import 'package:lifeos_app/features/focus_shield/presentation/bypass_flow_screen.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'task105_support.dart';

void main() {
  setUpAll(loadAppFonts);

  final now = DateTime.utc(2026, 12, 15, 8, 14);

  const arabicVariant = (
    name: 'dark_rtl_ar',
    brightness: Brightness.dark,
    locale: Locale('ar'),
    textScale: 1.0,
  );

  Widget app({
    required FocusShieldState shield,
    required FakeFocusShieldHost host,
    required BypassOutbox outbox,
    FakeBypassEventsGateway? gateway,
    bool fixBypass = true,
    BypassFlowState flow = const BypassChoosingChannel(),
    DateTime Function()? clock,
    GoldenVariant? variant,
  }) => goldenApp(
    variant: variant ?? goldenVariants.first,
    overrides: [
      focusShieldHostProvider.overrideWithValue(host),
      focusShieldSupportedProvider.overrideWithValue(true),
      bypassOutboxProvider.overrideWith((ref) async => outbox),
      bypassEventsGatewayProvider.overrideWithValue(
        gateway ?? FakeBypassEventsGateway(),
      ),
      focusShieldControllerProvider.overrideWith(
        () => FixedFocusShieldController(shield),
      ),
      if (fixBypass)
        bypassControllerProvider.overrideWith(
          () => FixedBypassController(flow),
        ),
    ],
    home: BypassFlowScreen(clock: clock ?? () => now),
  );

  testWidgets('loading state shows the obsidian shimmer and calm copy', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        shield: const FocusShieldInitializing(),
        host: FakeFocusShieldHost(),
        outbox: MemoryBypassOutbox(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(LoadingShimmer), findsNWidgets(3));
    expect(find.text('Preparing your options…'), findsOneWidget);
  });

  testWidgets('empty state shows guidance and opens the native picker', (
    tester,
  ) async {
    final host = FakeFocusShieldHost();
    await tester.pumpWidget(
      app(
        shield: const FocusShieldIdle(),
        host: host,
        outbox: MemoryBypassOutbox(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nothing is blocked right now'), findsOneWidget);
    final cta = find.text('Choose apps to shield');
    expect(cta, findsOneWidget);

    await tester.tap(cta);
    await tester.pumpAndSettle();
    expect(host.pickerCalls, 1);
  });

  testWidgets('disabled state explains the Apple approval wait without a '
      'picker CTA', (tester) async {
    final host = FakeFocusShieldHost();
    await tester.pumpWidget(
      app(
        shield: const FocusShieldDisabled(),
        host: host,
        outbox: MemoryBypassOutbox(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('App blocking is not available in this version yet'),
      findsOneWidget,
    );
    expect(
      find.textContaining('turns on in a future update'),
      findsOneWidget,
    );
    expect(find.text('Choose apps to shield'), findsNothing);
    expect(host.pickerCalls, 0);
  });

  testWidgets('unavailable state explains iPhone-only blocking with a calm '
      'Back action', (tester) async {
    await tester.pumpWidget(
      app(
        shield: const FocusShieldUnavailable(),
        host: FakeFocusShieldHost(),
        outbox: MemoryBypassOutbox(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('App blocking is only available on iPhone'),
      findsOneWidget,
    );
    expect(find.text('Choose apps to shield'), findsNothing);
    expect(find.text('Back'), findsOneWidget);
  });

  testWidgets('populated channel sheet lists all three calm channels', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        shield: const FocusShieldShielding(),
        host: FakeFocusShieldHost(),
        outbox: MemoryBypassOutbox(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Need to get past the shield?'), findsOneWidget);
    expect(find.text('Wait 3 minutes'), findsOneWidget);
    expect(find.text('Put your intention in one sentence'), findsOneWidget);
    expect(find.text('Emergency 5-minute exception'), findsOneWidget);
  });

  testWidgets('friction channel validates each guided field and unlocks after '
      'a complete sentence', (tester) async {
    final host = FakeFocusShieldHost();
    final outbox = MemoryBypassOutbox();
    final gateway = FakeBypassEventsGateway();
    await tester.pumpWidget(
      app(
        shield: const FocusShieldShielding(),
        host: host,
        outbox: outbox,
        gateway: gateway,
        fixBypass: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Put your intention in one sentence'));
    await tester.pumpAndSettle();
    expect(find.text('Intentionality check'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(
      find.text('Write the Highlight you are stepping away from.'),
      findsOneWidget,
    );
    expect(find.text('Write the app you are about to open.'), findsOneWidget);
    expect(find.text('Write your honest reason.'), findsOneWidget);
    expect(host.emergencyPasses, isEmpty);

    await tester.enterText(
      find.byKey(const ValueKey<String>('friction-highlight')),
      'Deep work',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('friction-app')),
      'Slack',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('friction-reason')),
      'a teammate is blocked',
    );
    await tester.pump();
    expect(
      find.text(
        'I am actively breaking focus on Deep work in order to open Slack '
        'because a teammate is blocked.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Shield cleared for 5 minutes'), findsOneWidget);
    expect(
      find.text('Sentence logged. The shield returns in 05:00.'),
      findsOneWidget,
    );
    expect(host.emergencyPasses.single.minutes, 5);
    expect(host.emergencyPasses.single.reason, 'friction_audit');
    expect(gateway.sent, hasLength(1));
    expect(gateway.sent.single.channel, 'friction_audit');
    expect(gateway.sent.single.statement, contains('Deep work'));
    expect(await outbox.read(), isEmpty);
  });

  testWidgets('Arabic RTL friction audit validates Arabic copy, unlocks and '
      'stores the Arabic sentence', (tester) async {
    final host = FakeFocusShieldHost();
    final outbox = MemoryBypassOutbox();
    final gateway = FakeBypassEventsGateway();
    await tester.pumpWidget(
      app(
        shield: const FocusShieldShielding(),
        host: host,
        outbox: outbox,
        gateway: gateway,
        fixBypass: false,
        variant: arabicVariant,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('هل تحتاج إلى تجاوز الحماية؟'), findsOneWidget);
    await tester.tap(find.text('اكتب نيّتك بجملة واحدة'));
    await tester.pumpAndSettle();
    expect(find.text('تدقيق النيّة'), findsOneWidget);

    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب مهمة اليوم التي تتركها.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('friction-highlight')),
      'مراجعة التقرير',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('friction-app')),
      'إنستغرام',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('friction-reason')),
      'أختي اتصلت',
    );
    await tester.tap(find.text('متابعة'));
    await tester.pump();
    await tester.pump();

    expect(find.text('فُتح الدرع لمدة 5 دقائق'), findsOneWidget);
    expect(
      gateway.sent.single.statement,
      'أنا أُنهي تركيزي على مراجعة التقرير لأفتح إنستغرام لأن أختي اتصلت.',
    );
  });

  testWidgets('emergency channel grants the pass, logs the event and shows '
      'the granted face', (tester) async {
    final host = FakeFocusShieldHost();
    final outbox = MemoryBypassOutbox();
    final gateway = FakeBypassEventsGateway();
    await tester.pumpWidget(
      app(
        shield: const FocusShieldShielding(),
        host: host,
        outbox: outbox,
        gateway: gateway,
        fixBypass: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Emergency 5-minute exception'));
    await tester.pumpAndSettle();
    expect(find.text('Emergency 5-Minute Exception'), findsOneWidget);

    await tester.tap(find.text('Unlock the shield for 5 minutes'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a reason to continue.'), findsOneWidget);
    expect(host.emergencyPasses, isEmpty);

    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unlock the shield for 5 minutes'));
    await tester.pump();
    await tester.pump();

    expect(host.emergencyPasses.single.minutes, 5);
    expect(host.emergencyPasses.single.reason, 'family');
    expect(find.text('Shield cleared for 5 minutes'), findsOneWidget);
    expect(
      find.text('Reason logged: Family. The shield returns in 05:00.'),
      findsOneWidget,
    );
    expect(gateway.sent.single.reason, 'family');
    expect(await outbox.read(), isEmpty);
  });

  testWidgets('native unlock failure shows the error state with retry', (
    tester,
  ) async {
    final host = FakeFocusShieldHost()..grantResult = false;
    await tester.pumpWidget(
      app(
        shield: const FocusShieldShielding(),
        host: host,
        outbox: MemoryBypassOutbox(),
        fixBypass: false,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Emergency 5-minute exception'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unlock the shield for 5 minutes'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't clear the shield"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(host.emergencyPasses, hasLength(2));
  });

  testWidgets('offline banner names the queued count and Sync now drains the '
      'outbox', (tester) async {
    final gateway = FakeBypassEventsGateway();
    final outbox = MemoryBypassOutbox([
      BypassOutboxEntry(
        channel: 'emergency_pass',
        reason: 'family',
        occurredAt: now,
      ),
    ]);
    await tester.pumpWidget(
      app(
        shield: const FocusShieldShielding(),
        host: FakeFocusShieldHost(),
        outbox: outbox,
        gateway: gateway,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('1 bypass event saved on this device — waiting to sync'),
      findsOneWidget,
    );
    expect(find.text('Sync now'), findsOneWidget);

    await tester.tap(find.text('Sync now'));
    await tester.pumpAndSettle();
    expect(gateway.sent, hasLength(1));
    expect(await outbox.read(), isEmpty);
    expect(
      find.textContaining('waiting to sync'),
      findsNothing,
      reason: 'The banner disappears once the queue is drained',
    );
  });

  testWidgets('thermal delay counts down from the wall clock, then offers a '
      'calm completion instead of looping silently', (tester) async {
    var clockNow = now;
    await tester.pumpWidget(
      app(
        shield: const FocusShieldShielding(),
        host: FakeFocusShieldHost(),
        outbox: MemoryBypassOutbox(),
        fixBypass: false,
        clock: () => clockNow,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wait 3 minutes'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.text('Breathe calmly. Nothing needs to be done right now.'),
      findsOneWidget,
    );
    expect(find.text('03:00'), findsOneWidget);

    clockNow = now.add(const Duration(seconds: 60));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('02:00'), findsOneWidget);

    clockNow = now.add(const Duration(seconds: 181));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('The three minutes passed'), findsOneWidget);
    expect(find.text('Return to focus'), findsOneWidget);
    expect(find.text('Choose another way'), findsOneWidget);

    await tester.tap(find.text('Choose another way'));
    await tester.pumpAndSettle();
    expect(find.text('Need to get past the shield?'), findsOneWidget);
  });

  testWidgets('cancel on the thermal timer returns to the channel sheet', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        shield: const FocusShieldShielding(),
        host: FakeFocusShieldHost(),
        outbox: MemoryBypassOutbox(),
        fixBypass: false,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wait 3 minutes'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('03:00'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Need to get past the shield?'), findsOneWidget);
  });
}
