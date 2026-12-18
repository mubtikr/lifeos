/// Assets & Net Worth sub-tab body (TASK-503B, Doc 01 §5 Finance Assets).
///
/// Owns the five mandatory faces (loading, empty, error, populated, offline)
/// over `assetsControllerProvider`, composes the Allocation Ring, Asset Cards
/// and Asset Acquisition Goal Cards, and routes card actions through calm
/// localized snackbars.
library;

import 'dart:async';

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/assets/application/assets_controller.dart';
import 'package:lifeos_app/features/finance/assets/data/assets_gateway.dart';
import 'package:lifeos_app/features/finance/assets/l10n/assets_strings.dart';
import 'package:lifeos_app/features/finance/assets/presentation/widgets/allocation_ring_card.dart';
import 'package:lifeos_app/features/finance/assets/presentation/widgets/asset_card.dart';
import 'package:lifeos_app/features/finance/assets/presentation/widgets/asset_form_sheets.dart';
import 'package:lifeos_app/features/finance/assets/presentation/widgets/asset_goal_card.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_app/features/horizon/data/external_url_launcher.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Assets & Net Worth sub-tab section.
class AssetsSection extends ConsumerStatefulWidget {
  /// Creates the assets section.
  const AssetsSection({super.key});

  @override
  ConsumerState<AssetsSection> createState() => _AssetsSectionState();
}

class _AssetsSectionState extends ConsumerState<AssetsSection> {
  final Set<String> _refreshing = <String>{};
  final Set<String> _linking = <String>{};

  void _showFailure(AssetsFailure failure, AssetsStrings strings) {
    final message = switch (failure.kind) {
      AssetsFailureKind.cooldown => strings.valuationCooldown,
      AssetsFailureKind.valuationUnavailable => strings.valuationUnavailable,
      AssetsFailureKind.offline => strings.offlineBanner,
      AssetsFailureKind.server ||
      AssetsFailureKind.unexpected => strings.actionFailed,
    };
    showFinanceSnack(context, message);
  }

  Future<void> _refreshValuation(AssetDto asset, AssetsStrings strings) async {
    if (_refreshing.contains(asset.id)) return;
    setState(() => _refreshing.add(asset.id));
    try {
      await ref
          .read(assetsControllerProvider.notifier)
          .refreshValuation(asset.id);
      if (!mounted) return;
      showFinanceSnack(context, strings.valuationRefreshed);
    } on AssetsFailure catch (failure) {
      if (!mounted) return;
      _showFailure(failure, strings);
    } on Object {
      if (!mounted) return;
      showFinanceSnack(context, strings.actionFailed);
    } finally {
      if (mounted) setState(() => _refreshing.remove(asset.id));
    }
  }

  Future<void> _linkExpenses(AssetDto asset, AssetsStrings strings) async {
    if (_linking.contains(asset.id)) return;
    setState(() => _linking.add(asset.id));
    try {
      final result = await ref
          .read(assetsControllerProvider.notifier)
          .linkExpenses(asset.id);
      if (!mounted) return;
      showFinanceSnack(
        context,
        strings.expensesLinked(result.linkedTransactionIds.length),
      );
    } on AssetsFailure catch (failure) {
      if (!mounted) return;
      _showFailure(failure, strings);
    } on Object {
      if (!mounted) return;
      showFinanceSnack(context, strings.actionFailed);
    } finally {
      if (mounted) setState(() => _linking.remove(asset.id));
    }
  }

