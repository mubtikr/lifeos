// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_habits_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Loads and mutates the Health & Habits Deep View.

@ProviderFor(HealthHabitsController)
final healthHabitsControllerProvider = HealthHabitsControllerProvider._();

/// Loads and mutates the Health & Habits Deep View.
final class HealthHabitsControllerProvider
    extends $AsyncNotifierProvider<HealthHabitsController, HealthHabitsState> {
  /// Loads and mutates the Health & Habits Deep View.
  HealthHabitsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'healthHabitsControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$healthHabitsControllerHash();

  @$internal
  @override
  HealthHabitsController create() => HealthHabitsController();
}

String _$healthHabitsControllerHash() =>
    r'21ab8c526787cf6f6b6d2bfdc49b776ed3040f51';

/// Loads and mutates the Health & Habits Deep View.

abstract class _$HealthHabitsController
    extends $AsyncNotifier<HealthHabitsState> {
  FutureOr<HealthHabitsState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<HealthHabitsState>, HealthHabitsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<HealthHabitsState>, HealthHabitsState>,
              AsyncValue<HealthHabitsState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
