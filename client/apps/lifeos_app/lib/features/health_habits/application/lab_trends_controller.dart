/// Doctor Summary export state (TASK-304B plan D12, Doc 03 §3.4-3;
/// T-W3-02 structured localized `format=json&lang`).
///
/// The lab trend cards themselves read the shared `RegimenStackData.labSeries`
/// (already cached with the day stack); this controller owns only the
/// on-demand `GET /api/v1/health/labs/summary` fetch for the export sheet,
/// keeping its loading/error/loaded faces explicit.
library;

import 'package:lifeos_app/features/health_habits/data/regimen_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/lab_trend_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lab_trends_controller.g.dart';

/// The Doctor Summary sheet's state.
sealed class LabSummaryState {
  const LabSummaryState();
}

/// Fetching the server summary.
final class LabSummaryLoading extends LabSummaryState {
  /// Creates the loading face.
  const LabSummaryLoading();
}

/// The summary loaded (online or from the cached copy).
final class LabSummaryLoaded extends LabSummaryState {
  /// Creates the loaded face.
  const LabSummaryLoaded(
    this.summary, {
    this.offline = false,
    this.language = 'en',
  });

  /// The structured summary + disclaimer (or legacy Markdown body).
  final LabSummaryView summary;

  /// True when the cached copy served while offline.
  final bool offline;

  /// Language the summary was requested in (`en` / `ar`).
  final String language;
}

/// The summary could not be loaded and nothing was cached.
final class LabSummaryError extends LabSummaryState {
  /// Creates the error face.
  const LabSummaryError();
}

/// Loads the Doctor Summary for the export sheet.
@Riverpod(keepAlive: true)
class LabSummaryController extends _$LabSummaryController {
  String _language = 'en';

  /// Current requested language.
  String get language => _language;

  @override
  Future<LabSummaryState> build() async {
    final repository = await ref.watch(regimenRepositoryProvider.future);
    try {
      final summary = await repository.loadSummary(language: _language);
      return LabSummaryLoaded(summary, language: _language);
    } on Object {
      return const LabSummaryError();
    }
  }

  /// Retries the fetch in the current language.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  /// Re-fetches the summary in [language] (`en` / `ar`).
  Future<void> loadLanguage(String language) async {
    final lang = language == 'ar' ? 'ar' : 'en';
    _language = lang;
    state = const AsyncData(LabSummaryLoading());
    final repository = await ref.read(regimenRepositoryProvider.future);
    try {
      final summary = await repository.loadSummary(language: lang);
      state = AsyncData(LabSummaryLoaded(summary, language: lang));
    } on Object {
      state = const AsyncData(LabSummaryError());
    }
  }
}
