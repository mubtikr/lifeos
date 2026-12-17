/// Today Home's typed cache (TASK-103B, D5/D7).
///
/// There is no server `GET` for today's Highlight (TASK-103A ships POST/PATCH
/// only), so the lock response is the write-through source and this store is
/// the read source — offline-first by construction.
library;

import 'dart:convert';

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/today/domain/supervisor_models.dart';
import 'package:lifeos_app/features/today/domain/today_items.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'today_cache_store.g.dart';

/// Typed reads/writes over the scoped cache for Today Home.
class TodayCacheStore {
  /// Creates the store over the scoped cache.
  const TodayCacheStore(this._cache);

  final ScopedCacheStore _cache;

  /// Today's cached Highlight, or null when the day is not planned yet.
  Future<HighlightDto?> readHighlight(DateTime day) async {
    final raw = await _cache.read('today.highlight.${dayString(day)}');
    if (raw == null || raw.isEmpty) return null;
    try {
      return HighlightDto.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  /// Caches the Highlight returned by the lock/update endpoints.
  Future<void> writeHighlight(HighlightDto highlight) => _cache.write(
    'today.highlight.${dayString(highlight.date.toLocal())}',
    jsonEncode(highlight.toJson()),
  );

  /// Pending triage rows (empty until the finance/connector tasks publish).
  Future<List<TriageItem>> readTriage() async =>
      TriageItem.tryList(await _cache.read('today.triage'));

  /// Caches pending triage rows.
  Future<void> writeTriage(List<TriageItem> items) => _cache.write(
    'today.triage',
    jsonEncode([
      for (final item in items) item.toJson(),
    ]),
  );

  /// The next scheduled blocks (empty until calendar/ClickUp sync lands).
  Future<List<NextUpItem>> readNextUp() async =>
      NextUpItem.tryList(await _cache.read('today.nextup'));

  /// Caches the next scheduled blocks.
  Future<void> writeNextUp(List<NextUpItem> items) => _cache.write(
    'today.nextup',
    jsonEncode([
      for (final item in items) item.toJson(),
    ]),
  );

  /// True when a ritual write for [day] is waiting to reach the server.
  Future<bool> readPendingSync(DateTime day) async =>
      (await _cache.read('today.pendingSync.${dayString(day)}')) == 'true';

  /// Marks (or clears) the unsynced-write flag for [day].
  Future<void> writePendingSync(DateTime day, {required bool pending}) => _cache
      .write('today.pendingSync.${dayString(day)}', pending ? 'true' : '');

  /// Pending Supervisor schedule proposals (TASK-502) for the Offline face.
  Future<List<SupervisorProposalView>> readSupervisorProposals() async =>
      SupervisorProposalView.listFromJsonString(
        await _cache.read('today.supervisor.proposals'),
      );

  /// Caches the last-known pending Supervisor proposals.
  Future<void> writeSupervisorProposals(
    List<SupervisorProposalView> proposals,
  ) => _cache.write(
    'today.supervisor.proposals',
    SupervisorProposalView.listToJsonString(proposals),
  );

  /// Active micro-habit pill labels (empty until the habits module lands).
  Future<List<String>> readPills() async {
    final raw = await _cache.read('today.pills');
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final value in decoded)
          if (value is String && value.isNotEmpty) value,
      ];
    } on FormatException {
      return const [];
    }
  }
}

/// The typed store bound to the signed-in account.
@Riverpod(keepAlive: true)
Future<TodayCacheStore> todayCacheStore(Ref ref) async =>
    TodayCacheStore(await ref.watch(scopedCacheStoreProvider.future));
