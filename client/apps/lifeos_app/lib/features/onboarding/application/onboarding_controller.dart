import 'dart:async';
import 'dart:convert';

import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_draft.dart';
import 'package:lifeos_app/features/onboarding/data/identity_answers_cache.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_draft_store.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_gateway.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'onboarding_controller.g.dart';

/// The user id (`sub`) inside an Ed25519 access JWT, or null when unparseable.
String? userIdFromAccessToken(String accessToken) {
  final parts = accessToken.split('.');
  if (parts.length != 3) return null;
  try {
    final payload = utf8.decode(
      base64Url.decode(base64Url.normalize(parts[1])),
    );
    final decoded = jsonDecode(payload);
    if (decoded is! Map<String, dynamic>) return null;
    return decoded['sub'] as String?;
  } on Object {
    return null;
  }
}

/// Offline cache of the server's onboarding completion flag (TASK-013).
///
/// The server (`/api/v1/identity/onboarding-status`) is the source of truth;
/// this per-user flag only backs the router gate when the status request
/// cannot be reached. Scoped per user id so a second account on the same
/// device is not handed a stale completed flag (plan decision D12).
class OnboardingCompletionStore {
  /// Creates the store.
  ///
  /// The user-id resolver is invoked on every operation so the completed flag
  /// always belongs to the account signed in at that moment.
  OnboardingCompletionStore(this._preferences, this._userIdResolver);

  final SharedPreferences _preferences;
  final Future<String?> Function() _userIdResolver;

  Future<String> _key() async =>
      'onboarding.complete.${await _userIdResolver() ?? 'anonymous'}';

  /// True once the wizard has completed for the current user.
  Future<bool> isComplete() async =>
      _preferences.getBool(await _key()) ?? false;

  /// Marks the wizard complete (idempotent).
  Future<void> markComplete() async => _preferences.setBool(await _key(), true);

  /// Clears the cached flag after the server reported the account incomplete
  /// (idempotent).
  Future<void> markIncomplete() async =>
      _preferences.setBool(await _key(), false);
}

/// The completion store bound to the signed-in session.
@Riverpod(keepAlive: true)
Future<OnboardingCompletionStore> onboardingCompletionStore(Ref ref) async {
  final session = ref.watch(authSessionProvider);
  final preferences = await SharedPreferences.getInstance();
  return OnboardingCompletionStore(preferences, () async {
    final tokens = await session.read();
    return tokens == null ? null : userIdFromAccessToken(tokens.accessToken);
  });
}

/// Whether the signed-in user has completed onboarding (router gate).
///
/// The server is the source of truth (TASK-013): a reinstall or a new device
/// signs in with a clean local cache and the account's own completion state
/// decides the landing route, and a second account never inherits a stale
/// flag. The local flag is written through on every successful read and is
/// only the offline fallback when the status request cannot be reached (AC5).
///
/// Watches the session state so it rebuilds after sign-in: the provider is
/// first read before authentication, when the completion key's user id is not
/// known yet.
@Riverpod(keepAlive: true)
Future<bool> onboardingComplete(Ref ref) async {
  final signedIn = ref.watch(authControllerProvider).value?.isSignedIn ?? false;
  if (!signedIn) return false;
  final session = ref.watch(authSessionProvider);
  final tokens = await session.read();
  // A signed-in shell without a readable token pair (a storage failure, or a
  // test double) must never be forced through onboarding again.
  if (tokens == null) return true;
  final preferences = await SharedPreferences.getInstance();
  final store = OnboardingCompletionStore(
    preferences,
    () async => userIdFromAccessToken(tokens.accessToken),
  );
  final gateway = ref.read(onboardingGatewayProvider);
  try {
    final status = await gateway.fetchOnboardingStatus();
    if (!status.completed) {
      await store.markIncomplete();
      return false;
    }
    await store.markComplete();
    // AC1: the saved onboarding answers hydrate from the backend so a
    // reinstalled device has the account's data. It runs off the gate path so
    // extra round trips never hold the landing screen; a transient failure
    // keeps the cached answers (AC5).
    final cache = await ref.read(identityAnswersCacheProvider.future);
    unawaited(refreshIdentityAnswers(gateway, cache));
    return true;
  } on Object {
    // Transient network/server failure: the cached flag decides, so a
    // completed device lands on Today and never replays the wizard (AC5),
    // while an incomplete account resumes its draft on the wizard (AC6).
    return store.isComplete();
  }
}

/// The per-user draft store over the encrypted Drift cache.
@Riverpod(keepAlive: true)
Future<OnboardingDraftStore> onboardingDraftStore(Ref ref) async {
  final database = await ref.watch(lifeOsDatabaseProvider.future);
  final session = ref.watch(authSessionProvider);
  return OnboardingDraftStore(database, () async {
    final tokens = await session.read();
    return onboardingDraftKey(
      tokens == null ? null : userIdFromAccessToken(tokens.accessToken),
    );
  });
}

/// The authenticated identity gateway.
@Riverpod(keepAlive: true)
OnboardingGateway onboardingGateway(Ref ref) =>
    OnboardingGateway(ref.watch(dioProvider));

/// The wizard's view state.
sealed class OnboardingState {
  const OnboardingState();
}

