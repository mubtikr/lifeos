// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'finance_dashboard_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Loads and mutates the Finance Deep View.

@ProviderFor(FinanceDashboardController)
final financeDashboardControllerProvider =
    FinanceDashboardControllerProvider._();

/// Loads and mutates the Finance Deep View.
final class FinanceDashboardControllerProvider
    extends
        $AsyncNotifierProvider<
          FinanceDashboardController,
          FinanceDashboardState
        > {
  /// Loads and mutates the Finance Deep View.
  FinanceDashboardControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'financeDashboardControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$financeDashboardControllerHash();

  @$internal
  @override
  FinanceDashboardController create() => FinanceDashboardController();
}

String _$financeDashboardControllerHash() =>
    r'f2f5ec3a5708fafc0ace1ccf806e55ef90b48ee6';

/// Loads and mutates the Finance Deep View.

abstract class _$FinanceDashboardController
    extends $AsyncNotifier<FinanceDashboardState> {
  FutureOr<FinanceDashboardState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<FinanceDashboardState>, FinanceDashboardState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<FinanceDashboardState>,
                FinanceDashboardState
              >,
              AsyncValue<FinanceDashboardState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
