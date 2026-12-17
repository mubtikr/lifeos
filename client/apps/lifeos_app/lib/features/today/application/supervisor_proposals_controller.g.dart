// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'supervisor_proposals_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Loads the pending proposals and owns approve / shift / dismiss / rebalance.

@ProviderFor(SupervisorProposals)
final supervisorProposalsProvider = SupervisorProposalsProvider._();

/// Loads the pending proposals and owns approve / shift / dismiss / rebalance.
final class SupervisorProposalsProvider
    extends
        $AsyncNotifierProvider<SupervisorProposals, SupervisorProposalsState> {
  /// Loads the pending proposals and owns approve / shift / dismiss / rebalance.
  SupervisorProposalsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'supervisorProposalsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$supervisorProposalsHash();

  @$internal
  @override
  SupervisorProposals create() => SupervisorProposals();
}

String _$supervisorProposalsHash() =>
    r'5012a10150ed1ffed9b1d78ca4bebe847113d6a1';

/// Loads the pending proposals and owns approve / shift / dismiss / rebalance.

abstract class _$SupervisorProposals
    extends $AsyncNotifier<SupervisorProposalsState> {
  FutureOr<SupervisorProposalsState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<SupervisorProposalsState>,
              SupervisorProposalsState
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<SupervisorProposalsState>,
                SupervisorProposalsState
              >,
              AsyncValue<SupervisorProposalsState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
