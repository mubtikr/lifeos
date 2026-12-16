// Device-driven wizard walkthrough for TASK-101 (Doc 09 Guard 2 evidence).
//
// Renders the real OnboardingScreen + controller on the target device and
// drives every stage, capturing real screenshots. Only the HTTP transport is a
// fake (the accounting of the 422 is asserted in the Testcontainers suite and
// on the Android device); the widget tree, state machine, Drift draft store
// and localization are the production ones.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_draft_store.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_gateway.dart';
import 'package:lifeos_app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeGateway implements OnboardingGateway {
  bool overConstrained = false;
  bool offline = false;

  @override
  Future<void> putProfile(Map<String, Object?> body) async {
    if (offline) {
      throw DioException(
        requestOptions: RequestOptions(path: '/api/v1/identity/profile'),
        type: DioExceptionType.connectionError,
      );
    }
  }

  @override
  Future<void> putPillars(List<Map<String, Object?>> pillars) async {
    if (!overConstrained) {
      overConstrained = true;
      throw const OnboardingApiException(
        status: 422,
        code: 'over_constraint',
        detail:
            'weekly pillar floors of 54.5 hours exceed the audited '
            'discretionary capacity of 48 hours by 6.5 hours',
      );
    }
  }

  @override
  Future<void> putGoals({
    required List<Map<String, Object?>> bossFights,
    required List<Map<String, Object?>> dailyLevers,
  }) async {}

  @override
  Future<OnboardingStatus> fetchOnboardingStatus() async =>
      const OnboardingStatus(completed: true);

  @override
  Future<OnboardingStatus> completeOnboarding() async {
    if (offline) {
      throw DioException(
        requestOptions: RequestOptions(
          path: '/api/v1/identity/onboarding/complete',
        ),
        type: DioExceptionType.connectionError,
      );
    }
    return const OnboardingStatus(
      completed: true,
      completedAt: '2026-12-16T12:00:00Z',
    );
  }

  @override
  Future<Map<String, dynamic>> fetchProfile() async => {'id': 'profile'};

  @override
  Future<List<Object?>> fetchPillars() async => const [];

  @override
  Future<List<Object?>> fetchGoals() async => const [];
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

final GlobalKey _rootKey = GlobalKey();

/// Captures the app's own rendered pixels (works on desktop, where the host
/// screen cannot be photographed because the GUI session is locked).
Future<void> _captureBoundary(String name) async {
  final object = _rootKey.currentContext?.findRenderObject();
  if (object is! RenderRepaintBoundary) return;
  final image = await object.toImage(pixelRatio: 2);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) return;
  final directory = Directory('${Directory.systemTemp.path}/task101_shots')
    ..createSync(recursive: true);
  final file = File('${directory.path}/$name.png')
    ..writeAsBytesSync(data.buffer.asUint8List());
  debugPrint('TASK101_SHOT ${file.path}');
}

Future<void> _shot(
  IntegrationTestWidgetsFlutterBinding binding,
  String name,
) async {
  try {
    await binding.takeScreenshot(name);
  } on Object {
    // Desktop: fall back to the app's own rasterized output.
    await _captureBoundary(name);
  }
}

