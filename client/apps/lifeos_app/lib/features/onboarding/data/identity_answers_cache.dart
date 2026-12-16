/// Per-user cache of the saved onboarding answers hydrated from the backend
/// (TASK-013 AC1).
///
/// Answers live on the server (profile, pillar floors, season goals) so a
/// reinstall or a new device can load them. The hydrated snapshot rides the
/// encrypted Drift `CachedPayloads` table under `identity.answers.<userId>`,
/// mirroring `ScopedCacheStore`: no schema migration, and a second account on
/// the same device never sees the first account's answers.
library;

import 'dart:convert';

import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_gateway.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'identity_answers_cache.g.dart';

/// The saved three-stage onboarding answers as one cached payload.
class IdentityAnswers {
  /// Creates the snapshot.
  const IdentityAnswers({
    required this.pillars,
    required this.goals,
    this.profile,
  });

  /// The Stage 1–2 identity profile as served by the backend.
  final Map<String, dynamic>? profile;

  /// The Stage 2 pillar floors as served by the backend.
  final List<Object?> pillars;

  /// The Stage 3 season goals as served by the backend.
  final List<Object?> goals;

  /// True when nothing has been hydrated yet.
  bool get isEmpty => profile == null && pillars.isEmpty && goals.isEmpty;

  /// JSON form persisted in the encrypted cache.
  Map<String, dynamic> toJson() => {
    'profile': profile,
    'pillars': pillars,
    'goals': goals,
  };

  /// Parses a persisted payload; null when the shape is unusable.
  static IdentityAnswers? tryParse(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final profile = raw['profile'];
    return IdentityAnswers(
      profile: profile is Map<String, dynamic> ? profile : null,
      pillars: (raw['pillars'] as List?)?.cast<Object?>() ?? const [],
      goals: (raw['goals'] as List?)?.cast<Object?>() ?? const [],
    );
  }
}

/// JSON payloads keyed by `identity.answers.<userId>`.
class IdentityAnswersCache {
  /// Creates the cache; the user-id resolver runs on every operation so the
  /// scope always follows the account signed in now.
  const IdentityAnswersCache(this._db, this._userIdResolver);

  final LifeOsDatabase _db;
  final Future<String?> Function() _userIdResolver;

  Future<String> _key() async =>
      'identity.answers.${await _userIdResolver() ?? 'anonymous'}';

  /// Reads the cached answers for the current account, or null on a miss.
  Future<IdentityAnswers?> read() async {
    final raw = await _db.readPayload(await _key());
    if (raw == null || raw.isEmpty) return null;
    try {
      return IdentityAnswers.tryParse(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  /// Upserts the hydrated answers for the current account.
  Future<void> write(IdentityAnswers answers) async =>
      _db.writePayload(await _key(), jsonEncode(answers.toJson()));

  /// Clears the cached answers for the current account.
  Future<void> clear() async => _db.writePayload(await _key(), 'null');
}

/// The answers cache bound to the signed-in account.
@Riverpod(keepAlive: true)
Future<IdentityAnswersCache> identityAnswersCache(Ref ref) async {
  final database = await ref.watch(lifeOsDatabaseProvider.future);
  final session = ref.watch(authSessionProvider);
  return IdentityAnswersCache(database, () async {
    final tokens = await session.read();
    return tokens == null ? null : userIdFromAccessToken(tokens.accessToken);
  });
}

/// Fetches the signed-in account's saved onboarding answers from the backend
/// and stores them in the encrypted per-user cache (TASK-013 AC1).
///
/// Best-effort: a transient failure keeps the previously cached answers and
/// never blocks sign-in or the router gate (AC5).
Future<IdentityAnswers?> refreshIdentityAnswers(
  OnboardingGateway gateway,
  IdentityAnswersCache cache,
) async {
  try {
    // The three endpoints are independent: fetch them in parallel so a slow
    // network costs one round trip, not three.
    final results = await Future.wait<Object>([
      gateway.fetchProfile(),
      gateway.fetchPillars(),
      gateway.fetchGoals(),
    ]);
    final answers = IdentityAnswers(
      profile: results[0] as Map<String, dynamic>,
      pillars: results[1] as List<Object?>,
      goals: results[2] as List<Object?>,
    );
    await cache.write(answers);
    return answers;
  } on Object {
    return null;
  }
}
