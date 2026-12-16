import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/onboarding/data/identity_answers_cache.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_gateway.dart';

class _HydrateGateway implements OnboardingGateway {
  bool fail = false;

  @override
  Future<Map<String, dynamic>> fetchProfile() async {
    if (fail) throw _offline('/api/v1/identity/profile');
    return {
      'id': 'profile-1',
      'anti_vision_narrative': 'The unlived Tuesday at 41',
      'active_season_name': 'Seed Capitalisation Sprint',
    };
  }

  @override
  Future<List<Object?>> fetchPillars() async {
    if (fail) throw _offline('/api/v1/identity/pillars');
    return [
      {'pillar_key': 'health', 'weekly_floor_hours': '10'},
    ];
  }

  @override
  Future<List<Object?>> fetchGoals() async {
    if (fail) throw _offline('/api/v1/identity/goals');
    return [
      {'id': 'goal-1', 'title': 'Run 100 km'},
    ];
  }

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

  DioException _offline(String path) => DioException(
    requestOptions: RequestOptions(path: path),
    type: DioExceptionType.connectionError,
  );
}

void main() {
  late LifeOsDatabase database;

  setUp(() => database = LifeOsDatabase(NativeDatabase.memory()));
  tearDown(() => database.close());

  test(
    'hydrated answers persist under the signed-in account key (AC1)',
    () async {
      final gateway = _HydrateGateway();
      final cache = IdentityAnswersCache(database, () async => 'user-a');

      final answers = await refreshIdentityAnswers(gateway, cache);
      expect(answers, isNotNull);
      expect(
        answers!.profile?['anti_vision_narrative'],
        'The unlived Tuesday at 41',
      );
      expect(answers.pillars, hasLength(1));
      expect(answers.goals, hasLength(1));

      final restored = await IdentityAnswersCache(
        database,
        () async => 'user-a',
      ).read();
      expect(restored, isNotNull);
      expect(
        restored!.profile?['active_season_name'],
        'Seed Capitalisation Sprint',
      );
      expect(restored.pillars.single, isA<Map<String, dynamic>>());
      expect(restored.isEmpty, isFalse);
    },
  );

  test(
    'a second account on the same device never sees the first answers (AC3)',
    () async {
      final gateway = _HydrateGateway();
      final cacheA = IdentityAnswersCache(database, () async => 'user-a');
      await refreshIdentityAnswers(gateway, cacheA);

      final cacheB = IdentityAnswersCache(database, () async => 'user-b');
      expect(
        await cacheB.read(),
        isNull,
        reason: "B must not inherit A's answers",
      );
    },
  );

  test(
    'a transient failure keeps the previously hydrated answers (AC5)',
    () async {
      final gateway = _HydrateGateway();
      final cache = IdentityAnswersCache(database, () async => 'user-a');
      await refreshIdentityAnswers(gateway, cache);

      gateway.fail = true;
      final refreshed = await refreshIdentityAnswers(gateway, cache);
      expect(
        refreshed,
        isNull,
        reason: 'best-effort hydration reports no refresh',
      );
      final kept = await cache.read();
      expect(kept, isNotNull);
      expect(kept!.goals, hasLength(1), reason: 'cached answers stay readable');
    },
  );

  test('clear removes the account snapshot', () async {
    final gateway = _HydrateGateway();
    final cache = IdentityAnswersCache(database, () async => 'user-a');
    await refreshIdentityAnswers(gateway, cache);
    await cache.clear();
    expect(await cache.read(), isNull);
  });
}
