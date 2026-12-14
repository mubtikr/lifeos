// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pending_triage_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Reads the rows the finance/connector modules publish into the cache.
///
/// Until those modules land the list is genuinely empty and the banner stays
/// hidden — no placeholder rows are ever invented (Doc 07 §5-6).

@ProviderFor(PendingTriage)
final pendingTriageProvider = PendingTriageProvider._();

/// Reads the rows the finance/connector modules publish into the cache.
///
/// Until those modules land the list is genuinely empty and the banner stays
/// hidden — no placeholder rows are ever invented (Doc 07 §5-6).
final class PendingTriageProvider
    extends $AsyncNotifierProvider<PendingTriage, List<TriageItem>> {
  /// Reads the rows the finance/connector modules publish into the cache.
  ///
  /// Until those modules land the list is genuinely empty and the banner stays
  /// hidden — no placeholder rows are ever invented (Doc 07 §5-6).
  PendingTriageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingTriageProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingTriageHash();

  @$internal
  @override
  PendingTriage create() => PendingTriage();
}

String _$pendingTriageHash() => r'f80d9f157efb772204234999eedcf4b4f336ea6b';

/// Reads the rows the finance/connector modules publish into the cache.
///
/// Until those modules land the list is genuinely empty and the banner stays
/// hidden — no placeholder rows are ever invented (Doc 07 §5-6).

abstract class _$PendingTriage extends $AsyncNotifier<List<TriageItem>> {
  FutureOr<List<TriageItem>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<TriageItem>>, List<TriageItem>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<TriageItem>>, List<TriageItem>>,
              AsyncValue<List<TriageItem>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
