/// Doctor Summary export state (TASK-304B plan D12, Doc 03 §3.4-3).
///
/// The lab trend cards themselves read the shared `RegimenStackData.labSeries`
/// (already cached with the day stack); this controller owns only the
/// on-demand `GET /api/v1/health/labs/summary` Markdown fetch for the export
/// sheet, keeping its loading/error/loaded faces explicit.
library;

import 'package:lifeos_app/features/health_habits/data/regimen_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/lab_trend_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lab_trends_controller.g.dart';

/// The Doctor Summary sheet's state.
sealed class LabSummaryState {
  const LabSummaryState();
}

/// Fetching the server Markdown summary.
final class LabSummaryLoading extends LabSummaryState {
  /// Creates the loading face.
  const LabSummaryLoading();
}

/// The summary loaded (online or from the cached copy).
final class LabSummaryLoaded extends LabSummaryState {
  /// Creates the loaded face.
  const LabSummaryLoaded(this.summary, {this.offline = false});

  /// The server Markdown + disclaimer.
  final LabSummaryView summary;

  /// True when the cached copy served while offline.
  final bool offline;
}

/// The summary could not be loaded and nothing was cached.
final class LabSummaryError extends LabSummaryState {
  /// Creates the error face.
  const LabSummaryError();
}

/// Loads the Doctor Summary Markdown for the export sheet.
@Riverpod(keepAlive: true)
class LabSummaryController extends _$LabSummaryController {
  @override
  Future<LabSummaryState> build() async {
    final repository = await ref.watch(regimenRepositoryProvider.future);
    try {
      final summary = await repository.loadSummary();
      return LabSummaryLoaded(summary);
    } on Object {
      return const LabSummaryError();
    }
  }

  /// Retries the fetch.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}
