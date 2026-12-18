/// Finance Triage queue state (T-P5-06, T-W2-03).
///
/// Pending items are ledger rows with `triage_status = pending_review`; the
/// controller drains queued native review actions first (best effort),
/// persists confirmations through the server-backed repository with an
/// honest offline outbox, and keeps an undo slot for the last confirmation.
library;

import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/data/finance_gateway.dart';
import 'package:lifeos_app/features/finance/data/finance_repository.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/triage_status.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'finance_triage_controller.g.dart';

/// One of the triage sheet's faces.
sealed class FinanceTriageState {
  const FinanceTriageState();
}

/// Card skeleton loading face.
final class FinanceTriageLoading extends FinanceTriageState {
  /// Creates the loading face.
  const FinanceTriageLoading();
}

/// Nothing is waiting for confirmation.
final class FinanceTriageEmpty extends FinanceTriageState {
  /// Creates the empty face.
  const FinanceTriageEmpty();
}

/// The queue could not be loaded.
final class FinanceTriageError extends FinanceTriageState {
  /// Creates the error face.
  const FinanceTriageError();
}

/// The session finished the last queued card — show the finish summary.
final class FinanceTriageCompleted extends FinanceTriageState {
  /// Creates the completed summary face.
  const FinanceTriageCompleted({
    required this.reviewedCount,
    this.reviewedByBucket = const {},
    this.canUndo = false,
  });

  /// How many cards were categorized in this session.
  final int reviewedCount;

  /// Categorized counts per bucket.
  final Map<IntentBucket, int> reviewedByBucket;

  /// True when the last confirmation can still be undone.
  final bool canUndo;
}

/// Shared data fields for the populated and offline faces.
sealed class FinanceTriageData extends FinanceTriageState {
  /// Creates the data face.
  const FinanceTriageData({
    required this.entries,
    this.reviewedCount = 0,
    this.reviewedByBucket = const {},
    this.canUndo = false,
  });

  /// Pending cards in queue order.
  final List<TriageEntry> entries;

  /// Cards categorized so far in this session.
  final int reviewedCount;

  /// Categorized counts per bucket so far.
  final Map<IntentBucket, int> reviewedByBucket;

  /// True when the last confirmation can be undone.
  final bool canUndo;

  /// Returns a copy without the given entry.
  FinanceTriageData withoutEntry(String transactionId);

  /// Returns a copy with replaced entries/session counters.
  FinanceTriageData withSession({
    required List<TriageEntry> entries,
    required int reviewedCount,
    required Map<IntentBucket, int> reviewedByBucket,
    required bool canUndo,
  });
}

/// Pending cards ready to confirm.
final class FinanceTriagePopulated extends FinanceTriageData {
  /// Creates the populated face.
  const FinanceTriagePopulated({
    required super.entries,
    super.reviewedCount = 0,
    super.reviewedByBucket = const {},
    super.canUndo = false,
  });

  @override
  FinanceTriagePopulated withoutEntry(String transactionId) => withSession(
    entries: [
      for (final entry in entries)
        if (entry.transaction.id != transactionId) entry,
    ],
    reviewedCount: reviewedCount,
    reviewedByBucket: reviewedByBucket,
    canUndo: canUndo,
  );

  @override
  FinanceTriagePopulated withSession({
    required List<TriageEntry> entries,
    required int reviewedCount,
    required Map<IntentBucket, int> reviewedByBucket,
    required bool canUndo,
  }) => FinanceTriagePopulated(
    entries: entries,
    reviewedCount: reviewedCount,
    reviewedByBucket: reviewedByBucket,
    canUndo: canUndo,
  );
}

/// Cached triage queue while offline.
final class FinanceTriageOffline extends FinanceTriageData {
  /// Creates the offline face.
  const FinanceTriageOffline({
    required super.entries,
    super.reviewedCount = 0,
    super.reviewedByBucket = const {},
    super.canUndo = false,
  });

  @override
  FinanceTriageOffline withoutEntry(String transactionId) => withSession(
    entries: [
      for (final entry in entries)
        if (entry.transaction.id != transactionId) entry,
    ],
    reviewedCount: reviewedCount,
    reviewedByBucket: reviewedByBucket,
    canUndo: canUndo,
  );

  @override
  FinanceTriageOffline withSession({
    required List<TriageEntry> entries,
    required int reviewedCount,
    required Map<IntentBucket, int> reviewedByBucket,
    required bool canUndo,
  }) => FinanceTriageOffline(
    entries: entries,
    reviewedCount: reviewedCount,
    reviewedByBucket: reviewedByBucket,
    canUndo: canUndo,
  );
}

/// Loads the pending queue and persists confirmations/skips.
@Riverpod(keepAlive: true)
class FinanceTriageController extends _$FinanceTriageController {
  ({TriageEntry entry, IntentBucket bucket, String? note})? _lastConfirm;
  bool _lastOffline = false;

  @override
  Future<FinanceTriageState> build() => _load();

