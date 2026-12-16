import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart'
    hide NetworkFailure;
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_draft.dart';
import 'package:lifeos_app/features/onboarding/data/identity_answers_cache.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_draft_store.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_gateway.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeGateway implements OnboardingGateway {
  final profileCalls = <Map<String, Object?>>[];
  final pillarCalls = <List<Map<String, Object?>>>[];
  final goalCalls = <List<Map<String, Object?>>>[];
  final callOrder = <String>[];
  Exception? profileError;
  Exception? pillarError;
  Exception? goalError;
  Exception? statusError;
  Exception? completeError;
  Exception? hydrateError;
  bool serverCompleted = true;
  int statusCalls = 0;
  int completeCalls = 0;
  Map<String, dynamic> profileResponse = {
    'id': 'profile-1',
    'active_season_name': 'Seed Capitalisation Sprint',
  };
  List<Object?> pillarsResponse = [
    {'pillar_key': 'health', 'weekly_floor_hours': '10'},
  ];
  List<Object?> goalsResponse = [
    {'id': 'goal-1', 'title': 'Run 100 km'},
  ];

  @override
  Future<void> putProfile(Map<String, Object?> body) async {
    if (profileError != null) throw profileError!;
    callOrder.add('profile');
    profileCalls.add(body);
  }

  @override
  Future<void> putPillars(List<Map<String, Object?>> pillars) async {
    if (pillarError != null) throw pillarError!;
    pillarCalls.add(pillars);
  }

  @override
  Future<void> putGoals({
    required List<Map<String, Object?>> bossFights,
    required List<Map<String, Object?>> dailyLevers,
  }) async {
    if (goalError != null) throw goalError!;
    callOrder.add('goals');
    goalCalls.add([...bossFights, ...dailyLevers]);
  }

  @override
  Future<OnboardingStatus> fetchOnboardingStatus() async {
    statusCalls++;
    if (statusError != null) throw statusError!;
    return OnboardingStatus(
      completed: serverCompleted,
      completedAt: serverCompleted ? '2026-12-16T12:00:00Z' : null,
    );
  }

  @override
  Future<OnboardingStatus> completeOnboarding() async {
    completeCalls++;
    callOrder.add('complete');
    if (completeError != null) throw completeError!;
    serverCompleted = true;
    return const OnboardingStatus(
      completed: true,
      completedAt: '2026-12-16T12:00:00Z',
    );
  }

  @override
  Future<Map<String, dynamic>> fetchProfile() async {
    callOrder.add('hydrate');
    if (hydrateError != null) throw hydrateError!;
    return profileResponse;
  }

  @override
  Future<List<Object?>> fetchPillars() async {
    if (hydrateError != null) throw hydrateError!;
    return pillarsResponse;
  }

  @override
  Future<List<Object?>> fetchGoals() async {
    if (hydrateError != null) throw hydrateError!;
    return goalsResponse;
  }
}

class _FakeSession extends AuthSession {
  AuthTokens? tokens;

  @override
  Future<AuthTokens?> read() async => tokens;
}

class _SignedInController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn();
}

String _tokenFor(String sub) {
  String encode(String payload) =>
      base64Url.encode(utf8.encode(payload)).replaceAll('=', '');
  return '${encode('{"alg":"EdDSA"}')}.${encode('{"sub":"$sub"}')}.sig';
}

const _overConstraintDetail =
    'weekly pillar floors of 54.5 hours exceed the audited discretionary '
    'capacity of 48 hours by 6.5 hours';

OnboardingDraft _seededDraft() => OnboardingDraft(
  started: true,
  stage: 1,
  antiVision:
      'The unlived Tuesday at 41: scrolling while the work stays '
      'unshipped.',
  vision: {
    for (final pillar in onboardingPillars)
      pillar: 'An ordinary Tuesday that honours $pillar',
  },
  statements: const [
    'I am an engineer who ships verified code before consuming feeds',
  ],
  sleepHours: '49',
  jobHours: '45',
  commuteHours: '5',
  baselineHours: '21',
  nonNegotiablesHours: '6',
  healthBaseline: 'No chronic conditions',
  fixedJobSchedule: 'Sun–Thu 09:00–18:00',
  nonNegotiables: const ['Fajr in jamaa'],
  floors: const {'health': '10', 'deen': '8.5'},
);

OnboardingDraft _readyToFinish(OnboardingDraft draft) {
  final fight = OnboardingBossFight(
    id: newUuid(),
    pillar: 'health',
    title: 'Run 100 km',
  );
  return draft.copyWith(
    stage: 2,
    seasonName: 'Seed Capitalisation Sprint',
    bossFights: [fight],
    dailyLevers: [
      OnboardingDailyLever(
        id: newUuid(),
        parentId: fight.id,
        title: '10-minute walk after Dhuhr',
      ),
    ],
  );
}

