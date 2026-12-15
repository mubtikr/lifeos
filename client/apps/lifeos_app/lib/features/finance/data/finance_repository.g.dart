// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'finance_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Application-wide finance repository.

@ProviderFor(financeRepository)
final financeRepositoryProvider = FinanceRepositoryProvider._();

/// Application-wide finance repository.

final class FinanceRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<FinanceRepository>,
          FinanceRepository,
          FutureOr<FinanceRepository>
        >
    with
        $FutureModifier<FinanceRepository>,
        $FutureProvider<FinanceRepository> {
  /// Application-wide finance repository.
  FinanceRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'financeRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$financeRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<FinanceRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FinanceRepository> create(Ref ref) {
    return financeRepository(ref);
  }
}

String _$financeRepositoryHash() => r'75d3f2bdac6882a710264239b9ae3c6bf4fac6ab';