Future<void> _enter(WidgetTester tester, int index, String text) async {
  final field = find.byType(TextFormField).at(index);
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _tapText(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target.first);
  await tester.tap(target.first);
  await _settle(tester);
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('onboarding screens walkthrough', (tester) async {
    final database = LifeOsDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final gateway = _FakeGateway();
    final container = ProviderContainer(
      overrides: [
        onboardingDraftStoreProvider.overrideWith(
          (ref) async =>
              OnboardingDraftStore(database, () async => 'device.draft'),
        ),
        onboardingGatewayProvider.overrideWithValue(gateway),
        onboardingCompletionStoreProvider.overrideWith(
          (ref) async => OnboardingCompletionStore(
            await SharedPreferences.getInstance(),
            () async => 'device-user',
          ),
        ),
        onboardingCompleteProvider.overrideWith((ref) async => false),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: _rootKey,
          child: MaterialApp(
            theme: LifeOsTheme.build(Brightness.dark),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const OnboardingScreen(),
          ),
        ),
      ),
    );
    await _settle(tester);

    await _shot(binding, 'ios_01_empty');
    await _tapText(tester, 'Begin Stage 1');

    await _enter(
      tester,
      0,
      'The unlived Tuesday at 41, scrolling while the '
      'work stays unshipped',
    );
    const pillars = [
      'Fajr anchored, family visited',
      'A paid pilot shipped',
      'Verified craft, weekly',
      'Strong, rested, walking',
      'Six months of runway kept',
      'Weekly calls and visits',
      'One finished book a month',
    ];
    for (var i = 0; i < pillars.length; i++) {
      await _enter(tester, i + 1, pillars[i]);
    }
    await _enter(tester, 8, 'I ship verified code before feeds');
    await _settle(tester);
    await _shot(binding, 'ios_02_stage1');
    await _tapText(tester, 'Continue');

    final audit = ['49', '45', '5', '21', '6'];
    for (var i = 0; i < audit.length; i++) {
      await _enter(tester, i, audit[i]);
    }
    await _enter(tester, 5, 'No chronic conditions');
    await _enter(tester, 6, 'Sun-Thu 09:00-18:00');
    await _enter(tester, 7, 'Fajr in jamaa');
    const floors = ['12', '0', '0', '42.5', '0', '0', '0'];
    for (var i = 0; i < floors.length; i++) {
      await _enter(tester, 8 + i, floors[i]);
    }
    await _settle(tester);
    await _shot(binding, 'ios_03_stage2');
    await _tapText(tester, 'Save my reality');
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);
    expect(find.textContaining('6.5'), findsWidgets);
    await _shot(binding, 'ios_04_deficit');

    await _enter(tester, 11, '6');
    await _tapText(tester, 'Save my reality');
    await _settle(tester);

    await _enter(tester, 0, 'Seed Capitalisation Sprint');
    await _enter(tester, 1, 'Ship the paid pilot');
    await _settle(tester);
    await _shot(binding, 'ios_05_stage3');
    await _tapText(tester, 'Enter my season');
    // Completion is the app-shell hand-off; that is captured by
    // onboarding_app_test.dart (Today screen). This harness ends here.
  });

  testWidgets('offline state renders the local-cache banner', (tester) async {
    final database = LifeOsDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final gateway = _FakeGateway()..offline = true;
    final container = ProviderContainer(
      overrides: [
        onboardingDraftStoreProvider.overrideWith(
          (ref) async =>
              OnboardingDraftStore(database, () async => 'device.offline'),
        ),
        onboardingGatewayProvider.overrideWithValue(gateway),
        onboardingCompletionStoreProvider.overrideWith(
          (ref) async => OnboardingCompletionStore(
            await SharedPreferences.getInstance(),
            () async => 'device-user',
          ),
        ),
        onboardingCompleteProvider.overrideWith((ref) async => false),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: _rootKey,
          child: MaterialApp(
            theme: LifeOsTheme.build(Brightness.dark),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const OnboardingScreen(),
          ),
        ),
      ),
    );
    await _settle(tester);
    await _tapText(tester, 'Begin Stage 1');
    await _enter(tester, 0, 'The unlived Tuesday at 41');
    for (var i = 0; i < 7; i++) {
      await _enter(tester, i + 1, 'An ordinary Tuesday that honours pillar $i');
    }
    await _enter(tester, 8, 'I ship verified code before feeds');
    await _tapText(tester, 'Continue');
    for (var i = 0; i < 5; i++) {
      await _enter(tester, i, ['49', '45', '5', '21', '6'][i]);
    }
    for (var i = 0; i < 7; i++) {
      await _enter(tester, 8 + i, ['12', '0', '0', '6', '0', '0', '0'][i]);
    }
    await _tapText(tester, 'Save my reality');
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);
    expect(find.byType(OfflineBanner), findsOneWidget);
    await _shot(binding, 'ios_07_offline');
  });

  testWidgets('error state renders calm copy with retry', (tester) async {
    final container = ProviderContainer(
      overrides: [
        onboardingDraftStoreProvider.overrideWith(
          (ref) async => throw StateError('draft store unavailable'),
        ),
        onboardingGatewayProvider.overrideWithValue(_FakeGateway()),
        onboardingCompleteProvider.overrideWith((ref) async => false),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: _rootKey,
          child: MaterialApp(
            theme: LifeOsTheme.build(Brightness.dark),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const OnboardingScreen(),
          ),
        ),
      ),
    );
    await _settle(tester);
    expect(find.byType(ErrorStateView), findsOneWidget);
    await _shot(binding, 'ios_08_error');
  });
}
