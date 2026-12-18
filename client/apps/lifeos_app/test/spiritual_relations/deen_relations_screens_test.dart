import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/spiritual_relations/application/deen_relations_controller.dart';
import 'package:lifeos_app/features/spiritual_relations/data/spiritual_relations_gateway.dart';
import 'package:lifeos_app/features/spiritual_relations/data/spiritual_relations_repository.dart';
import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/deen_relations_screen.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/widgets/add_relative_sheet.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/widgets/cadence_badge.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/widgets/interaction_log_sheet.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/widgets/prayer_heat_strip.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../golden_shared.dart';
import '../sensory/sensory_support.dart';
import 'task401_support.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

Future<void> _pumpFixed(
  WidgetTester tester,
  DeenRelationsState state, {
  bool arabic = false,
  Size surface = const Size(390, 2400),
}) async {
  tester.view
    ..physicalSize = surface
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    goldenApp(
      home: const DeenRelationsScreen(),
      variant: goldenVariants[arabic ? 2 : 0],
      overrides: [
        sensoryGatewayProvider.overrideWithValue(
          FakeSensoryGateway.empty(),
        ),
        deenRelationsControllerProvider.overrideWith(
          () => FixedDeenRelationsController(state),
        ),
      ],
    ),
  );
  await _settle(tester);
}