  Future<FinanceTriageState> _load() async {
    final repository = await ref.watch(financeRepositoryProvider.future);
    // Consumer contract from TASK-204A (D10): drain queued Confirm/Edit review
    // actions and forward them to the server (best effort).
    try {
      final drained = await repository.drainPendingShortcutEvents();
      if (drained.isNotEmpty) {
        await repository.forwardShortcutEvents(drained);
      }
    } on Object {
      // No native host on this platform; the ledger queue still loads below.
    }
    try {
      final ledger = await repository.loadLedger();
      final walletLabels = {
        for (final account in ledger.accounts) account.id: account.name,
      };
      final entries = [
        for (final tx in ledger.transactions)
          if (tx.triageStatus == TriageStatus.pendingReview)
            TriageEntry(
              transaction: tx,
              walletLabel: walletLabels[tx.accountId] ?? tx.accountName,
            ),
      ];
      _lastOffline = ledger.offline;
      _lastConfirm = null;
      if (entries.isEmpty) return const FinanceTriageEmpty();
      return ledger.offline
          ? FinanceTriageOffline(entries: entries)
          : FinanceTriagePopulated(entries: entries);
    } on FinanceFailure {
      return const FinanceTriageError();
    }
  }

  /// Re-loads the pending queue.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  FinanceTriageData _dataState({
    required List<TriageEntry> entries,
    required int reviewedCount,
    required Map<IntentBucket, int> reviewedByBucket,
    required bool canUndo,
  }) {
    if (_lastOffline) {
      return FinanceTriageOffline(
        entries: entries,
        reviewedCount: reviewedCount,
        reviewedByBucket: reviewedByBucket,
        canUndo: canUndo,
      );
    }
    return FinanceTriagePopulated(
      entries: entries,
      reviewedCount: reviewedCount,
      reviewedByBucket: reviewedByBucket,
      canUndo: canUndo,
    );
  }

  /// Skips a card without confirming a label; persists the skip server-side
  /// (or queues it locally when offline).
  Future<TriageSync?> skip(String transactionId) async {
    final current = state.value;
    if (current is! FinanceTriageData) return null;
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      final sync = await repository.skipIntent(transactionId);
      ref.invalidate(financeDashboardControllerProvider);
      _lastConfirm = null;
      final remaining = current.withoutEntry(transactionId).entries;
      _lastOffline = sync == TriageSync.queuedOffline || _lastOffline;
      if (remaining.isEmpty) {
        if (current.reviewedCount > 0) {
          state = AsyncData(
            FinanceTriageCompleted(
              reviewedCount: current.reviewedCount,
              reviewedByBucket: current.reviewedByBucket,
            ),
          );
        } else {
          state = const AsyncData(FinanceTriageEmpty());
        }
      } else {
        state = AsyncData(
          _dataState(
            entries: remaining,
            reviewedCount: current.reviewedCount,
            reviewedByBucket: current.reviewedByBucket,
            canUndo: false,
          ),
        );
      }
      return sync;
    } on Object {
      return null;
    }
  }

  /// Confirms the label through the server (or local outbox offline) and
  /// advances the queue. Returns the sync outcome, or null on failure.
  Future<TriageSync?> confirm({
    required String transactionId,
    required IntentBucket bucket,
    String? note,
  }) async {
    final current = state.value;
    if (current is! FinanceTriageData) return null;
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      final sync = await repository.confirmIntent(
        transactionId: transactionId,
        bucket: bucket,
        note: note,
      );
      // The dashboard ledger snapshot must reflect the new label on return.
      ref.invalidate(financeDashboardControllerProvider);
      final entry = () {
        for (final item in current.entries) {
          if (item.transaction.id == transactionId) return item;
        }
        return null;
      }();
      if (entry != null) {
        _lastConfirm = (entry: entry, bucket: bucket, note: note);
      }
      final remaining = current.withoutEntry(transactionId).entries;
      final reviewed = current.reviewedCount + 1;
      final byBucket = Map<IntentBucket, int>.of(current.reviewedByBucket);
      byBucket[bucket] = (byBucket[bucket] ?? 0) + 1;
      _lastOffline = sync == TriageSync.queuedOffline || _lastOffline;
      if (remaining.isEmpty) {
        state = AsyncData(
          FinanceTriageCompleted(
            reviewedCount: reviewed,
            reviewedByBucket: Map.unmodifiable(byBucket),
            canUndo: entry != null,
          ),
        );
      } else {
        state = AsyncData(
          _dataState(
            entries: remaining,
            reviewedCount: reviewed,
            reviewedByBucket: Map.unmodifiable(byBucket),
            canUndo: entry != null,
          ),
        );
      }
      return sync;
    } on Object {
      return null;
    }
  }

  /// Undoes the last confirmation, restoring the card to the queue head.
  Future<bool> undoLastConfirmation() async {
    final last = _lastConfirm;
    if (last == null) return false;
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      await repository.revertConfirmation(last.entry.transaction.id);
      ref.invalidate(financeDashboardControllerProvider);
      _lastConfirm = null;
      final current = state.value;
      final entries = <TriageEntry>[
        last.entry,
        if (current is FinanceTriageData) ...current.entries,
      ];
      final previousReviewed = current is FinanceTriageData
          ? current.reviewedCount
          : (current is FinanceTriageCompleted ? current.reviewedCount : 0);
      final reviewed = previousReviewed > 0 ? previousReviewed - 1 : 0;
      final source = current is FinanceTriageData
          ? current.reviewedByBucket
          : (current is FinanceTriageCompleted
                ? current.reviewedByBucket
                : const <IntentBucket, int>{});
      final byBucket = Map<IntentBucket, int>.of(source);
      final remainingCount = (byBucket[last.bucket] ?? 1) - 1;
      if (remainingCount <= 0) {
        byBucket.remove(last.bucket);
      } else {
        byBucket[last.bucket] = remainingCount;
      }
      state = AsyncData(
        _dataState(
          entries: entries,
          reviewedCount: reviewed,
          reviewedByBucket: Map.unmodifiable(byBucket),
          canUndo: false,
        ),
      );
      return true;
    } on Object {
      return false;
    }
  }
}