  Future<void> _openSource(String rawUrl, AssetsStrings strings) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null ||
        !(uri.scheme == 'https' || uri.scheme == 'http') ||
        uri.host.isEmpty) {
      showFinanceSnack(context, strings.actionFailed);
      return;
    }
    final opened = await ref
        .read(externalUrlLauncherProvider)
        .launchExternal(uri);
    if (!mounted || opened) return;
    showFinanceSnack(context, strings.actionFailed);
  }

  Future<void> _addAsset(AssetsStrings strings) async {
    final saved = await showAddAssetSheet(context);
    if (!mounted || saved != true) return;
    showFinanceSnack(context, strings.assetSaved);
  }

  Future<void> _addGoal(List<AssetDto> assets, AssetsStrings strings) async {
    final saved = await showAddGoalSheet(context, assets: assets);
    if (!mounted || saved != true) return;
    showFinanceSnack(context, strings.goalSaved);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AssetsStrings.of(context);
    final async = ref.watch(assetsControllerProvider);
    final controller = ref.read(assetsControllerProvider.notifier);
    final Widget child;
    switch (async) {
      case AsyncData<AssetsState>(:final value):
        switch (value) {
          case AssetsLoading():
            child = _LoadingView(strings: strings);
          case AssetsEmpty():
            child = _MessageList(
              child: LifeOsSurface(
                child: EmptyStateView(
                  title: strings.emptyTitle,
                  message: strings.emptyMessage,
                  actionLabel: strings.addAsset,
                  onAction: () => _addAsset(strings),
                  icon: Icons.savings_outlined,
                ),
              ),
            );
          case AssetsError(:final offline):
            child = _MessageList(
              child: LifeOsSurface(
                child: ErrorStateView(
                  title: offline ? strings.offlineBanner : strings.errorTitle,
                  message: strings.errorMessage,
                  retryLabel: strings.retry,
                  onRetry: controller.refresh,
                  icon: Icons.cloud_off_outlined,
                ),
              ),
            );
          case AssetsPopulated(:final overview):
            child = _PopulatedList(
              overview: overview,
              offline: false,
              strings: strings,
              refreshing: _refreshing,
              linking: _linking,
              onRefresh: controller.refresh,
              onAddAsset: () => _addAsset(strings),
              onAddGoal: () => _addGoal(overview.assets, strings),
              onRefreshValue: (asset) => _refreshValuation(asset, strings),
              onLinkExpenses: (asset) => _linkExpenses(asset, strings),
              onOpenSource: (url) => unawaited(_openSource(url, strings)),
            );
          case AssetsOffline(:final overview):
            child = _PopulatedList(
              overview: overview,
              offline: true,
              strings: strings,
              refreshing: _refreshing,
              linking: _linking,
              onRefresh: controller.refresh,
              onAddAsset: () => _addAsset(strings),
              onAddGoal: () => _addGoal(overview.assets, strings),
              onRefreshValue: (asset) => _refreshValuation(asset, strings),
              onLinkExpenses: (asset) => _linkExpenses(asset, strings),
              onOpenSource: (url) => unawaited(_openSource(url, strings)),
            );
        }
      default:
        child = _LoadingView(strings: strings);
    }
    return KeyedSubtree(
      key: const ValueKey<String>('assets-section'),
      child: child,
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.strings});

  final AssetsStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        LifeOSTokens.spaceSm,
        LifeOSTokens.spaceSm,
        LifeOSTokens.spaceSm,
        LifeOSTokens.spaceXl,
      ),
      children: [
        Text(
          strings.loading,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: 240),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: 180),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: 180),
      ],
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        LifeOSTokens.spaceSm,
        LifeOSTokens.spaceSm,
        LifeOSTokens.spaceSm,
        LifeOSTokens.spaceXl,
      ),
      children: [child],
    );
  }
}

class _PopulatedList extends StatelessWidget {
  const _PopulatedList({
    required this.overview,
    required this.offline,
    required this.strings,
    required this.refreshing,
    required this.linking,
    required this.onRefresh,
    required this.onAddAsset,
    required this.onAddGoal,
    required this.onRefreshValue,
    required this.onLinkExpenses,
    required this.onOpenSource,
  });

  final AssetOverviewDto overview;
  final bool offline;
  final AssetsStrings strings;
  final Set<String> refreshing;
  final Set<String> linking;
  final Future<void> Function() onRefresh;
  final VoidCallback onAddAsset;
  final VoidCallback onAddGoal;
  final ValueChanged<AssetDto> onRefreshValue;
  final ValueChanged<AssetDto> onLinkExpenses;
  final ValueChanged<String> onOpenSource;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(
          LifeOSTokens.spaceSm,
          LifeOSTokens.spaceXs,
          LifeOSTokens.spaceSm,
          LifeOSTokens.spaceXl,
        ),
        children: [
          if (offline) ...[
            OfflineBanner(message: strings.offlineBanner),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
          AllocationRingCard(
            allocation: overview.allocation,
            strings: strings,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          _SectionHeader(
            title: strings.assetsTitle,
            actionLabel: strings.addAsset,
            actionKey: const ValueKey<String>('assets-add-asset'),
            onAction: onAddAsset,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (overview.assets.isEmpty)
            LifeOsSurface(
              child: Text(
                strings.emptyMessage,
                style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
              ),
            )
          else
            for (final asset in overview.assets)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: LifeOSTokens.spaceSm,
                ),
                child: AssetCard(
                  key: ValueKey<String>('asset-card-${asset.id}'),
                  asset: asset,
                  strings: strings,
                  refreshing: refreshing.contains(asset.id),
                  linking: linking.contains(asset.id),
                  onRefreshValue: () => onRefreshValue(asset),
                  onLinkExpenses: () => onLinkExpenses(asset),
                  onOpenSource: onOpenSource,
                ),
              ),
          const SizedBox(height: LifeOSTokens.space2xs),
          _SectionHeader(
            title: strings.goalsTitle,
            actionLabel: strings.addGoal,
            actionKey: const ValueKey<String>('assets-add-goal'),
            onAction: onAddGoal,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (overview.goals.isEmpty)
            LifeOsSurface(
              child: Text(
                strings.goalsEmpty,
                style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
              ),
            )
          else
            for (final goal in overview.goals)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: LifeOSTokens.spaceSm,
                ),
                child: AssetGoalCard(
                  key: ValueKey<String>('asset-goal-${goal.id}'),
                  goal: goal,
                  strings: strings,
                ),
              ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.actionKey,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final Key actionKey;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(title, style: theme.textTheme.titleMedium),
        ),
        const SizedBox(width: LifeOSTokens.spaceXs),
        TextButton(
          key: actionKey,
          style: TextButton.styleFrom(
            minimumSize: const Size(
              LifeOSTokens.spaceTouchTarget,
              LifeOSTokens.spaceTouchTarget,
            ),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: LifeOSTokens.spaceXs,
            ),
          ),
          onPressed: onAction,
          child: Text(
            actionLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