Future<void> _pumpWithRepository(
  WidgetTester tester,
  FakeSpiritualRepository repository, {
  bool arabic = false,
  TargetPlatform platform = TargetPlatform.android,
  Size surface = const Size(390, 2400),
}) async {
  tester.view
    ..physicalSize = surface
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    goldenApp(
      home: const DeenRelationsScreen(),
      variant: goldenVariants[arabic ? 2 : 0],
      overrides: [
        sensoryGatewayProvider.overrideWithValue(
          FakeSensoryGateway.empty(),
        ),
        spiritualRelationsRepositoryProvider.overrideWith(
          (ref) async => repository,
        ),
        platformCapabilitiesProvider.overrideWithValue(
          PlatformCapabilities(platform: platform),
        ),
      ],
    ),
  );
  await _settle(tester);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('loading face renders obsidian shimmer skeletons', (
    tester,
  ) async {
    await _pumpFixed(tester, const DeenRelationsLoading());
    expect(find.byType(LoadingShimmer), findsWidgets);
    expect(find.text('Loading your Deen & Relations…'), findsOneWidget);
  });

  testWidgets('empty face carries purposeful guidance + one primary CTA', (
    tester,
  ) async {
    await _pumpFixed(tester, const DeenRelationsEmpty());
    expect(
      find.text('Start your Deen & Relations circle'),
      findsOneWidget,
    );
    expect(find.byType(EmptyStateView), findsOneWidget);
    expect(find.byType(LifeOsButton), findsOneWidget);
    expect(find.text('Add relative'), findsOneWidget);
    expect(
      find.textContaining('Add your first relative'),
      findsOneWidget,
    );
  });

  testWidgets('error face shows calm copy + retry and re-runs the load', (
    tester,
  ) async {
    final repository = FakeSpiritualRepository(
      loadFailure: const SpiritualFailure('no network'),
    );
    await _pumpWithRepository(tester, repository);
    expect(
      find.text('Something went wrong loading your Deen & Relations view.'),
      findsOneWidget,
    );
    expect(find.text('Check your connection and try again.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(repository.loadCount, 1);
    await tester.tap(find.text('Try again'));
    await _settle(tester);
    expect(repository.loadCount, 2);
    expect(find.byType(ErrorStateView), findsOneWidget);
  });

  testWidgets(
    'controller transitions loading -> populated',
    (
      tester,
    ) async {
      final gate = Completer<void>();
      final repository = FakeSpiritualRepository(loadCompleter: gate);
      await _pumpWithRepository(tester, repository);
      expect(find.byType(LoadingShimmer), findsWidgets);
      gate.complete();
      await _settle(tester);
      expect(find.text('Deen & Relations'), findsOneWidget);
      expect(find.textContaining("Today's prayers"), findsOneWidget);
      expect(find.text('Uncle Tarek'), findsWidgets);
    },
  );

  testWidgets(
    'controller offline snapshot renders the cached banner',
    (
      tester,
    ) async {
      final offlineRepo = FakeSpiritualRepository(
        snapshot: SpiritualSnapshot(
          analytics: sampleAnalytics(),
          cadence: sampleCadence(),
          tinyHabits: sampleTinyHabits(),
          offline: true,
        ),
      );
      await _pumpWithRepository(tester, offlineRepo);
      expect(
        find.textContaining("You're offline — showing your cached circle."),
        findsOneWidget,
      );
      expect(find.text('Uncle Tarek'), findsOneWidget);
    },
  );

  testWidgets(
    'populated face renders heat strip, insight, cadence and habits',
    (
      tester,
    ) async {
      await _pumpFixed(tester, samplePopulated());
      expect(find.text('Prayer consistency'), findsOneWidget);
      expect(find.byType(PrayerHeatStrip), findsOneWidget);
      expect(
        find.text(
          'On nights you slept after 1:00 AM, Fajr was missed 50% of the time.',
        ),
        findsOneWidget,
      );
      expect(find.text('Relatives Circle (Silat al-Rahim)'), findsOneWidget);
      expect(find.text('Uncle Tarek'), findsOneWidget);
      expect(find.text('Overdue'), findsOneWidget);
      expect(find.text('Due soon'), findsOneWidget);
      expect(find.text('Contacted recently'), findsOneWidget);
      expect(find.text('3 days overdue'), findsOneWidget);
      expect(find.text('Prefers morning calls'), findsOneWidget);
      expect(find.text('1 page of Quran after Fajr'), findsOneWidget);
      expect(find.text('Morning Adhkar after breakfast'), findsOneWidget);
      expect(find.text('Zakat Hawl'), findsOneWidget);
      expect(find.byType(ErrorStateView), findsNothing);
    },
  );

  testWidgets('non-judgmental analytics copy has no shame language', (
    tester,
  ) async {
    await _pumpFixed(tester, samplePopulated());
    for (final banned in ['shame', 'guilt', 'lazy', 'punish', 'failure']) {
      expect(find.textContaining(banned), findsNothing);
    }
  });

  testWidgets('empty analytics shows gentle guidance instead of a rate', (
    tester,
  ) async {
    await _pumpFixed(
      tester,
      DeenRelationsPopulated(
        analytics: sampleAnalytics(withCorrelation: false),
        cadence: sampleCadence(),
        tinyHabits: sampleTinyHabits(),
      ),
    );
    expect(
      find.text('Log Fajr and a bedtime to see gentle patterns here.'),
      findsOneWidget,
    );
  });

  testWidgets('offline face shows the cached indicator above content', (
    tester,
  ) async {
    await _pumpFixed(tester, sampleOffline());
    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(
      find.textContaining("You're offline — showing your cached circle."),
      findsOneWidget,
    );
    expect(find.text('Uncle Tarek'), findsOneWidget);
  });

  testWidgets('Arabic RTL renders every face with zero overflow', (
    tester,
  ) async {
    for (final state in [
      const DeenRelationsLoading(),
      const DeenRelationsEmpty(),
      samplePopulated(zakatReport: sampleZakatReport()),
      sampleOffline(),
      const DeenRelationsError(),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await _pumpFixed(tester, state, arabic: true);
      expect(tester.takeException(), isNull, reason: 'state $state overflowed');
    }
    expect(find.text('الدين والصلة'), findsOneWidget);
    expect(find.text('حاول مجددًا'), findsOneWidget);
  });

  testWidgets('cadence badge colors come from LifeOSTokens only', (
    tester,
  ) async {
    expect(
      CadenceBadge.colorFor(CadenceStatus.ok),
      LifeOSTokens.statusPositive,
    );
    expect(
      CadenceBadge.colorFor(CadenceStatus.dueSoon),
      LifeOSTokens.statusWarning,
    );
    expect(
      CadenceBadge.colorFor(CadenceStatus.breached),
      LifeOSTokens.pillarFamily,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: LifeOsTheme.build(Brightness.dark),
        home: const Scaffold(
          body: Column(
            children: [
              CadenceBadge(status: CadenceStatus.ok, label: 'ok'),
              CadenceBadge(status: CadenceStatus.dueSoon, label: 'due'),
              CadenceBadge(status: CadenceStatus.breached, label: 'late'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('ok'), findsOneWidget);
    expect(find.byType(CadenceBadge), findsNWidgets(3));
  });

  testWidgets('prayer sheet locks while in flight and logs once', (
    tester,
  ) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final repository = FakeSpiritualRepository()
      ..prayerGate = Completer<bool>();
    await _pumpWithRepository(tester, repository);

    await tester.tap(find.text('Log').first);
    await _settle(tester);
    expect(find.text('Log Fajr'), findsOneWidget);
    expect(find.text('Congregation'), findsOneWidget);
    expect(find.text('On time'), findsOneWidget);
    expect(find.text('Late'), findsOneWidget);
    expect(find.text('Missed'), findsOneWidget);

    await tester.tap(find.text('Congregation'));
    await tester.pump();
    // Second tap while busy must be ignored (double-tap guard).
    await tester.tap(find.text('Missed'), warnIfMissed: false);
    await tester.pump();
    expect(repository.prayerCalls, hasLength(1));
    expect(repository.prayerCalls.single['prayer'], 'fajr');
    expect(repository.prayerCalls.single['status'], 'congregation');
    expect(
      repository.prayerCalls.single['client_event_id'],
      startsWith('prayer-fajr-'),
    );
    expect(haptics, isNotEmpty);

    repository.prayerGate!.complete(true);
    await _settle(tester);
    expect(find.text('Log Fajr'), findsNothing);
    expect(repository.loadCount, greaterThan(1));
  });

  testWidgets('prayer sheet skips haptics on desktop platforms', (
    tester,
  ) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final repository = FakeSpiritualRepository()..prayerFailure = true;
    await _pumpWithRepository(
      tester,
      repository,
      platform: TargetPlatform.macOS,
    );
    await tester.tap(find.text('Log').first);
    await _settle(tester);
    await tester.tap(find.text('On time'));
    await _settle(tester);
    expect(repository.prayerCalls, hasLength(1));
    expect(haptics, isEmpty);
    // Failed save keeps the sheet open with the calm error copy.
    expect(find.text("Couldn't save that. Try again."), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await _settle(tester);
    expect(find.text("Couldn't save that. Try again."), findsNothing);
  });

  testWidgets('interaction sheet logs one-tap type with summary and guard', (
    tester,
  ) async {
    final repository = FakeSpiritualRepository()
      ..interactionGate = Completer<void>();
    await _pumpWithRepository(tester, repository);
    await tester.tap(find.text('Log interaction').first);
    await _settle(tester);
    expect(find.text('Log interaction with Uncle Tarek'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(InteractionLogSheet),
        matching: find.byType(TextField),
      ),
      'asked about her knee',
    );
    await tester.tap(find.text('Call'));
    await _settle(tester);
    expect(repository.interactionCalls, hasLength(1));
    await tester.tap(find.text('Visit'), warnIfMissed: false);
    await tester.pump();
    expect(repository.interactionCalls, hasLength(1));
    expect(repository.interactionCalls.single['relationship_id'], 'rel-1');
    expect(repository.interactionCalls.single['type'], 'call');
    expect(
      repository.interactionCalls.single['summary'],
      'asked about her knee',
    );
    repository.interactionGate!.complete();
    await _settle(tester);
    expect(find.text('Log interaction with Uncle Tarek'), findsNothing);
  });

  testWidgets('add-relative sheet creates a contact with ring and cadence', (
    tester,
  ) async {
    final repository = FakeSpiritualRepository();
    await _pumpWithRepository(tester, repository);
    await tester.tap(find.text('Add relative'));
    await _settle(tester);
    expect(find.text('Add a relative'), findsOneWidget);
    final fields = find.descendant(
      of: find.byType(AddRelativeSheet),
      matching: find.byType(TextField),
    );
    expect(fields, findsNWidgets(4));
    await tester.enterText(fields.at(0), 'Aunt Huda');
    await tester.tap(find.text('Extended kin').last);
    await tester.pump();
    await tester.enterText(fields.at(1), '14');
    await tester.enterText(fields.at(2), 'loves roses');
    await tester.enterText(fields.at(3), 'Visit');
    await tester.tap(find.text('Add relative').last);
    await _settle(tester);
    expect(repository.addCalls, hasLength(1));
    expect(repository.addCalls.single['name'], 'Aunt Huda');
    expect(repository.addCalls.single['ring'], 'extended_kin');
    expect(repository.addCalls.single['cadence_days'], 14);
    expect(repository.addCalls.single['notes'], 'loves roses');
    expect(repository.addCalls.single['communication_style'], 'Visit');
    expect(find.text('Add a relative'), findsNothing);
  });

  testWidgets('zakat card validates inputs, calculates and shows exact due', (
    tester,
  ) async {
    final repository = FakeSpiritualRepository();
    await _pumpWithRepository(tester, repository);
    await tester.tap(find.text('Calculate Zakat'));
    await _settle(tester);
    expect(repository.zakatCalls, isEmpty);
    expect(
      find.text(
        'Enter a valid date (YYYY-MM-DD) and a positive nisab amount.',
      ),
      findsOneWidget,
    );

    final fields = find.byType(TextField);
    // Zakat card fields are the last two TextFields on the screen.
    await tester.enterText(
      fields.at(fields.evaluate().length - 2),
      '2025-11-01',
    );
    await tester.enterText(
      fields.at(fields.evaluate().length - 1),
      '100000.0000',
    );
    await tester.tap(find.text('Calculate Zakat'));
    await _settle(tester);
    expect(repository.zakatCalls, hasLength(1));
    expect(repository.zakatCalls.single['anchor_date'], '2025-11-01');
    expect(repository.zakatCalls.single['nisab_egp'], '100000.0000');
    expect(find.text('Your hawl is complete'), findsOneWidget);
    expect(find.text('Zakatable net: EGP 470000.5'), findsOneWidget);
    expect(find.text('Zakat due: EGP 11750.0125'), findsOneWidget);
    expect(
      find.text('Liquid EGP 350000 · Semi-liquid EGP 120000.5'),
      findsOneWidget,
    );
  });

  testWidgets('zakat card surfaces the failure copy when the API fails', (
    tester,
  ) async {
    final repository = FakeSpiritualRepository(zakatFailure: true);
    await _pumpWithRepository(tester, repository);
    final fields = find.byType(TextField);
    await tester.enterText(
      fields.at(fields.evaluate().length - 2),
      '2025-11-01',
    );
    await tester.enterText(fields.at(fields.evaluate().length - 1), '100000');
    await tester.tap(find.text('Calculate Zakat'));
    await _settle(tester);
    expect(find.text("Couldn't calculate Zakat. Try again."), findsOneWidget);
  });

  testWidgets('below-nisab report shows the no-zakah-due guidance', (
    tester,
  ) async {
    await _pumpFixed(
      tester,
      samplePopulated(
        zakatReport: sampleZakatReport(due: false),
      ),
    );
    expect(
      find.text('Below nisab — no Zakat due.'),
      findsOneWidget,
    );
    expect(find.textContaining('Zakat due:'), findsNothing);
  });
}
