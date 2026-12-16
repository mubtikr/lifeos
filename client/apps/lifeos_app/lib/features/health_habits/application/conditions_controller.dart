/// Medical conditions CRUD action controller (TASK-303B plan D9, D12).
///
/// The data itself lives in [HealthHabitsController]; this controller owns
/// the editor sheet's submit and the card's delete/toggle actions, and
/// refreshes the deep view after each successful mutation.
library;

import 'package:lifeos_app/features/health_habits/application/health_habits_controller.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'conditions_controller.g.dart';

/// Conditions CRUD actions over the repository.
@Riverpod(keepAlive: true)
class ConditionsController extends _$ConditionsController {
  @override
  Future<void> build() async {}

  /// Saves a condition (create when [conditionId] is null, else update).
  Future<bool> save({
    required String conditionName,
    required List<String> safetyConstraints,
    required bool active,
    String? conditionId,
    String? category,
    String? severity,
  }) async {
    try {
      final repository = await ref.read(healthHabitsRepositoryProvider.future);
      if (conditionId == null) {
        await repository.createCondition(
          conditionName: conditionName,
          category: category,
          severity: severity,
          safetyConstraints: safetyConstraints,
          active: active,
        );
      } else {
        await repository.updateCondition(
          conditionId,
          conditionName: conditionName,
          category: category ?? '',
          severity: severity ?? '',
          safetyConstraints: safetyConstraints,
          active: active,
        );
      }
      await _refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Toggles a condition's active flag.
  Future<bool> setActive(String conditionId, bool active) async {
    try {
      final repository = await ref.read(healthHabitsRepositoryProvider.future);
      await repository.updateCondition(conditionId, active: active);
      await _refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Deletes a condition.
  Future<bool> remove(String conditionId) async {
    try {
      final repository = await ref.read(healthHabitsRepositoryProvider.future);
      await repository.deleteCondition(conditionId);
      await _refresh();
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(healthHabitsControllerProvider);
    await ref.read(healthHabitsControllerProvider.future);
  }
}
