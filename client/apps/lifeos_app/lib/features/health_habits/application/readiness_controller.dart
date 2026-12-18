/// Subjective morning energy check-in controller (Doc 03 §3.2-7 zero-hardware
/// mode, TASK-303B plan D3; T-W3-01 date-scoped + optional sleep hours).
library;

import 'package:lifeos_app/features/health_habits/application/health_habits_controller.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_format.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'readiness_controller.g.dart';

/// Persists the manual subjective rating and keeps the readiness seam live.
@Riverpod(keepAlive: true)
class ReadinessController extends _$ReadinessController {
  @override
  Future<ReadinessState?> build() async {
    final repository = await ref.watch(healthHabitsRepositoryProvider.future);
    return repository.readiness(date: todayLocalDate(DateTime.now()));
  }

  /// Saves the 1–5 subjective rating (and optional sleep hours) for [date]
  /// (today by default) and refreshes the deep view so the ring reflects it
  /// immediately.
  Future<bool> submit({
    required int subjective,
    double? sleepHours,
    String? date,
  }) async {
    try {
      final repository = await ref.read(healthHabitsRepositoryProvider.future);
      final saved = await repository.saveSubjective(
        subjective: subjective,
        sleepHours: sleepHours,
        date: date ?? todayLocalDate(DateTime.now()),
      );
      state = AsyncData(saved);
      ref.invalidate(healthHabitsControllerProvider);
      await ref.read(healthHabitsControllerProvider.future);
      return true;
    } on Object {
      return false;
    }
  }
}
