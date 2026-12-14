/// Pending triage rows for the collapsible banner (TASK-103B, D8).
library;

import 'package:lifeos_app/features/today/data/today_cache_store.dart';
import 'package:lifeos_app/features/today/domain/today_items.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'pending_triage_controller.g.dart';

/// Reads the rows the finance/connector modules publish into the cache.
///
/// Until those modules land the list is genuinely empty and the banner stays
/// hidden — no placeholder rows are ever invented (Doc 07 §5-6).
@Riverpod(keepAlive: true)
class PendingTriage extends _$PendingTriage {
  @override
  Future<List<TriageItem>> build() async {
    final store = await ref.watch(todayCacheStoreProvider.future);
    return store.readTriage();
  }

  /// Re-reads the cache (after a module publishes a new queue).
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final store = await ref.read(todayCacheStoreProvider.future);
      return store.readTriage();
    });
  }
}
