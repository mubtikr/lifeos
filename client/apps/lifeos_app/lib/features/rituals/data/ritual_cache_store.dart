/// Draft + anchor caching for the Morning and Evening rituals (TASK-103B, D7).
///
/// Drafts are written on every change and cleared only after a confirmed sync,
/// so a pause, a failure, or a backgrounded app never loses the user's words
/// (Doc 01 §8-3 Offline/Cached: Drift is the source of truth while offline).
library;

import 'dart:convert';

import 'package:lifeos_app/features/rituals/domain/ritual_slots.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/today/domain/highlight.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ritual_cache_store.g.dart';

/// The Morning ritual's resumable draft.
class MorningDraft {
  /// Creates a draft.
  const MorningDraft({
    this.title = '',
    this.category = HighlightCategory.satisfaction,
    this.slot,
    this.idempotencyKey,
  });

  /// The Highlight title typed so far.
  final String title;

  /// The chosen motivational primitive.
  final HighlightCategory category;

  /// The chosen 60–90 minute window.
  final RitualSlot? slot;

  /// The deduplication key minted for the first lock attempt.
  final String? idempotencyKey;

  /// JSON form persisted in the encrypted cache.
  Map<String, Object?> toJson() => {
    'title': title,
    'category': category.wire,
    'slot_start': slot?.start.toIso8601String(),
    'slot_end': slot?.end.toIso8601String(),
    'idempotency_key': idempotencyKey,
  };

  /// Parses a cached draft, or returns null on malformed data.
  static MorningDraft? tryParse(Object? raw) {
    if (raw is! String || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return null;
      final start = DateTime.tryParse(map['slot_start'] as String? ?? '');
      final end = DateTime.tryParse(map['slot_end'] as String? ?? '');
      return MorningDraft(
        title: map['title'] as String? ?? '',
        category: HighlightCategory.fromWire(map['category'] as String?),
        slot: start == null || end == null
            ? null
            : RitualSlot(start: start, end: end),
        idempotencyKey: map['idempotency_key'] as String?,
      );
    } on FormatException {
      return null;
    }
  }
}

/// The Evening ritual's resumable draft.
class EveningDraft {
  /// Creates a draft.
  const EveningDraft({
    this.outcomeWire,
    this.blockerWire,
    this.energy = 3,
    this.focus = 3,
    this.sentence = '',
    this.idempotencyKey,
    this.photoFailed = false,
  });

  /// The chosen outcome (`yes`, `partial`, `no`), if answered.
  final String? outcomeWire;

  /// The chosen blocker tag wire value, if any.
  final String? blockerWire;

  /// Energy rating, 1–5.
  final int energy;

  /// Focus rating, 1–5.
  final int focus;

  /// The memory sentence.
  final String sentence;

  /// The deduplication key minted for the first sync attempt.
  final String? idempotencyKey;

  /// True when the photo upload failed and the anchor continues without it.
  final bool photoFailed;

  /// JSON form persisted in the encrypted cache.
  Map<String, Object?> toJson() => {
    'outcome': outcomeWire,
    'blocker': blockerWire,
    'energy': energy,
    'focus': focus,
    'sentence': sentence,
    'idempotency_key': idempotencyKey,
    'photo_failed': photoFailed,
  };

  /// Parses a cached draft, or returns null on malformed data.
  static EveningDraft? tryParse(Object? raw) {
    if (raw is! String || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return null;
      return EveningDraft(
        outcomeWire: map['outcome'] as String?,
        blockerWire: map['blocker'] as String?,
        energy: (map['energy'] as num?)?.toInt().clamp(1, 5) ?? 3,
        focus: (map['focus'] as num?)?.toInt().clamp(1, 5) ?? 3,
        sentence: map['sentence'] as String? ?? '',
        idempotencyKey: map['idempotency_key'] as String?,
        photoFailed: map['photo_failed'] as bool? ?? false,
      );
    } on FormatException {
      return null;
    }
  }
}

/// Typed reads/writes for the ritual drafts.
class RitualCacheStore {
  /// Creates the store over the scoped cache.
  const RitualCacheStore(this._cache);

  final ScopedCacheStore _cache;

  /// Reads the Morning draft for [day].
  Future<MorningDraft?> readMorning(DateTime day) async =>
      MorningDraft.tryParse(
        await _cache.read('ritual.morning.${dayString(day)}'),
      );

  /// Upserts the Morning draft for [day].
  Future<void> writeMorning(DateTime day, MorningDraft draft) => _cache.write(
    'ritual.morning.${dayString(day)}',
    jsonEncode(draft.toJson()),
  );

  /// Clears the Morning draft after a confirmed lock.
  Future<void> clearMorning(DateTime day) =>
      _cache.clear('ritual.morning.${dayString(day)}');

  /// Reads the Evening draft for [day].
  Future<EveningDraft?> readEvening(DateTime day) async =>
      EveningDraft.tryParse(
        await _cache.read('ritual.evening.${dayString(day)}'),
      );

  /// Upserts the Evening draft for [day].
  Future<void> writeEvening(DateTime day, EveningDraft draft) => _cache.write(
    'ritual.evening.${dayString(day)}',
    jsonEncode(draft.toJson()),
  );

  /// Clears the Evening draft after a confirmed sync.
  Future<void> clearEvening(DateTime day) =>
      _cache.clear('ritual.evening.${dayString(day)}');
}

/// The typed store bound to the signed-in account.
@Riverpod(keepAlive: true)
Future<RitualCacheStore> ritualCacheStore(Ref ref) async =>
    RitualCacheStore(await ref.watch(scopedCacheStoreProvider.future));
