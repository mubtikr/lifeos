/// The 60-second Evening Shutdown & Memory Anchor (TASK-103B, D11;
/// Doc 01 §5-20, Doc 02 §2.2).
///
/// Outcomes the Highlight (PATCH with optimistic version), rates Energy and
/// Focus 1–5, and captures the one distinguishable sentence plus an optional
/// photo. Every write is idempotent, drafts survive a failure, and a 409 adopts
/// the server's latest row before retrying.
library;

import 'dart:typed_data';

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/rituals/data/ritual_cache_store.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway_provider.dart';
import 'package:lifeos_app/features/today/data/today_cache_store.dart';
import 'package:lifeos_app/features/today/domain/highlight.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'evening_ritual_controller.g.dart';

/// The ritual's four calm steps (outcome, feelings, memory, review).
enum EveningStep {
  /// Did today's Highlight happen?
  outcome,

  /// Energy & Focus sliders.
  feelings,

  /// The memory sentence + optional photo.
  memory,

  /// Confirm and close the day.
  review,
}

/// Did the Highlight happen?
enum HighlightOutcome {
  /// Fully done.
  yes,

  /// Partly done (completed, with a blocker tag).
  partial,

  /// Not done (stays locked, with a blocker tag).
  no,
}

/// Where the ritual currently stands.
enum EveningStatus {
  /// The user is filling the steps.
  editing,

  /// Writes are in flight.
  submitting,

  /// Everything synced; the day is closed.
  done,

  /// Saved locally and waiting for the network.
  offline,

  /// Another device wrote first; the latest row was adopted.
  conflict,

  /// The server refused the write.
  error,
}

const _notSet = Object();

/// The ritual's immutable state.
class EveningRitualState {
  /// Creates the state.
  const EveningRitualState({
    this.status = EveningStatus.editing,
    this.step = EveningStep.outcome,
    this.outcome,
    this.blocker,
    this.energy = 3,
    this.focus = 3,
    this.sentence = '',
    this.photoBytes,
    this.photoContentType,
    this.photoFailed = false,
    this.idempotencyKey,
    this.latest,
  });

  /// Current status.
  final EveningStatus status;

  /// Current step.
  final EveningStep step;

  /// The chosen outcome, when answered.
  final HighlightOutcome? outcome;

  /// The one-tap blocker tag, when the Highlight did not fully happen.
  final BlockerTag? blocker;

  /// Energy rating, 1–5.
  final int energy;

  /// Focus rating, 1–5.
  final int focus;

  /// The memory sentence.
  final String sentence;

  /// Picked photo bytes awaiting upload.
  final Uint8List? photoBytes;

  /// Mime type of [photoBytes].
  final String? photoContentType;

  /// True when the upload failed and the anchor continued without a photo.
  final bool photoFailed;

  /// Deduplication key for the write attempts.
  final String? idempotencyKey;

  /// The latest server Highlight adopted after a version conflict.
  final HighlightDto? latest;

  /// True when the final step may submit.
  bool get canSubmit => sentence.trim().isNotEmpty;

  /// Returns a copy with the given changes; nullable fields clear when
  /// [clearBlocker] is set (a single `null` argument cannot be distinguished
  /// from "leave unchanged").
  EveningRitualState copyWith({
    EveningStatus? status,
    EveningStep? step,
    HighlightOutcome? outcome,
    Object? blocker = _notSet,
    bool clearBlocker = false,
    int? energy,
    int? focus,
    String? sentence,
    Object? photoBytes = _notSet,
    Object? photoContentType = _notSet,
    bool? photoFailed,
    String? idempotencyKey,
    HighlightDto? latest,
  }) => EveningRitualState(
    status: status ?? this.status,
    step: step ?? this.step,
    outcome: outcome ?? this.outcome,
    blocker: clearBlocker
        ? null
        : (identical(blocker, _notSet) ? this.blocker : blocker as BlockerTag?),
    energy: energy ?? this.energy,
    focus: focus ?? this.focus,
    sentence: sentence ?? this.sentence,
    photoBytes: identical(photoBytes, _notSet)
        ? this.photoBytes
        : photoBytes as Uint8List?,
    photoContentType: identical(photoContentType, _notSet)
        ? this.photoContentType
        : photoContentType as String?,
    photoFailed: photoFailed ?? this.photoFailed,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    latest: latest ?? this.latest,
  );
}

/// The Evening Shutdown controller.
@Riverpod(keepAlive: true)
class EveningRitual extends _$EveningRitual {
  @override
  Future<EveningRitualState> build() async {
    final store = await ref.watch(ritualCacheStoreProvider.future);
    final draft = await store.readEvening(DateTime.now());
    if (draft == null) return const EveningRitualState();
    return EveningRitualState(
      energy: draft.energy,
      focus: draft.focus,
      sentence: draft.sentence,
      blocker: BlockerTag.fromWire(draft.blockerWire),
      photoFailed: draft.photoFailed,
      idempotencyKey: draft.idempotencyKey,
      outcome: switch (draft.outcomeWire) {
        'yes' => HighlightOutcome.yes,
        'partial' => HighlightOutcome.partial,
        'no' => HighlightOutcome.no,
        _ => null,
      },
    );
  }

  EveningRitualState? get _value => state.value;

  Future<RitualCacheStore> get _store =>
      ref.read(ritualCacheStoreProvider.future);

