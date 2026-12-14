/// The 90-second Morning Highlight Ritual (TASK-103B, D6; Doc 01 §5-16).
///
/// Three calm steps — what, which primitive, which window — then one locked
/// Highlight. The draft autosaves to Drift on every change, and the
/// deduplication key minted for the first attempt is reused by every retry so
/// a replayed lock never creates a second row (TASK-103A idempotency).
library;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/rituals/data/ritual_cache_store.dart';
import 'package:lifeos_app/features/rituals/domain/ritual_slots.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway_provider.dart';
import 'package:lifeos_app/features/today/data/today_cache_store.dart';
import 'package:lifeos_app/features/today/domain/highlight.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'morning_ritual_controller.g.dart';

/// Where the ritual currently stands.
enum MorningRitualStatus {
  /// The user is choosing the Highlight.
  editing,

  /// The lock request is in flight.
  locking,

  /// The Highlight is locked and cached.
  locked,

  /// The lock is saved on this device and waits for the network.
  offline,

  /// The server refused the lock; calm retry copy.
  error,
}

/// The ritual's immutable state.
class MorningRitualState {
  /// Creates the state.
  const MorningRitualState({
    this.status = MorningRitualStatus.editing,
    this.title = '',
    this.category = HighlightCategory.satisfaction,
    this.slot,
    this.idempotencyKey,
  });

  /// Current status.
  final MorningRitualStatus status;

  /// The typed Highlight title.
  final String title;

  /// The chosen motivational primitive.
  final HighlightCategory category;

  /// The chosen 60–90 minute window, when one was picked.
  final RitualSlot? slot;

  /// The deduplication key for the in-flight attempt.
  final String? idempotencyKey;

  /// True when the title clears the one-thing rule.
  bool get canLock => title.trim().isNotEmpty;

  /// Returns a copy with the given changes.
  MorningRitualState copyWith({
    MorningRitualStatus? status,
    String? title,
    HighlightCategory? category,
    RitualSlot? slot,
    String? idempotencyKey,
  }) => MorningRitualState(
    status: status ?? this.status,
    title: title ?? this.title,
    category: category ?? this.category,
    slot: slot ?? this.slot,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
  );
}

/// The Morning Highlight Ritual controller.
@Riverpod(keepAlive: true)
class MorningRitual extends _$MorningRitual {
  @override
  Future<MorningRitualState> build() async {
    final store = await ref.watch(ritualCacheStoreProvider.future);
    final draft = await store.readMorning(DateTime.now());
    if (draft == null) return const MorningRitualState();
    return MorningRitualState(
      title: draft.title,
      category: draft.category,
      slot: draft.slot,
      idempotencyKey: draft.idempotencyKey,
    );
  }

  MorningRitualState? get _value {
    final value = state.value;
    return value is MorningRitualState ? value : null;
  }

  Future<RitualCacheStore> get _store =>
      ref.read(ritualCacheStoreProvider.future);

  /// Updates the Highlight title and persists the draft.
  Future<void> updateTitle(String title) async {
    final current = _value;
    if (current == null) return;
    final next = current.copyWith(title: title);
    state = AsyncData(next);
    final store = await _store;
    await store.writeMorning(
      DateTime.now(),
      MorningDraft(
        title: next.title,
        category: next.category,
        slot: next.slot,
        idempotencyKey: next.idempotencyKey,
      ),
    );
  }

  /// Chooses the motivational primitive and persists the draft.
  Future<void> updateCategory(HighlightCategory category) async {
    final current = _value;
    if (current == null) return;
    final next = current.copyWith(category: category);
    state = AsyncData(next);
    await _persist(next);
  }

  /// Picks the 60–90 minute window and persists the draft.
  Future<void> selectSlot(RitualSlot slot) async {
    final current = _value;
    if (current == null) return;
    final next = current.copyWith(slot: slot);
    state = AsyncData(next);
    await _persist(next);
  }

  /// Locks today's Highlight (idempotent across retries).
  Future<void> lock() async {
    final current = _value;
    if (current == null || !current.canLock) return;
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final key = current.idempotencyKey ?? newIdempotencyKey();
    final locking = current.copyWith(
      status: MorningRitualStatus.locking,
      idempotencyKey: key,
    );
    state = AsyncData(locking);
    await _persist(locking);
    final store = await _store;
    final todayStore = await ref.read(todayCacheStoreProvider.future);
    try {
      final response = await ref
          .read(timeFocusGatewayProvider)
          .lockHighlight(
            LockHighlightRequest(
              title: current.title.trim(),
              category: current.category.wire,
              date: utcDay(day),
              scheduledStart: current.slot?.start,
              scheduledEnd: current.slot?.end,
            ),
            idempotencyKey: key,
          );
      await todayStore.writeHighlight(response.highlight);
      await todayStore.writePendingSync(day, pending: false);
      await store.clearMorning(day);
      state = AsyncData(locking.copyWith(status: MorningRitualStatus.locked));
      ref.invalidate(todayHomeProvider);
    } on GatewayNetwork {
      await todayStore.writePendingSync(day, pending: true);
      state = AsyncData(locking.copyWith(status: MorningRitualStatus.offline));
      ref.invalidate(todayHomeProvider);
    } on GatewayFailure {
      state = AsyncData(locking.copyWith(status: MorningRitualStatus.error));
      ref.invalidate(todayHomeProvider);
    }
  }

  Future<void> _persist(MorningRitualState value) async {
    final store = await _store;
    await store.writeMorning(
      DateTime.now(),
      MorningDraft(
        title: value.title,
        category: value.category,
        slot: value.slot,
        idempotencyKey: value.idempotencyKey,
      ),
    );
  }
}
