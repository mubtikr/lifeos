/// Finance Triage Bottom Sheet state (TASK-204B plan D4, D14).
///
/// Pending items are ledger rows with `triage_status = pending_review`; the
/// controller drains queued TASK-204A review actions first (best effort) and
/// persists local confirmations through the repository seam.
library;

import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/data/finance_gateway.dart';
import 'package:lifeos_app/features/finance/data/finance_repository.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/triage_status.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'finance_triage_controller.g.dart';

/// One of the triage sheet's five mandated faces.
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

/// Shared data fields for the populated and offline faces.
sealed class FinanceTriageData extends FinanceTriageState {
  /// Creates the data face.
  const FinanceTriageData({required this.entries});

  /// Pending cards in queue order.
  final List<TriageEntry> entries;

  /// Returns a copy without the confirmed entry.
  FinanceTriageData withoutEntry(String transactionId);
}

/// Pending cards ready to confirm.
final class FinanceTriagePopulated extends FinanceTriageData {
  /// Creates the populated face.
  const FinanceTriagePopulated({required super.entries});

  @override
  FinanceTriagePopulated withoutEntry(String transactionId) =>
      FinanceTriagePopulated(
        entries: [
          for (final entry in entries)
            if (entry.transaction.id != transactionId) entry,
        ],
      );
}

/// Cached triage queue while offline.
final class FinanceTriageOffline extends FinanceTriageData {
  /// Creates the offline face.
  const FinanceTriageOffline({required super.entries});

  @override
  FinanceTriageOffline withoutEntry(String transactionId) =>
      FinanceTriageOffline(
        entries: [
          for (final entry in entries)
            if (entry.transaction.id != transactionId) entry,
        ],
      );
}

/// Loads the pending queue and persists local confirmations.
@Riverpod(keepAlive: true)
class FinanceTriageController extends _$FinanceTriageController {
  @override
  Future<FinanceTriageState> build() => _load();

  Future<FinanceTriageState> _load() async {
    final repository = await ref.watch(financeRepositoryProvider.future);
    // Consumer contract from TASK-204A (D10): drain queued Confirm/Edit review
    // actions and forward them to `/finance/shortcuts/events` (T-P5-05 §5).
    // The native channel only exists on iOS; other platforms skip.
    try {
      await repository.syncPendingShortcutEvents();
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
              walletLabel: walletLabels[tx.accountId],
            ),
      ];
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

  /// Swipes a card away without confirming it (no persisted label).
  void skip(String transactionId) {
    final current = state.value;
    if (current is FinanceTriageData) {
      final remaining = current.withoutEntry(transactionId);
      state = AsyncData(
        remaining.entries.isEmpty ? const FinanceTriageEmpty() : remaining,
      );
    }
  }

  /// Persists the confirmed label locally and removes the card from the queue.
  Future<bool> confirm({
    required String transactionId,
    required IntentBucket bucket,
    String? note,
  }) async {
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      await repository.confirmIntent(
        transactionId: transactionId,
        bucket: bucket,
        note: note,
      );
      // The dashboard ledger snapshot must reflect the new label on return.
      ref.invalidate(financeDashboardControllerProvider);
      final current = state.value;
      if (current is FinanceTriageData) {
        final remaining = current.withoutEntry(transactionId);
        state = AsyncData(
          remaining.entries.isEmpty ? const FinanceTriageEmpty() : remaining,
        );
      }
      return true;
    } on Object {
      return false;
    }
  }
}