  /// Records the outcome (and clears a stale blocker when it fully happened).
  Future<void> chooseOutcome(HighlightOutcome outcome) async {
    final current = _value;
    if (current == null) return;
    final next = outcome == HighlightOutcome.yes && current.blocker != null
        ? current.copyWith(outcome: outcome, clearBlocker: true)
        : current.copyWith(outcome: outcome);
    state = AsyncData(next);
    await _persist(next);
  }

  /// Records (or clears) the blocker tag.
  Future<void> setBlocker(BlockerTag? blocker) async {
    final current = _value;
    if (current == null) return;
    final next = blocker == null
        ? current.copyWith(clearBlocker: true)
        : current.copyWith(blocker: blocker);
    state = AsyncData(next);
    await _persist(next);
  }

  /// Moves to [step] when the current one is answered.
  void goTo(EveningStep step) {
    final current = _value;
    if (current == null) return;
    state = AsyncData(current.copyWith(step: step));
  }

  /// Sets the Energy rating (1–5).
  Future<void> setEnergy(int value) async {
    final current = _value;
    if (current == null) return;
    final next = current.copyWith(energy: value.clamp(1, 5));
    state = AsyncData(next);
    await _persist(next);
  }

  /// Sets the Focus rating (1–5).
  Future<void> setFocus(int value) async {
    final current = _value;
    if (current == null) return;
    final next = current.copyWith(focus: value.clamp(1, 5));
    state = AsyncData(next);
    await _persist(next);
  }

  /// Updates the memory sentence.
  Future<void> setSentence(String value) async {
    final current = _value;
    if (current == null) return;
    final next = current.copyWith(sentence: value);
    state = AsyncData(next);
    await _persist(next);
  }

  /// Attaches the picked photo bytes.
  Future<void> attachPhoto(Uint8List bytes, String contentType) async {
    final current = _value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        photoBytes: bytes,
        photoContentType: contentType,
        photoFailed: false,
      ),
    );
  }

  /// Drops the picked photo.
  void removePhoto() {
    final current = _value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(photoBytes: null, photoContentType: null),
    );
  }

  /// Closes the day: patch outcome, upload the photo, upsert the anchor.
  Future<void> submit() async {
    final current = _value;
    if (current == null || !current.canSubmit) return;
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final key = current.idempotencyKey ?? newIdempotencyKey();
    final submitting = current.copyWith(
      status: EveningStatus.submitting,
      idempotencyKey: key,
      photoFailed: false,
    );
    state = AsyncData(submitting);
    await _persist(submitting);
    final gateway = ref.read(timeFocusGatewayProvider);
    final todayStore = await ref.read(todayCacheStoreProvider.future);
    final store = await _store;
    try {
      final highlight = await todayStore.readHighlight(day);
      final outcome = current.outcome;
      if (highlight != null && outcome != null) {
        final updated = await gateway.updateHighlight(
          UpdateHighlightRequest(
            date: utcDay(day),
            version: highlight.version,
            title: highlight.title,
            category: highlight.category,
            status: outcome == HighlightOutcome.no ? 'locked' : 'completed',
            blockerTag: current.blocker?.wire,
          ),
          idempotencyKey: key,
        );
        await todayStore.writeHighlight(updated);
      }
      var photoFailed = false;
      String? photoKey;
      final bytes = current.photoBytes;
      if (bytes != null) {
        try {
          final presign = await gateway.presignPhoto(
            byteLength: bytes.length,
            contentType: current.photoContentType ?? 'image/jpeg',
            date: day,
          );
          await gateway.putPhotoBytes(
            presign.uploadUrl,
            bytes,
            current.photoContentType ?? 'image/jpeg',
          );
          photoKey = presign.photoR2Key;
        } on GatewayFailure {
          // The sentence is the anchor; a failed photo never blocks the day.
          photoFailed = true;
        }
      }
      await gateway.upsertAnchor(
        UpsertAnchorRequest(
          date: utcDay(day),
          sentence: current.sentence.trim(),
          energyRating: current.energy,
          focusRating: current.focus,
          photoR2Key: photoKey,
        ),
        idempotencyKey: key,
      );
      await todayStore.writePendingSync(day, pending: false);
      await store.clearEvening(day);
      state = AsyncData(
        submitting.copyWith(
          status: EveningStatus.done,
          step: EveningStep.review,
          photoFailed: photoFailed,
        ),
      );
      ref.invalidate(todayHomeProvider);
    } on GatewayVersionConflict catch (conflict) {
      final latest = conflict.latest;
      if (latest != null) await todayStore.writeHighlight(latest);
      state = AsyncData(
        submitting.copyWith(
          status: EveningStatus.conflict,
          latest: latest,
        ),
      );
      ref.invalidate(todayHomeProvider);
    } on GatewayNetwork {
      await todayStore.writePendingSync(day, pending: true);
      state = AsyncData(submitting.copyWith(status: EveningStatus.offline));
      ref.invalidate(todayHomeProvider);
    } on GatewayFailure {
      state = AsyncData(submitting.copyWith(status: EveningStatus.error));
    }
  }

  Future<void> _persist(EveningRitualState value) async {
    final store = await _store;
    await store.writeEvening(
      DateTime.now(),
      EveningDraft(
        outcomeWire: switch (value.outcome) {
          HighlightOutcome.yes => 'yes',
          HighlightOutcome.partial => 'partial',
          HighlightOutcome.no => 'no',
          null => null,
        },
        blockerWire: value.blocker?.wire,
        energy: value.energy,
        focus: value.focus,
        sentence: value.sentence,
        idempotencyKey: value.idempotencyKey,
        photoFailed: value.photoFailed,
      ),
    );
  }
}
