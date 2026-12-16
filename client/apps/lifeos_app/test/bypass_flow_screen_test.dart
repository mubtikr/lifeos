import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/application/bypass_controller.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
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

  Widget app({
    required FocusShieldState shield,
    required FakeFocusShieldHost host,
    required BypassOutbox outbox,
    bool fixBypass = true,
    BypassFlowState flow = const BypassChoosingChannel(),
  }) => goldenApp(
    variant: goldenVariants.first,
    overrides: [
      focusShieldHostProvider.overrideWithValue(host),
      focusShieldSupportedProvider.overrideWithValue(true),
      bypassOutboxProvider.overrideWith((ref) async => outbox),
      focusShieldControllerProvider.overrideWith(
        () => FixedFocusShieldController(shield),
      ),
      if (fixBypass)
        bypassControllerProvider.overrideWith(
          () => FixedBypassController(flow),
        ),
    ],
    home: BypassFlowScreen(clock: () => now),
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

    expect(find.text('Focus Shield is coming soon'), findsOneWidget);
    expect(
      find.textContaining('turns on in a future update'),
      findsOneWidget,
    );
    expect(find.text('Choose apps to shield'), findsNothing);
    expect(host.pickerCalls, 0);
  });

  testWidgets('populated channel sheet lists all three channels', (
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

    expect(find.text('Breaking focus?'), findsOneWidget);
    expect(find.text('Take a 180-second pause'), findsOneWidget);
    expect(find.text("Write why you're breaking focus"), findsOneWidget);
    expect(find.text('Emergency 5-minute pass'), findsOneWidget);
  });

  testWidgets('friction channel validates the typed sentence and returns to '
      'the channel sheet', (tester) async {
    await tester.pumpWidget(
      app(
        shield: const FocusShieldShielding(),
        host: FakeFocusShieldHost(),
        outbox: MemoryBypassOutbox(),
        fixBypass: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("Write why you're breaking focus"));
    await tester.pumpAndSettle();
    expect(find.text('Intentionality check'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(
      find.text('Finish the sentence in all three parts to continue.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byType(TextField),
      'I am actively breaking focus on Deep work in order to open Slack '
      'because a teammate is blocked.',
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Breaking focus?'), findsOneWidget);
  });

  testWidgets('emergency channel grants the pass, logs the event and shows '
      'the granted face', (tester) async {
    final host = FakeFocusShieldHost();
    final outbox = MemoryBypassOutbox();
    await tester.pumpWidget(
      app(
        shield: const FocusShieldShielding(),
        host: host,
        outbox: outbox,
        fixBypass: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Emergency 5-minute pass'));
    await tester.pumpAndSettle();
    expect(find.text('Emergency 5-Minute Pass'), findsOneWidget);

    await tester.tap(find.text('Unlock for 5 minutes'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a reason to continue.'), findsOneWidget);
    expect(host.emergencyPasses, isEmpty);

    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unlock for 5 minutes'));
    await tester.pumpAndSettle();

    expect(host.emergencyPasses.single.minutes, 5);
    expect(host.emergencyPasses.single.reason, 'family');
    expect(find.text('Shield cleared for 5 minutes'), findsOneWidget);
    final entries = await outbox.read();
    expect(entries.single.reason, 'family');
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
    await tester.tap(find.text('Emergency 5-minute pass'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unlock for 5 minutes'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't clear the shield"), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(host.emergencyPasses, hasLength(2));
  });

  testWidgets('offline banner appears while bypass entries wait locally', (
    tester,
  ) async {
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
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Saved on this device — queued for backend sync'),
      findsOneWidget,
    );
  });

  testWidgets('thermal delay counts down and returns to the channel sheet', (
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
    await tester.tap(find.text('Take a 180-second pause'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Pause for 180 seconds'), findsOneWidget);
    expect(find.text('03:00'), findsOneWidget);

    await tester.pump(const Duration(seconds: 60));
    expect(find.text('02:00'), findsOneWidget);

    await tester.pump(const Duration(seconds: 125));
    expect(find.text('Breaking focus?'), findsOneWidget);
  });
}
