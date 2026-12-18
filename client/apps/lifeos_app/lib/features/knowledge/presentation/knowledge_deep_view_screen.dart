/// Knowledge Library Deep View (Doc 07 §6.3, Doc 01 §5-21.4, TASK-402B).
///
/// Insight Violet (#A78BFA) library with 3 clean sub-tabs — Owned, Active
/// Subscriptions and Value Search — with all five mandatory states
/// (Doc 01 §8-9): loading obsidian shimmer, empty, populated, offline/cached
/// and calm error, fully token-driven (Doc 01 §8-1).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/knowledge/application/knowledge_controller.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_audit.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_routes.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/acquisition_roi_card.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/convert_action_sheet.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_tab_switch.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/owned_item_card.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/quick_intake_sheet.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/register_subscription_sheet.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/renewal_audit_card.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/subscription_card.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/value_search_field.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Knowledge Library Deep View screen.
class KnowledgeDeepViewScreen extends ConsumerStatefulWidget {
  /// Creates the Knowledge Library Deep View.
  const KnowledgeDeepViewScreen({super.key});

  /// Route path (registered by follow-up F7).
  static const String routePath = KnowledgeRoutes.deepViewPath;

  @override
  ConsumerState<KnowledgeDeepViewScreen> createState() =>
      _KnowledgeDeepViewScreenState();
}

