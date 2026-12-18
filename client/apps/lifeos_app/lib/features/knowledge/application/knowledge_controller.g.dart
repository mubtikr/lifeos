// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'knowledge_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Deterministic clock for the 5-Day Renewal Audit Card; golden tests pin it.

@ProviderFor(knowledgeNow)
final knowledgeNowProvider = KnowledgeNowProvider._();

/// Deterministic clock for the 5-Day Renewal Audit Card; golden tests pin it.

final class KnowledgeNowProvider
    extends $FunctionalProvider<DateTime, DateTime, DateTime>
    with $Provider<DateTime> {
  /// Deterministic clock for the 5-Day Renewal Audit Card; golden tests pin it.
  KnowledgeNowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'knowledgeNowProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$knowledgeNowHash();

  @$internal
  @override
  $ProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime create(Ref ref) {
    return knowledgeNow(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime>(value),
    );
  }
}

String _$knowledgeNowHash() => r'93477bd5e671350446edbcf9f047d69f970d67f6';

/// Loads and mutates the Knowledge Library.

@ProviderFor(KnowledgeLibraryController)
final knowledgeLibraryControllerProvider =
    KnowledgeLibraryControllerProvider._();

/// Loads and mutates the Knowledge Library.
final class KnowledgeLibraryControllerProvider
    extends
        $AsyncNotifierProvider<
          KnowledgeLibraryController,
          KnowledgeLibraryState
        > {
  /// Loads and mutates the Knowledge Library.
  KnowledgeLibraryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'knowledgeLibraryControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$knowledgeLibraryControllerHash();

  @$internal
  @override
  KnowledgeLibraryController create() => KnowledgeLibraryController();
}

String _$knowledgeLibraryControllerHash() =>
    r'2649c1e757f5db9b755dbea00af420efc0836451';

/// Loads and mutates the Knowledge Library.

abstract class _$KnowledgeLibraryController
    extends $AsyncNotifier<KnowledgeLibraryState> {
  FutureOr<KnowledgeLibraryState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<KnowledgeLibraryState>, KnowledgeLibraryState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<KnowledgeLibraryState>,
                KnowledgeLibraryState
              >,
              AsyncValue<KnowledgeLibraryState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Runs the live 4-Tier acquisition waterfall for "Before you buy".
///
/// Kept alive for the session so the ROI card survives sub-tab switches;
/// the last query draft is persisted through the repository cache and
/// restored into the idle face on the next launch. A request generation token
/// ignores out-of-order completions (TASK-402B local review findings 2/5).

@ProviderFor(AcquireSearchController)
final acquireSearchControllerProvider = AcquireSearchControllerProvider._();

/// Runs the live 4-Tier acquisition waterfall for "Before you buy".
///
/// Kept alive for the session so the ROI card survives sub-tab switches;
/// the last query draft is persisted through the repository cache and
/// restored into the idle face on the next launch. A request generation token
/// ignores out-of-order completions (TASK-402B local review findings 2/5).
final class AcquireSearchControllerProvider
    extends $NotifierProvider<AcquireSearchController, AcquireSearchState> {
  /// Runs the live 4-Tier acquisition waterfall for "Before you buy".
  ///
  /// Kept alive for the session so the ROI card survives sub-tab switches;
  /// the last query draft is persisted through the repository cache and
  /// restored into the idle face on the next launch. A request generation token
  /// ignores out-of-order completions (TASK-402B local review findings 2/5).
  AcquireSearchControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'acquireSearchControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$acquireSearchControllerHash();

  @$internal
  @override
  AcquireSearchController create() => AcquireSearchController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AcquireSearchState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AcquireSearchState>(value),
    );
  }
}

String _$acquireSearchControllerHash() =>
    r'197f72feabe5905bf5a3724217eb8d63203ba30f';

/// Runs the live 4-Tier acquisition waterfall for "Before you buy".
///
/// Kept alive for the session so the ROI card survives sub-tab switches;
/// the last query draft is persisted through the repository cache and
/// restored into the idle face on the next launch. A request generation token
/// ignores out-of-order completions (TASK-402B local review findings 2/5).

abstract class _$AcquireSearchController extends $Notifier<AcquireSearchState> {
  AcquireSearchState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AcquireSearchState, AcquireSearchState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AcquireSearchState, AcquireSearchState>,
              AcquireSearchState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
