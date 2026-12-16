// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'conditions_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Conditions CRUD actions over the repository.

@ProviderFor(ConditionsController)
final conditionsControllerProvider = ConditionsControllerProvider._();

/// Conditions CRUD actions over the repository.
final class ConditionsControllerProvider
    extends $AsyncNotifierProvider<ConditionsController, void> {
  /// Conditions CRUD actions over the repository.
  ConditionsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'conditionsControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$conditionsControllerHash();

  @$internal
  @override
  ConditionsController create() => ConditionsController();
}

String _$conditionsControllerHash() =>
    r'0d2af79eb58829d424d40235ac5984559690236f';

/// Conditions CRUD actions over the repository.

abstract class _$ConditionsController extends $AsyncNotifier<void> {
  FutureOr<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
