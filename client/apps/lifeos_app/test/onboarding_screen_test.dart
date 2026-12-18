import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_draft.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_draft_store.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_gateway.dart';
import 'package:lifeos_app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:lifeos_app/features/onboarding/presentation/widgets/deficit_banner.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubGateway implements OnboardingGateway {
  @override
  Future<void> putProfile(Map<String, Object?> body) async {}

  @override
  Future<void> putPillars(List<Map<String, Object?>> pillars) async {}

  @override
  Future<void> putGoals({
    required List<Map<String, Object?>> bossFights,
    required List<Map<String, Object?>> dailyLevers,
  }) async {}

  @override
  Future<OnboardingStatus> fetchOnboardingStatus() async =>
      const OnboardingStatus(completed: true);

  @override
  Future<OnboardingStatus> completeOnboarding() async =>
      const OnboardingStatus(completed: true);

  @override
  Future<Map<String, dynamic>> fetchProfile() async => {'id': 'profile'};

  @override
  Future<List<Object?>> fetchPillars() async => const [];

  @override
  Future<List<Object?>> fetchGoals() async => const [];
}

class _CompletionFailingController extends OnboardingController {
  @override
  Future<OnboardingState> build() async =>
      OnboardingReady(draft: _stage3Draft(), stage: 2);

  @override
  Future<OnboardingFailure?> complete() async =>
      const CompletionFailedFailure(UnknownOnboardingFailure());
}

OnboardingDraft _stage3Draft() {
  final fight = OnboardingBossFight(
    id: newUuid(),
    pillar: 'health',
    title: 'Run 100 km',
  );
  return _seededDraft().copyWith(
    stage: 2,
    seasonName: 'Seed Capitalisation Sprint',
    bossFights: [fight],
  );
}

class _StubController extends OnboardingController {
  _StubController(this._initial);

  final OnboardingState _initial;

  @override
  Future<OnboardingState> build() async => _initial;
}

class _PendingController extends OnboardingController {
  @override
  Future<OnboardingState> build() => Completer<OnboardingState>().future;
}

class _ThrowingController extends OnboardingController {
  @override
  Future<OnboardingState> build() async => throw StateError('draft unreadable');
}

Widget _app({
  required Widget home,
  Locale locale = const Locale('en'),
  List<Object> overrides = const [],
}) => ProviderScope(
  overrides: overrides.cast(),
  child: MaterialApp(
    theme: LifeOsTheme.build(Brightness.dark),
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  ),
);

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

