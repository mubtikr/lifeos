// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_habits_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Application-wide health repository.

@ProviderFor(healthHabitsRepository)
final healthHabitsRepositoryProvider = HealthHabitsRepositoryProvider._();

/// Application-wide health repository.

final class HealthHabitsRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<HealthHabitsRepository>,
          HealthHabitsRepository,
          FutureOr<HealthHabitsRepository>
        >
    with
        $FutureModifier<HealthHabitsRepository>,
        $FutureProvider<HealthHabitsRepository> {
  /// Application-wide health repository.
  HealthHabitsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'healthHabitsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$healthHabitsRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<HealthHabitsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<HealthHabitsRepository> create(Ref ref) {
    return healthHabitsRepository(ref);
  }
}

String _$healthHabitsRepositoryHash() =>
    r'9ce286b5048bf60109793a496fed7b5edacc3bf0';
