// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'finance_triage_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Loads the pending queue and persists confirmations/skips.

@ProviderFor(FinanceTriageController)
final financeTriageControllerProvider = FinanceTriageControllerProvider._();

/// Loads the pending queue and persists confirmations/skips.
final class FinanceTriageControllerProvider
    extends
        $AsyncNotifierProvider<FinanceTriageController, FinanceTriageState> {
  /// Loads the pending queue and persists confirmations/skips.
  FinanceTriageControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'financeTriageControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$financeTriageControllerHash();

  @$internal
  @override
  FinanceTriageController create() => FinanceTriageController();
}

String _$financeTriageControllerHash() =>
    r'28bf528288910edce65e73f6eb0f54b236b9dcf5';

/// Loads the pending queue and persists confirmations/skips.

abstract class _$FinanceTriageController
    extends $AsyncNotifier<FinanceTriageState> {
  FutureOr<FinanceTriageState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<FinanceTriageState>, FinanceTriageState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<FinanceTriageState>, FinanceTriageState>,
              AsyncValue<FinanceTriageState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