OnboardingDraft _seededDraft() => OnboardingDraft(
  started: true,
  antiVision: 'The unlived Tuesday at 41.',
  vision: {
    for (final pillar in onboardingPillars)
      pillar: 'An ordinary Tuesday that honours $pillar',
  },
  statements: const ['I ship verified code before feeds'],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Loading state renders the obsidian shimmer', (tester) async {
    await tester.pumpWidget(
      _app(
        home: const OnboardingScreen(),
        overrides: [
          onboardingControllerProvider.overrideWith(_PendingController.new),
        ],
      ),
    );
    await tester.pump();
    expect(find.byType(LoadingShimmer), findsWidgets);
    expect(find.text("Let's excavate."), findsNothing);
  });

  testWidgets('Error state shows calm copy and a retry (Doc 01 §8-3)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        home: const OnboardingScreen(),
        overrides: [
          onboardingControllerProvider.overrideWith(_ThrowingController.new),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ErrorStateView), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('Empty state introduces the wizard and starts Stage 1', (
    tester,
  ) async {
    final database = LifeOsDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final container = ProviderContainer(
      overrides: [
        onboardingDraftStoreProvider.overrideWith(
          (ref) async => OnboardingDraftStore(
            database,
            () async => 'onboarding.draft.test',
          ),
        ),
        onboardingGatewayProvider.overrideWithValue(_StubGateway()),
        onboardingCompletionStoreProvider.overrideWith(
          (ref) async => OnboardingCompletionStore(
            await SharedPreferences.getInstance(),
            () async => 'test-user',
          ),
        ),
        onboardingCompleteProvider.overrideWith((ref) async => false),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: _app(home: const OnboardingScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Let's excavate."), findsOneWidget);
    await tester.tap(find.text('Begin Stage 1'));
    await tester.pumpAndSettle();
    expect(find.text('Stakes & identity'), findsOneWidget);
  });

  testWidgets('Populated Stage 1 renders all seven pillars', (tester) async {
    await tester.pumpWidget(
      _app(
        home: const OnboardingScreen(),
        overrides: [
          onboardingControllerProvider.overrideWith(
            () => _StubController(
              OnboardingReady(draft: _seededDraft(), stage: 0),
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Stakes & identity'), findsOneWidget);
    expect(find.text('Stage 1 of 3'), findsOneWidget);
    expect(find.text('Step 1 of 3'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 3'), findsOneWidget);
    expect(find.text('Deen'), findsOneWidget);
    expect(find.text('Knowledge & growth'), findsOneWidget);
  });

  testWidgets('Stage 1 validates the visible micro-step before advancing', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        home: const OnboardingScreen(),
        overrides: [
          onboardingControllerProvider.overrideWith(
            () => _StubController(
              OnboardingReady(
                draft: _seededDraft().copyWith(antiVision: ''),
                stage: 0,
              ),
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3'), findsOneWidget);
    expect(find.text('Back'), findsNothing);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('This field is required.'), findsOneWidget);
    expect(find.text('Step 1 of 3'), findsOneWidget);
    expect(find.text('Step 2 of 3'), findsNothing);
  });

  testWidgets('Stage 2 walks four micro-steps and keeps answers on Back', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        home: const OnboardingScreen(),
        overrides: [
          onboardingControllerProvider.overrideWith(
            () => _StubController(
              OnboardingReady(
                draft: _seededDraft().copyWith(
                  sleepHours: '49',
                  jobHours: '45',
                  commuteHours: '5',
                  baselineHours: '21',
                  nonNegotiablesHours: '6',
                  floors: const {
                    'deen': '8.5',
                    'business': '10',
                    'career': '6',
                    'health': '5',
                    'finance': '2',
                    'family': '7',
                    'growth': '3.5',
                  },
                ),
                stage: 1,
              ),
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 4'), findsOneWidget);
    await _tapVisible(tester, find.text('Continue'));
    expect(find.text('Step 2 of 4'), findsOneWidget);
    await _tapVisible(tester, find.text('Back'));
    expect(find.text('Step 1 of 4'), findsOneWidget);
    expect(find.text('49'), findsOneWidget);
    await _tapVisible(tester, find.text('Continue'));
    await _tapVisible(tester, find.text('Continue'));
    expect(find.text('Step 3 of 4'), findsOneWidget);
    await _tapVisible(tester, find.text('Continue'));
    expect(find.text('Step 4 of 4'), findsOneWidget);
    expect(find.text('Save my reality'), findsOneWidget);
  });

  testWidgets('the deficit banner shows the exact hours calmly (AC1)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        home: const Scaffold(
          body: SafeArea(
            child: Padding(
              padding: EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
              child: DeficitBanner(
                failure: OverConstraintFailure(
                  detail: '',
                  requested: '54.5',
                  available: '48',
                  deficit: '6.5',
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Your week is over-constrained.'), findsOneWidget);
    expect(find.textContaining('6.5'), findsOneWidget);
    expect(find.textContaining('54.5'), findsOneWidget);
  });

  testWidgets(
    'an unconfirmed server stamp shows calm completion copy and retries via '
    'the primary CTA (TASK-013 AC2)',
    (tester) async {
      await tester.pumpWidget(
        _app(
          home: const OnboardingScreen(),
          overrides: [
            onboardingControllerProvider.overrideWith(
              _CompletionFailingController.new,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Active season'), findsOneWidget);
      expect(find.text('Step 1 of 3'), findsOneWidget);
      await _tapVisible(tester, find.text('Continue'));
      expect(find.text('Step 2 of 3'), findsOneWidget);
      await _tapVisible(tester, find.text('Continue'));
      expect(find.text('Step 3 of 3'), findsOneWidget);
      await _tapVisible(tester, find.text('Enter my season'));
      expect(
        find.text(
          "Your season is saved, but we couldn't confirm completion. "
          'Try again to finish.',
        ),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Enter my season'), findsNothing);
    },
  );

  testWidgets('Stage 1 survives Arabic RTL without overflow', (tester) async {
    await tester.pumpWidget(
      _app(
        locale: const Locale('ar'),
        home: const OnboardingScreen(),
        overrides: [
          onboardingControllerProvider.overrideWith(
            () => _StubController(
              OnboardingReady(draft: _seededDraft(), stage: 0),
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('الرهان والهوية'), findsOneWidget);
    expect(find.text('الخطوة 1 من 3'), findsOneWidget);
    expect(find.text('الثلاثاء الذي ترفض أن تعيشه'), findsOneWidget);
    await _tapVisible(tester, find.text('متابعة'));
    expect(find.text('الخطوة 2 من 3'), findsOneWidget);
    expect(find.text('الدين'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
