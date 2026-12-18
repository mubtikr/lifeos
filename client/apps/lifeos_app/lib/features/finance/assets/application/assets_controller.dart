/// Assets sub-tab state controller (TASK-503B).
///
/// Sealed states keep all five mandatory faces explicit (Doc 01 §8-9):
/// loading, empty, error, populated and offline/cached. Mutations refresh the
/// overview so the allocation ring and guardrail meters stay truthful.
library;

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/assets/data/assets_gateway.dart';

/// One of the assets section's five mandated faces.
sealed class AssetsState {
  const AssetsState();
}

/// Calm shimmer skeletons matching the real card geometry.
final class AssetsLoading extends AssetsState {
  /// Creates the loading face.
  const AssetsLoading();
}

/// No assets or goals exist yet.
final class AssetsEmpty extends AssetsState {
  /// Creates the empty face.
  const AssetsEmpty();
}

/// The overview could not be loaded.
final class AssetsError extends AssetsState {
  /// Creates the error face.
  const AssetsError({this.offline = false});

  /// True when the failure was a connectivity problem.
  final bool offline;
}

/// Shared data payload for the populated and offline faces.
sealed class AssetsData extends AssetsState {
  /// Creates a data face.
  const AssetsData(this.overview);

  /// Latest overview snapshot.
  final AssetOverviewDto overview;
}

/// Live overview from the server.
final class AssetsPopulated extends AssetsData {
  /// Creates the populated face.
  const AssetsPopulated(super.overview);
}

/// Connectivity lost — last good snapshot is served from cache.
final class AssetsOffline extends AssetsData {
  /// Creates the offline/cached face.
  const AssetsOffline(super.overview);
}

/// Loads the assets overview and executes card/goal mutations.
class AssetsController extends AsyncNotifier<AssetsState> {
  AssetOverviewDto? _lastOverview;

  @override
  Future<AssetsState> build() => _load();

  Future<AssetsState> _load() async {
    try {
      final overview = await ref.read(assetsGatewayProvider).fetchOverview();
      _lastOverview = overview;
      return _stateFor(overview);
    } on AssetsFailure catch (failure) {
      final cached = _lastOverview;
      if (failure.kind == AssetsFailureKind.offline && cached != null) {
        return AssetsOffline(cached);
      }
      return AssetsError(offline: failure.kind == AssetsFailureKind.offline);
    }
  }

  AssetsState _stateFor(AssetOverviewDto overview) {
    if (overview.assets.isEmpty && overview.goals.isEmpty) {
      return const AssetsEmpty();
    }
    return AssetsPopulated(overview);
  }

  /// Re-reads the overview from the server (retry / pull-to-refresh).
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  /// Manually refreshes one asset's live valuation (subject to the 7-day
  /// cooldown); propagates [AssetsFailure] for calm localized copy.
  Future<AssetDto> refreshValuation(String assetId) async {
    final updated = await ref
        .read(assetsGatewayProvider)
        .refreshValuation(assetId);
    _replaceAsset(updated);
    return updated;
  }

  void _replaceAsset(AssetDto updated) {
    final current = state.value;
    if (current is! AssetsData) return;
    final overview = current.overview;
    final nextOverview = AssetOverviewDto(
      allocation: overview.allocation,
      assets: [
        for (final asset in overview.assets)
          if (asset.id == updated.id) updated else asset,
      ],
      goals: overview.goals,
      maintenance: overview.maintenance,
    );
    _lastOverview = nextOverview;
    state = AsyncData(
      current is AssetsOffline
          ? AssetsOffline(nextOverview)
          : AssetsPopulated(nextOverview),
    );
  }

  /// Auto-links recent debits into TCO then refreshes computed totals.
  Future<AutoLinkResponseDto> linkExpenses(String assetId) async {
    final gateway = ref.read(assetsGatewayProvider);
    final result = await gateway.autoLink(assetId);
    final overview = await gateway.fetchOverview();
    _lastOverview = overview;
    state = AsyncData(_stateFor(overview));
    return result;
  }

  /// Creates an asset then refreshes the overview.
  Future<AssetDto> createAsset(CreateAssetRequest request) async {
    final gateway = ref.read(assetsGatewayProvider);
    final created = await gateway.createAsset(request);
    final overview = await gateway.fetchOverview();
    _lastOverview = overview;
    state = AsyncData(_stateFor(overview));
    return created;
  }

  /// Creates an upgrade goal (evaluating guardrails server-side) then
  /// refreshes the overview.
  Future<AssetGoalDto> createGoal(CreateAssetGoalRequest request) async {
    final gateway = ref.read(assetsGatewayProvider);
    final created = await gateway.createGoal(request);
    final overview = await gateway.fetchOverview();
    _lastOverview = overview;
    state = AsyncData(_stateFor(overview));
    return created;
  }
}

/// The assets section provider. Automatic retries are disabled so failures
/// land straight on the calm error face with its own retry action.
final assetsControllerProvider =
    AsyncNotifierProvider<AssetsController, AssetsState>(
      AssetsController.new,
      retry: (retryCount, error) => null,
    );