/// The wizard is editable at [stage] with [draft] answers.
final class OnboardingReady extends OnboardingState {
  /// Creates the ready state.
  const OnboardingReady({required this.draft, required this.stage});

  /// The current answers.
  final OnboardingDraft draft;

  /// The current stage (0–2).
  final int stage;
}

/// A stage submission is in flight.
final class OnboardingSubmitting extends OnboardingState {
  /// Creates the submitting state.
  const OnboardingSubmitting({required this.draft, required this.stage});

  /// The answers being submitted.
  final OnboardingDraft draft;

  /// The stage being submitted (0–2).
  final int stage;
}

/// The wizard finished; the router leaves `/onboarding`.
final class OnboardingCompleted extends OnboardingState {
  /// Creates the completed state.
  const OnboardingCompleted();
}

/// Drives the three-stage wizard: draft autosave (AC2), Stage 2 submission
/// with the Over-Constraint 422 (AC1) and the idempotent completion sync.
@Riverpod(keepAlive: true)
class OnboardingController extends _$OnboardingController {
  Future<void> _pendingWrite = Future<void>.value();

  @override
  Future<OnboardingState> build() async {
    final store = await ref.watch(onboardingDraftStoreProvider.future);
    final draft = await store.read() ?? OnboardingDraft.empty();
    return OnboardingReady(draft: draft, stage: draft.stage.clamp(0, 2));
  }

  OnboardingReady? get _ready {
    final current = state.value;
    return current is OnboardingReady ? current : null;
  }

  Future<OnboardingDraftStore> get _store =>
      ref.read(onboardingDraftStoreProvider.future);

  /// Marks the wizard started (Empty → Stage 1).
  Future<void> start() => patch((draft) => draft.copyWith(started: true));

  /// Mutates the draft and autosaves it to Drift (AC2).
  Future<void> patch(OnboardingDraft Function(OnboardingDraft) mutate) async {
    final ready = _ready;
    if (ready == null) return;
    final next = mutate(ready.draft);
    state = AsyncData(OnboardingReady(draft: next, stage: next.stage));
    final store = await _store;
    // Writes are serialized so a completion clear can never be overtaken by a
    // keystroke autosave that started a moment earlier.
    _pendingWrite = _pendingWrite.then((_) => store.write(next));
    await _pendingWrite;
  }

  /// Moves to [stage] and persists the position.
  Future<void> goToStage(int stage) =>
      patch((draft) => draft.copyWith(stage: stage.clamp(0, 2)));

  /// Validates and submits Stage 1. Stage 1 is validated locally (the
  /// backend enforces the same rules); the draft is already autosaved.
  Future<bool> submitStage1() async {
    final ready = _ready;
    if (ready == null || !ready.draft.stage1Complete) return false;
    await goToStage(1);
    return true;
  }

  /// Submits Stage 2: the reality audit (profile) then the pillar floors.
  ///
  /// An over-constrained week comes back as a 422 `over_constraint`
  /// (AC1) and leaves the draft untouched so the user can adjust a floor.
  Future<OnboardingFailure?> submitStage2() async {
    final ready = _ready;
    if (ready == null) return const UnknownOnboardingFailure();
    state = AsyncData(OnboardingSubmitting(draft: ready.draft, stage: 1));
    try {
      final gateway = ref.read(onboardingGatewayProvider);
      await gateway.putProfile(profileBody(ready.draft, withSeason: false));
      await gateway.putPillars(floorBody(ready.draft));
      final advanced = ready.draft.copyWith(stage: 2);
      state = AsyncData(OnboardingReady(draft: advanced, stage: 2));
      final store = await _store;
      await _pendingWrite;
      await store.write(advanced);
      return null;
    } on Object catch (error) {
      state = AsyncData(OnboardingReady(draft: ready.draft, stage: 1));
      return mapOnboardingFailure(error);
    }
  }

  /// Completes Stage 3: names the season, replaces the goal tree (idempotent),
  /// stamps completion server-side (TASK-013 AC2), caches the flag locally and
  /// clears the draft.
  Future<OnboardingFailure?> complete() async {
    final ready = _ready;
    if (ready == null) return const UnknownOnboardingFailure();
    state = AsyncData(OnboardingSubmitting(draft: ready.draft, stage: 2));
    try {
      final gateway = ref.read(onboardingGatewayProvider);
      await gateway.putProfile(profileBody(ready.draft, withSeason: true));
      await gateway.putGoals(
        bossFights: bossFightBody(ready.draft),
        dailyLevers: dailyLeverBody(ready.draft),
      );
      try {
        // The wizard is only complete once the server stamps it (AC2); the
        // draft stays on this device so a retry re-runs the idempotent call.
        await gateway.completeOnboarding();
      } on Object catch (error) {
        state = AsyncData(OnboardingReady(draft: ready.draft, stage: 2));
        return CompletionFailedFailure(mapOnboardingFailure(error));
      }
      final completion = await ref.read(
        onboardingCompletionStoreProvider.future,
      );
      await completion.markComplete();
      await (await _store).clear();
      state = const AsyncData(OnboardingCompleted());
      ref.invalidate(onboardingCompleteProvider);
      return null;
    } on Object catch (error) {
      state = AsyncData(OnboardingReady(draft: ready.draft, stage: 2));
      return mapOnboardingFailure(error);
    }
  }
}