class _KnowledgeDeepViewScreenState
    extends ConsumerState<KnowledgeDeepViewScreen> {
  final _searchController = TextEditingController();
  KnowledgeTab _tab = KnowledgeTab.owned;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _startSearch(String query) {
    final topic = query.trim();
    if (topic.isEmpty) return;
    FocusScope.of(context).unfocus();
    ref.read(acquireSearchControllerProvider.notifier).search(topic);
  }

  Future<void> _openIntake() {
    final controller = ref.read(knowledgeLibraryControllerProvider.notifier);
    return showQuickIntakeSheet(
      context,
      onCreate: controller.createItem,
      // Camera barcode scanning is mobile-only (Doc 09 v3.8; local review
      // round 1): macOS has no camera entitlement and Windows no scanner
      // implementation, so desktop shows typed ISBN entry only.
      canScanIsbn: ref.read(platformCapabilitiesProvider).isMobile,
    );
  }

  Future<void> _openConvert(KnowledgeItemView item) {
    final controller = ref.read(knowledgeLibraryControllerProvider.notifier);
    return showConvertActionSheet(
      context,
      itemTitle: item.title,
      onConvert:
          ({
            required ConvertTarget target,
            required String title,
            String? notes,
          }) => controller.convertExperiment(
            knowledgeItemId: item.id,
            target: target,
            title: title,
            notes: notes,
          ),
    );
  }

  Future<void> _openRegister() {
    final controller = ref.read(knowledgeLibraryControllerProvider.notifier);
    return showRegisterSubscriptionSheet(
      context,
      onRegister: controller.registerSubscription,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = KnowledgeStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final async = ref.watch(knowledgeLibraryControllerProvider);
    final today = ref.watch(knowledgeNowProvider);

    final body = switch (async) {
      AsyncLoading<KnowledgeLibraryState>() => _KnowledgeLoading(
        strings: strings,
      ),
      AsyncError<KnowledgeLibraryState>() => _KnowledgeError(
        strings: strings,
        onRetry: () => ref.invalidate(knowledgeLibraryControllerProvider),
      ),
      AsyncData<KnowledgeLibraryState>(:final value) => switch (value) {
        KnowledgeLibraryLoading() => _KnowledgeLoading(strings: strings),
        KnowledgeLibraryError() => _KnowledgeError(
          strings: strings,
          onRetry: () => ref.invalidate(knowledgeLibraryControllerProvider),
        ),
        final KnowledgeLibraryPopulated data => _dataView(
          data,
          offline: false,
          today: today,
          strings: strings,
        ),
        final KnowledgeLibraryOffline data => _dataView(
          data,
          offline: true,
          today: today,
          strings: strings,
        ),
      },
    };

    return Scaffold(
      backgroundColor: dark
          ? LifeOSTokens.surfacesCanvasDark
          : LifeOSTokens.surfacesCanvasLight,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceXl,
          ),
          children: [
            Text(strings.title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: LifeOSTokens.spaceXs),
            KnowledgeTabSwitch(
              selected: _tab,
              onSelect: (tab) => setState(() => _tab = tab),
              strings: strings,
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            body,
          ],
        ),
      ),
    );
  }

  Widget _dataView(
    KnowledgeLibraryData data, {
    required bool offline,
    required DateTime today,
    required KnowledgeStrings strings,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        switch (_tab) {
          KnowledgeTab.owned => _ownedTab(data, strings),
          KnowledgeTab.activeSubscriptions => _subscriptionsTab(
            data,
            today,
            strings,
          ),
          KnowledgeTab.valueSearch => _valueSearchTab(strings),
        },
      ],
    );
  }

  Widget _ownedTab(KnowledgeLibraryData data, KnowledgeStrings strings) {
    if (data.items.isEmpty) {
      return LifeOsSurface(
        child: EmptyStateView(
          title: strings.ownedEmptyTitle,
          message: strings.ownedEmptyMessage,
          actionLabel: strings.addItem,
          onAction: _openIntake,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in data.items) ...[
          OwnedItemCard(
            item: item,
            experiment: data.experimentFor(item.id),
            strings: strings,
            onConvert: () => _openConvert(item),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        LifeOsTextButton(label: strings.addItem, onPressed: _openIntake),
      ],
    );
  }

  Widget _subscriptionsTab(
    KnowledgeLibraryData data,
    DateTime today,
    KnowledgeStrings strings,
  ) {
    if (data.subscriptions.isEmpty) {
      return LifeOsSurface(
        child: EmptyStateView(
          title: strings.subscriptionsEmptyTitle,
          message: strings.subscriptionsEmptyMessage,
          actionLabel: strings.registerSubscription,
          onAction: _openRegister,
        ),
      );
    }
    final due = [
      for (final subscription in data.subscriptions)
        if (isRenewalAuditDue(
          today: today,
          nextRenewalDate: parseDateOnly(subscription.nextRenewalDate),
          usageMinutes30d: subscription.last30dUsageMin,
        ))
          subscription,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final subscription in due) ...[
          RenewalAuditCard(
            subscription: subscription,
            today: today,
            strings: strings,
            onQueueIncludedCourse: () => ref
                .read(knowledgeLibraryControllerProvider.notifier)
                .queueIncludedCourse(subscription),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        for (final subscription in data.subscriptions) ...[
          SubscriptionCard(subscription: subscription, strings: strings),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        LifeOsTextButton(
          label: strings.registerSubscription,
          onPressed: _openRegister,
        ),
      ],
    );
  }

  Widget _valueSearchTab(KnowledgeStrings strings) {
    final theme = Theme.of(context);
    final searchState = ref.watch(acquireSearchControllerProvider);
    final result = switch (searchState) {
      AcquireSearchIdle() => Text(
        strings.valueSearchHint,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: LifeOsTheme.secondaryText(theme.brightness),
        ),
      ),
      AcquireSearchLoading() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            strings.searching,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          const LoadingShimmer(height: LifeOSTokens.spaceXl * 3),
          const SizedBox(height: LifeOSTokens.spaceSm),
          const LoadingShimmer(),
        ],
      ),
      AcquireSearchReady(:final roi) => AcquisitionRoiCard(
        roi: roi,
        strings: strings,
      ),
      AcquireSearchError() => LifeOsSurface(
        child: ErrorStateView(
          title: strings.valueErrorTitle,
          message: strings.errorMessage,
          retryLabel: strings.retry,
          onRetry: () =>
              ref.read(acquireSearchControllerProvider.notifier).retry(),
        ),
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueSearchField(
          controller: _searchController,
          strings: strings,
          onSearch: _startSearch,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        result,
      ],
    );
  }
}

class _KnowledgeLoading extends StatelessWidget {
  const _KnowledgeLoading({required this.strings});

  final KnowledgeStrings strings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.loading,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(Theme.of(context).brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: LifeOSTokens.spaceXl),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(),
      ],
    );
  }
}

class _KnowledgeError extends StatelessWidget {
  const _KnowledgeError({required this.strings, required this.onRetry});

  final KnowledgeStrings strings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return LifeOsSurface(
      child: ErrorStateView(
        title: strings.errorTitle,
        message: strings.errorMessage,
        retryLabel: strings.retry,
        onRetry: onRetry,
      ),
    );
  }
}