void main() {
  late LifeOsDatabase database;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    database = LifeOsDatabase(NativeDatabase.memory());
  });

  tearDown(() => database.close());

  Future<ProviderContainer> containerWith(_FakeGateway gateway) async {
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        onboardingDraftStoreProvider.overrideWith(
          (ref) async => OnboardingDraftStore(
            database,
            () async => 'onboarding.draft.test',
          ),
        ),
        onboardingGatewayProvider.overrideWithValue(gateway),
        onboardingCompletionStoreProvider.overrideWith(
          (ref) async =>
              OnboardingCompletionStore(preferences, () async => 'test-user'),
        ),
        onboardingCompleteProvider.overrideWith((ref) async => false),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  /// A container wired like a real signed-in app launch so the router gate
  /// provider (`onboardingCompleteProvider`) runs its real server-first body.
  Future<ProviderContainer> gateContainer(
    _FakeGateway gateway, {
    required String userSub,
  }) async {
    final session = _FakeSession()
      ..tokens = AuthTokens(
        accessToken: _tokenFor(userSub),
        refreshToken: 'refresh-$userSub',
      );
    final container = ProviderContainer(
      overrides: [
        authSessionProvider.overrideWithValue(session),
        authControllerProvider.overrideWith(_SignedInController.new),
        lifeOsDatabaseProvider.overrideWith((ref) async => database),
        onboardingGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(container.dispose);
    // The app router always resolves the session before reading the gate.
    await container.read(authControllerProvider.future);
    return container;
  }

  test('draft restores after a pause (AC2)', () async {
    final gateway = _FakeGateway();
    final first = await containerWith(gateway);
    await first.read(onboardingControllerProvider.future);
    final controller = first.read(onboardingControllerProvider.notifier);
    await controller.patch((draft) => _seededDraft());

    // A fresh container over the same encrypted store is a fresh app launch.
    final second = await containerWith(gateway);
    final restored = await second.read(onboardingControllerProvider.future);
    expect(restored, isA<OnboardingReady>());
    final ready = restored as OnboardingReady;
    expect(ready.draft.antiVision, contains('unlived Tuesday'));
    expect(ready.draft.floors['health'], '10');
    expect(ready.draft.stage, 1);
    expect(ready.draft.vision.length, 7);
  });

  test('an offline quit keeps the draft (AC2)', () async {
    final gateway = _FakeGateway();
    final container = await containerWith(gateway);
    await container.read(onboardingControllerProvider.future);
    final controller = container.read(onboardingControllerProvider.notifier);
    await controller.patch((draft) => _seededDraft());

    gateway.profileError = DioException(
      requestOptions: RequestOptions(path: '/api/v1/identity/profile'),
      type: DioExceptionType.connectionError,
    );
    final failure = await controller.submitStage2();
    expect(failure, isA<NetworkFailure>());

    final store = await container.read(onboardingDraftStoreProvider.future);
    final persisted = await store.read();
    expect(persisted, isNotNull);
    expect(persisted!.sleepHours, '49');
  });

  test('Stage 2 over-constraint maps the exact deficit (AC1)', () async {
    final gateway = _FakeGateway();
    final container = await containerWith(gateway);
    await container.read(onboardingControllerProvider.future);
    final controller = container.read(onboardingControllerProvider.notifier);
    await controller.patch((draft) => _seededDraft());

    gateway.pillarError = const OnboardingApiException(
      status: 422,
      code: 'over_constraint',
      detail: _overConstraintDetail,
    );
    final failure = await controller.submitStage2();

    expect(failure, isA<OverConstraintFailure>());
    final over = failure! as OverConstraintFailure;
    expect(over.requested, '54.5');
    expect(over.available, '48');
    expect(over.deficit, '6.5');
    expect(gateway.profileCalls, hasLength(1));
    // The draft is untouched so the user can lower a floor.
    final state = container.read(onboardingControllerProvider).value;
    expect(state, isA<OnboardingReady>());
    expect((state! as OnboardingReady).draft.stage, 1);
  });

  test('Stage 2 success advances to Stage 3 and persists', () async {
    final gateway = _FakeGateway();
    final container = await containerWith(gateway);
    await container.read(onboardingControllerProvider.future);
    final controller = container.read(onboardingControllerProvider.notifier);
    await controller.patch((draft) => _seededDraft());

    final failure = await controller.submitStage2();
    expect(failure, isNull);
    expect(gateway.profileCalls.single['active_season_name'], isNull);
    expect(gateway.pillarCalls.single, hasLength(2));

    final store = await container.read(onboardingDraftStoreProvider.future);
    expect((await store.read())!.stage, 2);
  });

  test(
    'completion syncs idempotently and stamps server-side before marking done '
    '(AC2)',
    () async {
      final gateway = _FakeGateway();
      final first = await containerWith(gateway);
      await first.read(onboardingControllerProvider.future);
      final controller = first.read(onboardingControllerProvider.notifier);
      final draft = _readyToFinish(_seededDraft());
      await controller.patch((_) => draft);

      final failure = await controller.complete();
      expect(failure, isNull);
      expect(
        gateway.profileCalls.single['active_season_name'],
        'Seed Capitalisation Sprint',
      );
      expect(gateway.goalCalls.single, hasLength(2));
      expect(
        gateway.callOrder,
        ['profile', 'goals', 'complete'],
        reason: 'the server stamp follows the saved stages (AC2)',
      );
      expect(gateway.completeCalls, 1);

      final store = await first.read(onboardingDraftStoreProvider.future);
      expect(
        await store.read(),
        isNull,
        reason: 'draft cleared after completion',
      );
      expect(
        first.read(onboardingControllerProvider).value,
        isA<OnboardingCompleted>(),
      );
      final completion = await first.read(
        onboardingCompletionStoreProvider.future,
      );
      expect(await completion.isComplete(), isTrue);

      // A retry from the same draft produces byte-identical payloads, which is
      // what makes the server's replace-set sync idempotent.
      final second = await containerWith(gateway);
      await second.read(onboardingControllerProvider.future);
      final retry = second.read(onboardingControllerProvider.notifier);
      await retry.patch((_) => draft);
      expect(await retry.complete(), isNull);
      expect(gateway.profileCalls[1], gateway.profileCalls[0]);
      expect(gateway.goalCalls[1], gateway.goalCalls[0]);
      expect(gateway.completeCalls, 2);
    },
  );

  test(
    'a rejected completion stamp keeps the draft on Stage 3 for a retry (AC2)',
    () async {
      final gateway = _FakeGateway()
        ..completeError = const OnboardingApiException(
          status: 409,
          code: 'onboarding_incomplete',
          detail:
              'onboarding cannot be marked complete yet: '
              'season goals is missing',
        );
      final container = await containerWith(gateway);
      await container.read(onboardingControllerProvider.future);
      final controller = container.read(onboardingControllerProvider.notifier);
      await controller.patch((_) => _readyToFinish(_seededDraft()));

      final failure = await controller.complete();
      expect(failure, isA<CompletionFailedFailure>());
      expect(
        (failure! as CompletionFailedFailure).cause,
        isA<ServerRejectedFailure>(),
      );
      final state = container.read(onboardingControllerProvider).value;
      expect(state, isA<OnboardingReady>());
      expect((state! as OnboardingReady).stage, 2);
      final store = await container.read(onboardingDraftStoreProvider.future);
      expect(
        (await store.read())?.stage,
        2,
        reason: 'the draft survives an unconfirmed stamp',
      );
      final completion = await container.read(
        onboardingCompletionStoreProvider.future,
      );
      expect(
        await completion.isComplete(),
        isFalse,
        reason: 'the local flag is never set without the server stamp',
      );

      // The retry re-runs the idempotent completion call and succeeds.
      gateway.completeError = null;
      expect(await controller.complete(), isNull);
      expect(
        await completion.isComplete(),
        isTrue,
      );
      expect(
        container.read(onboardingControllerProvider).value,
        isA<OnboardingCompleted>(),
      );
    },
  );

  test(
    'the router gate takes completion from the server and hydrates answers '
    '(AC1)',
    () async {
      final gateway = _FakeGateway()..serverCompleted = true;
      final container = await gateContainer(gateway, userSub: 'user-b');

      expect(await container.read(onboardingCompleteProvider.future), isTrue);
      final preferences = await SharedPreferences.getInstance();
      expect(
        preferences.getBool('onboarding.complete.user-b'),
        isTrue,
        reason: 'the local flag is a cache of the server truth',
      );
      final cache = await container.read(identityAnswersCacheProvider.future);
      // Hydration is off the gate path; wait for it to land in the cache.
      IdentityAnswers? answers;
      for (var i = 0; i < 100 && answers == null; i++) {
        answers = await cache.read();
        if (answers == null) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      }
      expect(answers, isNotNull);
      expect(
        answers!.profile?['active_season_name'],
        'Seed Capitalisation Sprint',
      );
      expect(answers.pillars, hasLength(1));
      expect(answers.goals, hasLength(1));
      expect(gateway.callOrder, contains('hydrate'));
    },
  );

  test(
    'server truth clears a stale cached flag for an account that has not '
    'onboarded (AC3)',
    () async {
      final gateway = _FakeGateway()..serverCompleted = false;
      final container = await gateContainer(gateway, userSub: 'user-b');
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('onboarding.complete.user-b', true);

      expect(await container.read(onboardingCompleteProvider.future), isFalse);
      expect(
        preferences.getBool('onboarding.complete.user-b'),
        isFalse,
        reason: 'a stale cached flag never leaks across accounts',
      );
      final cache = await container.read(identityAnswersCacheProvider.future);
      expect(await cache.read(), isNull);
    },
  );

  test(
    'a cached-complete account with an unreachable server never replays '
    'onboarding (AC5)',
    () async {
      final gateway = _FakeGateway()
        ..statusError = DioException(
          requestOptions: RequestOptions(
            path: '/api/v1/identity/onboarding-status',
          ),
          type: DioExceptionType.connectionError,
        );
      final container = await gateContainer(gateway, userSub: 'user-a');
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('onboarding.complete.user-a', true);

      expect(
        await container.read(onboardingCompleteProvider.future),
        isTrue,
        reason: 'calm fallback to the cached completed state',
      );
      expect(gateway.statusCalls, 1);
    },
  );

  test(
    'an unreachable server keeps an incomplete account on the wizard with '
    'its draft (AC6)',
    () async {
      final gateway = _FakeGateway()
        ..statusError = DioException(
          requestOptions: RequestOptions(
            path: '/api/v1/identity/onboarding-status',
          ),
          type: DioExceptionType.connectionError,
        );
      final container = await gateContainer(gateway, userSub: 'user-c');

      expect(await container.read(onboardingCompleteProvider.future), isFalse);
    },
  );

  test('Stage 1 cannot advance until every pillar is filled', () async {
    final gateway = _FakeGateway();
    final container = await containerWith(gateway);
    await container.read(onboardingControllerProvider.future);
    final controller = container.read(onboardingControllerProvider.notifier);
    expect(await controller.submitStage1(), isFalse);
    await controller.patch(
      (draft) => draft.copyWith(
        antiVision: 'The unlived Tuesday',
        vision: {
          for (final pillar in onboardingPillars)
            pillar: 'An ordinary Tuesday that honours $pillar',
        },
        statements: const ['I ship verified code before feeds'],
      ),
    );
    expect(await controller.submitStage1(), isTrue);
  });

  test('draft keys are scoped per user', () {
    expect(onboardingDraftKey('user-a'), 'onboarding.draft.user-a');
    expect(onboardingDraftKey(null), 'onboarding.draft.anonymous');
  });

  test('access-token sub is read for per-user scoping', () {
    String encode(String payload) =>
        base64Url.encode(utf8.encode(payload)).replaceAll('=', '');
    final token =
        '${encode('{"alg":"EdDSA"}')}.'
        '${encode('{"sub":"11111111-1111-1111-1111-111111111111"}')}.sig';
    expect(
      userIdFromAccessToken(token),
      '11111111-1111-1111-1111-111111111111',
    );
    expect(userIdFromAccessToken('not-a-jwt'), isNull);
  });

  test('the draft and completion keys follow the signed-in user', () async {
    final session = _FakeSession()
      ..tokens = AuthTokens(
        accessToken: _tokenFor('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
        refreshToken: 'refresh-a',
      );
    final container = ProviderContainer(
      overrides: [
        authSessionProvider.overrideWithValue(session),
        authControllerProvider.overrideWith(_SignedInController.new),
        lifeOsDatabaseProvider.overrideWith((ref) async => database),
      ],
    );
    addTearDown(container.dispose);

    final storeA = await container.read(onboardingDraftStoreProvider.future);
    await storeA.write(_seededDraft());
    final completionA = await container.read(
      onboardingCompletionStoreProvider.future,
    );
    await completionA.markComplete();
    expect(await completionA.isComplete(), isTrue);

    // Sign out and sign in as another user on the same device.
    session.tokens = AuthTokens(
      accessToken: _tokenFor('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'),
      refreshToken: 'refresh-b',
    );
    container
      ..invalidate(onboardingDraftStoreProvider)
      ..invalidate(onboardingCompletionStoreProvider);

    final storeB = await container.read(onboardingDraftStoreProvider.future);
    expect(await storeB.read(), isNull, reason: "B must not inherit A's draft");
    final completionB = await container.read(
      onboardingCompletionStoreProvider.future,
    );
    expect(
      await completionB.isComplete(),
      isFalse,
      reason: "B must not inherit A's completed flag",
    );
  });
}
