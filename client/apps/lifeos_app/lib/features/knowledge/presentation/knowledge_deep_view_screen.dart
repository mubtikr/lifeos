/// Knowledge Library Deep View (Doc 07 §6.3, Doc 01 §5-21.4, T-P3-02,
/// T-W5-01).
///
/// Insight Violet (#A78BFA) library with 3 clean sub-tabs — Owned, Active
/// Subscriptions and Before you buy (Search & compare) — with all five
/// mandatory states (Doc 01 §8-9): loading skeletons, empty, populated,
/// offline/cached and calm error, fully token-driven (Doc 01 §8-1).
///
/// Mobile renders stacked cards with bottom sheets for focused add/edit and
/// item details; desktop widths (≥ [knowledgeDesktopBreakpoint]) switch to a
/// library list + detail split pane, a centered search panel and a
/// Cmd/Ctrl+K quick-search shortcut.
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/knowledge/application/knowledge_controller.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_gateway.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_audit.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_routes.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/acquisition_roi_card.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/convert_action_sheet.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/edit_item_sheet.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/item_detail_panel.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_choice_chip.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_sheet_frame.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_skeleton.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_tab_switch.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/owned_item_card.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/quick_intake_sheet.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/register_subscription_sheet.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/renewal_audit_card.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/subscription_card.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/value_search_field.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Width at which the Knowledge Library splits into list + detail panes.
const double knowledgeDesktopBreakpoint = 900;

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
  static const double _contentMaxWidth = 1120;
  static const double _searchPanelMaxWidth = 760;

  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  final _screenFocus = FocusNode();
  final _librarySearch = TextEditingController();
  KnowledgeTab _tab = KnowledgeTab.owned;
  KnowledgeItemType? _filterType;
  KnowledgeSort _sort = KnowledgeSort.relevance;
  String? _selectedItemId;
  bool _syncingSubscriptions = false;
  String? _pendingPrefill;

  @override
  void initState() {
    super.initState();
    _librarySearch.addListener(_onLibrarySearchChanged);
  }

  @override
  void dispose() {
    _librarySearch.removeListener(_onLibrarySearchChanged);
    _librarySearch.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    _screenFocus.dispose();
    super.dispose();
  }

  void _onLibrarySearchChanged() {
    if (mounted) setState(() {});
  }

  void _showSnack(String message, {SnackBarAction? action}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  void _openValueSearch() {
    if (_tab != KnowledgeTab.valueSearch) {
      setState(() => _tab = KnowledgeTab.valueSearch);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  void _startSearch(String query) {
    final topic = query.trim();
    if (topic.isEmpty) return;
    if (_searchController.text != topic) _searchController.text = topic;
    _searchFocus.unfocus();
    ref.read(acquireSearchControllerProvider.notifier).search(topic);
  }

  void _prefillLastQuery(AcquireSearchState state) {
    if (state is! AcquireSearchIdle) return;
    final lastQuery = state.lastQuery.trim();
    if (lastQuery.isEmpty || _searchController.text.isNotEmpty) return;
    if (_pendingPrefill == lastQuery) return;
    _pendingPrefill = lastQuery;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_searchController.text.isEmpty) {
        _searchController.text = _pendingPrefill ?? '';
      }
      _pendingPrefill = null;
    });
  }

  void _runExample(String query) {
    _searchController.text = query;
    _startSearch(query);
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(acquireSearchControllerProvider.notifier).resetToIdle();
    _searchFocus.requestFocus();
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

  Future<void> _openEditItem(KnowledgeItemView item) async {
    final controller = ref.read(knowledgeLibraryControllerProvider.notifier);
    final strings = KnowledgeStrings.of(context);
    await showEditItemSheet(
      context,
      item: item,
      onSave: ({required title, required topics, author}) async {
        final trimmedAuthor = author?.trim() ?? '';
        final ok = await controller.updateItem(
          item.id,
          title: title,
          topics: topics,
          author: trimmedAuthor,
        );
        if (ok && mounted) _showSnack(strings.savedSnack);
        return ok;
      },
    );
  }

  Future<void> _updateProgress(KnowledgeItemView item, int pct) async {
    final strings = KnowledgeStrings.of(context);
    final ok = await ref
        .read(knowledgeLibraryControllerProvider.notifier)
        .updateProgress(item.id, pct);
    if (!mounted || ok) return;
    _showSnack(strings.progressUpdateFailed);
  }

  Future<void> _confirmDelete(KnowledgeItemView item) async {
    final strings = KnowledgeStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.deleteConfirmTitle(item.title)),
        content: Text(strings.deleteConfirmMessage),
        actions: [
          TextButton(
            key: const ValueKey<String>('delete-confirm-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          TextButton(
            key: const ValueKey<String>('delete-confirm-action'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.deleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final ok = await ref
        .read(knowledgeLibraryControllerProvider.notifier)
        .deleteItem(item.id);
    if (!mounted) return;
    if (!ok) {
      _showSnack(strings.deleteFailed);
      return;
    }
    if (_selectedItemId == item.id) {
      setState(() => _selectedItemId = null);
    }
    _showSnack(
      strings.deletedSnack,
      action: SnackBarAction(label: strings.undo, onPressed: _undoDelete),
    );
  }

  Future<void> _undoDelete() async {
    final strings = KnowledgeStrings.of(context);
    final ok = await ref
        .read(knowledgeLibraryControllerProvider.notifier)
        .undoDelete();
    if (!mounted) return;
    if (!ok) _showSnack(strings.undoFailed);
  }

  Future<void> _openDetails(
    KnowledgeLibraryData data,
    KnowledgeItemView item,
  ) async {
    if (MediaQuery.sizeOf(context).width >= knowledgeDesktopBreakpoint) {
      setState(() => _selectedItemId = item.id);
      return;
    }
    final strings = KnowledgeStrings.of(context);
    final controller = ref.read(knowledgeLibraryControllerProvider.notifier);
    await showKnowledgeSheet<void>(
      context,
      builder: (sheetContext) => Consumer(
        builder: (context, ref, _) {
          final state = ref.watch(knowledgeLibraryControllerProvider).value;
          final liveData = state is KnowledgeLibraryData ? state : data;
          var liveItem = item;
          for (final candidate in liveData.items) {
            if (candidate.id == item.id) {
              liveItem = candidate;
              break;
            }
          }
          return ItemDetailView(
            item: liveItem,
            experiments: liveData.experimentsFor(item.id),
            strings: strings,
            onLoadChunks: controller.loadChunks,
            onAddChunk: controller.addChunk,
            onEdit: () {
              Navigator.of(sheetContext).pop();
              _openEditItem(liveItem);
            },
            onConvert: () {
              Navigator.of(sheetContext).pop();
              _openConvert(liveItem);
            },
            onDelete: () {
              Navigator.of(sheetContext).pop();
              _confirmDelete(liveItem);
            },
            onProgressChanged: (pct) => _updateProgress(liveItem, pct),
            onClose: () => Navigator.of(sheetContext).pop(),
          );
        },
      ),
    );
  }

  Future<void> _openRegisterSubscription() {
    final controller = ref.read(knowledgeLibraryControllerProvider.notifier);
    final today = ref.read(knowledgeNowProvider);
    return showRegisterSubscriptionSheet(
      context,
      today: today,
      onRegister: controller.registerSubscription,
    );
  }

  Future<void> _openEditSubscription(
    KnowledgeSubscriptionView subscription,
  ) async {
    final controller = ref.read(knowledgeLibraryControllerProvider.notifier);
    final strings = KnowledgeStrings.of(context);
    final today = ref.read(knowledgeNowProvider);
    await showEditSubscriptionSheet(
      context,
      subscription: subscription,
      today: today,
      onSave:
          ({
            required providerName,
            required cost,
            required currency,
            required billingCycle,
            required clearNextRenewalDate,
            nextRenewalDate,
          }) async {
            final ok = await controller.updateSubscription(
              subscription.id,
              providerName: providerName,
              cost: cost,
              currency: currency,
              billingCycle: billingCycle,
              nextRenewalDate: nextRenewalDate,
              clearNextRenewalDate: clearNextRenewalDate,
            );
            if (ok && mounted) _showSnack(strings.subscriptionUpdatedSnack);
            return ok;
          },
    );
  }

  Future<void> _confirmCancelSubscription(
    KnowledgeSubscriptionView subscription,
  ) async {
    final strings = KnowledgeStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          strings.cancelSubscriptionConfirmTitle(subscription.providerName),
        ),
        content: Text(strings.cancelSubscriptionConfirmMessage),
        actions: [
          TextButton(
            key: const ValueKey<String>('cancel-subscription-dismiss'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          TextButton(
            key: const ValueKey<String>('cancel-subscription-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.cancelSubscriptionConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final ok = await ref
        .read(knowledgeLibraryControllerProvider.notifier)
        .cancelSubscription(subscription.id);
    if (!mounted) return;
    _showSnack(
      ok ? strings.subscriptionUpdatedSnack : strings.subscriptionUpdateFailed,
    );
  }

  Future<void> _syncSubscriptions() async {
    if (_syncingSubscriptions) return;
    setState(() => _syncingSubscriptions = true);
    final result = await ref
        .read(knowledgeLibraryControllerProvider.notifier)
        .syncSubscriptions();
    if (!mounted) return;
    setState(() => _syncingSubscriptions = false);
    final strings = KnowledgeStrings.of(context);
    if (result == null) {
      _showSnack(strings.syncFailed);
    } else {
      _showSnack(strings.syncSuccess(result.detected, result.created));
    }
  }

  Future<void> _copyLink(String url) async {
    final strings = KnowledgeStrings.of(context);
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    _showSnack(strings.linkCopied);
  }

  Future<void> _addCandidateToLibrary({
    required String title,
    required String url,
    required String query,
    required KnowledgeItemType itemType,
  }) async {
    final strings = KnowledgeStrings.of(context);
    final topic = query.trim();
    final ok = await ref
        .read(knowledgeLibraryControllerProvider.notifier)
        .createItem(
          title: title,
          itemType: itemType,
          url: url.isEmpty ? null : url,
          topics: topic.isEmpty ? null : [topic],
        );
    if (!mounted) return;
    _showSnack(ok ? strings.addedToLibrarySnack : strings.addToLibraryFailed);
  }

  void _clearLibraryFilters() {
    _librarySearch.clear();
    setState(() => _filterType = null);
  }

  List<KnowledgeItemView> _visibleItems(List<KnowledgeItemView> items) {
    final query = _librarySearch.text.trim().toLowerCase();
    final filtered = items.where((item) {
      if (_filterType != null && item.itemType != _filterType) return false;
      if (query.isEmpty) return true;
      if (item.title.toLowerCase().contains(query)) return true;
      if ((item.author ?? '').toLowerCase().contains(query)) return true;
      return item.topics.any((topic) => topic.toLowerCase().contains(query));
    });
    return sortKnowledgeItems(filtered, _sort);
  }

  @override
  Widget build(BuildContext context) {
    final strings = KnowledgeStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final async = ref.watch(knowledgeLibraryControllerProvider);
    final today = ref.watch(knowledgeNowProvider);
    final data = switch (async) {
      AsyncData<KnowledgeLibraryState>(:final value)
          when value is KnowledgeLibraryData =>
        value,
      _ => null,
    };

    Future<void> refresh() =>
        ref.read(knowledgeLibraryControllerProvider.notifier).refresh();

    final body = switch (async) {
      AsyncLoading<KnowledgeLibraryState>() => _KnowledgeLoading(
        strings: strings,
      ),
      AsyncError<KnowledgeLibraryState>() => _KnowledgeError(
        strings: strings,
        onRetry: refresh,
      ),
      AsyncData<KnowledgeLibraryState>(:final value) => switch (value) {
        KnowledgeLibraryLoading() => _KnowledgeLoading(strings: strings),
        KnowledgeLibraryError() => _KnowledgeError(
          strings: strings,
          onRetry: refresh,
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

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _openValueSearch,
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _openValueSearch,
      },
      child: Focus(
        focusNode: _screenFocus,
        autofocus: true,
        child: Scaffold(
          backgroundColor: dark
              ? LifeOSTokens.surfacesCanvasDark
              : LifeOSTokens.surfacesCanvasLight,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= knowledgeDesktopBreakpoint;
                return RefreshIndicator(
                  onRefresh: refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      LifeOSTokens.spaceSm,
                      LifeOSTokens.spaceSm,
                      LifeOSTokens.spaceSm,
                      LifeOSTokens.spaceXl,
                    ),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: _contentMaxWidth,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _header(
                                strings: strings,
                                theme: theme,
                                data: data,
                                onRefresh: refresh,
                              ),
                              if (_tab != KnowledgeTab.valueSearch) ...[
                                const SizedBox(height: LifeOSTokens.spaceSm),
                                _searchEntry(strings),
                              ],
                              const SizedBox(height: LifeOSTokens.spaceSm),
                              KnowledgeTabSwitch(
                                selected: _tab,
                                onSelect: (tab) => setState(() => _tab = tab),
                                strings: strings,
                              ),
                              const SizedBox(height: LifeOSTokens.spaceSm),
                              if (wide && _tab == KnowledgeTab.valueSearch)
                                Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: _searchPanelMaxWidth,
                                    ),
                                    child: body,
                                  ),
                                )
                              else
                                body,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _header({
    required KnowledgeStrings strings,
    required ThemeData theme,
    required KnowledgeLibraryData? data,
    required Future<void> Function() onRefresh,
  }) {
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(strings.title, style: theme.textTheme.headlineSmall),
              if (data != null) ...[
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  strings.libraryCounts(
                    data.items.length,
                    data.subscriptions.length,
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(color: secondary),
                ),
              ],
            ],
          ),
        ),
        IconButton(
          key: const ValueKey<String>('knowledge-refresh'),
          tooltip: strings.refreshTooltip,
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  Widget _searchEntry(KnowledgeStrings strings) {
    final theme = Theme.of(context);
    return LifeOsSurface(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey<String>('knowledge-search-entry'),
          borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
          onTap: _openValueSearch,
          child: Padding(
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            child: Row(
              children: [
                const Icon(
                  Icons.search,
                  color: LifeOSTokens.pillarKnowledge,
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: Text(
                    strings.searchAndCompare,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                const Icon(
                  Icons.arrow_forward,
                  size: LifeOSTokens.spaceMd,
                  color: LifeOSTokens.pillarKnowledge,
                ),
              ],
            ),
          ),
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
    final wide = MediaQuery.sizeOf(context).width >= knowledgeDesktopBreakpoint;
    final content = switch (_tab) {
      KnowledgeTab.owned => _ownedTab(data, strings, wide: wide),
      KnowledgeTab.activeSubscriptions => _subscriptionsTab(
        data,
        today,
        strings,
      ),
      KnowledgeTab.valueSearch => _valueSearchTab(strings),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        content,
      ],
    );
  }

  Widget _ownedTab(
    KnowledgeLibraryData data,
    KnowledgeStrings strings, {
    required bool wide,
  }) {
    final controller = ref.read(knowledgeLibraryControllerProvider.notifier);
    if (data.items.isEmpty) {
      return LifeOsSurface(
        key: const ValueKey<String>('owned-empty'),
        child: EmptyStateView(
          title: strings.ownedEmptyTitle,
          message: strings.ownedEmptyMessage,
          actionLabel: strings.addItem,
          onAction: _openIntake,
        ),
      );
    }
    final visible = _visibleItems(data.items);
    final controls = _ownedControls(strings);
    if (visible.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          controls,
          const SizedBox(height: LifeOSTokens.spaceSm),
          LifeOsSurface(
            key: const ValueKey<String>('owned-no-matches'),
            child: EmptyStateView(
              title: strings.noMatchesTitle,
              message: strings.noMatchesMessage,
              actionLabel: strings.clearFilters,
              onAction: _clearLibraryFilters,
            ),
          ),
        ],
      );
    }
    var selectedId = _selectedItemId;
    if (selectedId == null || !visible.any((item) => item.id == selectedId)) {
      selectedId = visible.first.id;
    }
    final selectedItem = selectedId;
    final list = <Widget>[
      controls,
      const SizedBox(height: LifeOSTokens.spaceSm),
      for (final item in visible) ...[
        OwnedItemCard(
          item: item,
          experiment: data.experimentFor(item.id),
          strings: strings,
          onConvert: () => _openConvert(item),
          onOpen: () => _openDetails(data, item),
          onEdit: () => _openEditItem(item),
          onDelete: () => _confirmDelete(item),
          onProgressChanged: (pct) => _updateProgress(item, pct),
          selected: wide && item.id == selectedId,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
      ],
      LifeOsTextButton(
        key: const ValueKey<String>('add-item-action'),
        label: strings.addItem,
        onPressed: _openIntake,
      ),
    ];
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: list,
      );
    }
    var detailItem = visible.first;
    for (final item in visible) {
      if (item.id == selectedItem) {
        detailItem = item;
        break;
      }
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: list,
          ),
        ),
        const SizedBox(width: LifeOSTokens.spaceSm),
        Expanded(
          flex: 4,
          child: LifeOsSurface(
            key: const ValueKey<String>('owned-detail-pane'),
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            child: ItemDetailView(
              key: ValueKey<String>('owned-detail-${detailItem.id}'),
              item: detailItem,
              experiments: data.experimentsFor(detailItem.id),
              strings: strings,
              onLoadChunks: controller.loadChunks,
              onAddChunk: controller.addChunk,
              onEdit: () => _openEditItem(detailItem),
              onConvert: () => _openConvert(detailItem),
              onDelete: () => _confirmDelete(detailItem),
              onProgressChanged: (pct) => _updateProgress(detailItem, pct),
            ),
          ),
        ),
      ],
    );
  }

  Widget _ownedControls(KnowledgeStrings strings) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey<String>('library-search-field'),
          controller: _librarySearch,
          textInputAction: TextInputAction.search,
          style: theme.textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: strings.librarySearchHint,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _librarySearch.text.isEmpty
                ? null
                : IconButton(
                    key: const ValueKey<String>('library-search-clear'),
                    tooltip: strings.clearSearch,
                    icon: const Icon(Icons.close),
                    onPressed: _librarySearch.clear,
                  ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
            ),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Semantics(
          container: true,
          label: strings.filterLabel,
          child: Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              KnowledgeChoiceChip(
                key: const ValueKey<String>('library-filter-all'),
                label: strings.filterAll,
                selected: _filterType == null,
                onTap: () => setState(() => _filterType = null),
              ),
              for (final type in KnowledgeItemType.values)
                KnowledgeChoiceChip(
                  key: ValueKey<String>('library-filter-${type.name}'),
                  label: strings.itemTypeLabel(type),
                  selected: _filterType == type,
                  onTap: () => setState(() => _filterType = type),
                ),
            ],
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: _sortMenu(strings),
        ),
      ],
    );
  }

  Widget _sortMenu(KnowledgeStrings strings) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return PopupMenuButton<KnowledgeSort>(
      key: const ValueKey<String>('library-sort-menu'),
      tooltip: strings.sortLabel,
      initialValue: _sort,
      onSelected: (sort) => setState(() => _sort = sort),
      itemBuilder: (context) => [
        for (final sort in KnowledgeSort.values)
          PopupMenuItem<KnowledgeSort>(
            key: ValueKey<String>('library-sort-${sort.name}'),
            value: sort,
            child: Text(strings.sortOption(sort)),
          ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: LifeOSTokens.spaceTouchTarget,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
            border: Border.all(color: border),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: LifeOSTokens.spaceSm,
              vertical: LifeOSTokens.spaceXs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.sort, size: LifeOSTokens.spaceMd),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Flexible(
                  child: Text(
                    '${strings.sortLabel}: ${strings.sortOption(_sort)}',
                    style: theme.textTheme.labelLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _subscriptionsTab(
    KnowledgeLibraryData data,
    DateTime today,
    KnowledgeStrings strings,
  ) {
    final controller = ref.read(knowledgeLibraryControllerProvider.notifier);
    final syncButton = LifeOsTextButton(
      key: const ValueKey<String>('subscriptions-sync'),
      label: _syncingSubscriptions ? strings.syncing : strings.syncAction,
      onPressed: _syncingSubscriptions ? null : _syncSubscriptions,
    );
    if (data.subscriptions.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LifeOsSurface(
            key: const ValueKey<String>('subscriptions-empty'),
            child: EmptyStateView(
              title: strings.subscriptionsEmptyTitle,
              message: strings.subscriptionsEmptyMessage,
              actionLabel: strings.registerSubscription,
              onAction: _openRegisterSubscription,
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Align(alignment: AlignmentDirectional.centerStart, child: syncButton),
        ],
      );
    }
    final due = [
      for (final subscription in data.subscriptions)
        if (subscription.active &&
            isRenewalAuditDue(
              today: today,
              nextRenewalDate: parseDateOnly(subscription.nextRenewalDate),
              usageMinutes30d: subscription.last30dUsageMin,
            ))
          subscription,
    ];
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            syncButton,
            LifeOsTextButton(
              key: const ValueKey<String>('subscriptions-register'),
              label: strings.registerSubscription,
              onPressed: _openRegisterSubscription,
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        for (final subscription in due) ...[
          RenewalAuditCard(
            key: ValueKey<String>('renewal-audit-${subscription.id}'),
            subscription: subscription,
            today: today,
            strings: strings,
            onQueueIncludedCourse: () =>
                controller.queueIncludedCourse(subscription),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        for (final subscription in data.subscriptions) ...[
          SubscriptionCard(
            subscription: subscription,
            strings: strings,
            onLoadCatalog: controller.loadCatalog,
            onAddCourse: (course) =>
                controller.queueIncludedCourse(subscription, course: course),
            onEdit: () => _openEditSubscription(subscription),
            onMarkCancelled: subscription.active
                ? () => _confirmCancelSubscription(subscription)
                : null,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
      ],
    );
    final wide = MediaQuery.sizeOf(context).width >= knowledgeDesktopBreakpoint;
    if (!wide) return content;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _searchPanelMaxWidth),
        child: content,
      ),
    );
  }

  Widget _valueSearchTab(KnowledgeStrings strings) {
    final searchState = ref.watch(acquireSearchControllerProvider);
    ref.listen<AcquireSearchState>(
      acquireSearchControllerProvider,
      (_, next) => _prefillLastQuery(next),
    );
    _prefillLastQuery(searchState);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueSearchField(
          controller: _searchController,
          strings: strings,
          onSearch: _startSearch,
          focusNode: _searchFocus,
          searching: searchState is AcquireSearchLoading,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        switch (searchState) {
          AcquireSearchIdle() => _searchIdle(strings),
          final AcquireSearchLoading loading => _searchLoading(
            strings,
            loading.query,
          ),
          AcquireSearchReady(:final roi) => AcquisitionRoiCard(
            roi: roi,
            strings: strings,
            onCopyLink: _copyLink,
            onAddFreeOption: (option) => _addCandidateToLibrary(
              title: option.title,
              url: option.url,
              query: roi.queryTopic,
              itemType: KnowledgeItemType.article,
            ),
            onAddPaidOption: (option) => _addCandidateToLibrary(
              title: option.title,
              url: option.url,
              query: roi.queryTopic,
              itemType: KnowledgeItemType.course,
            ),
          ),
          AcquireSearchNoResults(:final query) => _searchNoResults(
            strings,
            query,
          ),
          final AcquireSearchError error => _searchError(strings, error.kind),
        },
      ],
    );
    return content;
  }

  Widget _searchIdle(KnowledgeStrings strings) {
    final theme = Theme.of(context);
    final steps = strings.waterfallSteps;
    return LifeOsSurface(
      key: const ValueKey<String>('value-idle'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(strings.searchAndCompare, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(strings.valueSearchHint, style: theme.textTheme.bodyMedium),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.waterfallExplanation,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          for (var i = 0; i < steps.length; i++)
            _SearchStep(number: i + 1, label: steps[i]),
          const SizedBox(height: LifeOSTokens.spaceSm),
          _exampleChips(strings),
        ],
      ),
    );
  }

  Widget _searchLoading(KnowledgeStrings strings, String query) {
    final theme = Theme.of(context);
    final stages = strings.searchStages;
    return LifeOsSurface(
      key: const ValueKey<String>('value-loading'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(strings.searching, style: theme.textTheme.bodyMedium),
          if (query.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(query, style: theme.textTheme.titleSmall),
          ],
          const SizedBox(height: LifeOSTokens.spaceSm),
          for (var i = 0; i < stages.length; i++)
            _SearchStep(
              number: i + 1,
              label: stages[i],
              muted: i != 0,
            ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          const KnowledgeSkeleton(height: 96),
          const SizedBox(height: LifeOSTokens.spaceXs),
          const KnowledgeSkeleton(height: 72),
        ],
      ),
    );
  }

  Widget _searchNoResults(KnowledgeStrings strings, String query) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LifeOsSurface(
          key: const ValueKey<String>('value-no-results'),
          child: EmptyStateView(
            title: strings.noResultsTitle(query),
            message: strings.noResultsMessage,
            actionLabel: strings.clearSearch,
            onAction: _clearSearch,
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [_exampleChips(strings)],
          ),
        ),
      ],
    );
  }

  Widget _searchError(KnowledgeStrings strings, KnowledgeFailureKind kind) {
    final retryable = kind != KnowledgeFailureKind.validation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LifeOsSurface(
          key: ValueKey<String>('value-error-${kind.name}'),
          child: ErrorStateView(
            title: strings.searchErrorTitle(kind),
            message: strings.searchErrorMessage(kind),
            retryLabel: retryable ? strings.retry : null,
            onRetry: retryable
                ? () =>
                      ref.read(acquireSearchControllerProvider.notifier).retry()
                : null,
          ),
        ),
        if (!retryable) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LifeOsTextButton(
              key: const ValueKey<String>('value-error-clear'),
              label: strings.clearSearch,
              onPressed: _clearSearch,
            ),
          ),
        ],
      ],
    );
  }

  Widget _exampleChips(KnowledgeStrings strings) {
    final theme = Theme.of(context);
    final examples = strings.exampleQueries;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.examplesLabel,
          style: theme.textTheme.labelLarge?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            for (var i = 0; i < examples.length; i++)
              KnowledgeChoiceChip(
                key: ValueKey<String>('value-example-$i'),
                label: examples[i],
                selected: false,
                onTap: () => _runExample(examples[i]),
              ),
          ],
        ),
      ],
    );
  }
}

class _SearchStep extends StatelessWidget {
  const _SearchStep({
    required this.number,
    required this.label,
    this.muted = false,
  });

  final int number;
  final String label;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    const accent = LifeOSTokens.pillarKnowledge;
    final surface = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final textColor = muted
        ? LifeOsTheme.mutedText(theme.brightness)
        : LifeOsTheme.secondaryText(theme.brightness);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: LifeOSTokens.spaceXs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: LifeOSTokens.spaceXl,
            height: LifeOSTokens.spaceXl,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: muted
                  ? surface
                  : accent.withValues(alpha: LifeOSTokens.pillarTintAlpha),
              shape: BoxShape.circle,
              border: Border.all(color: muted ? surface : accent),
            ),
            child: Text(
              '$number',
              style: theme.textTheme.labelSmall?.copyWith(
                color: muted ? textColor : accent,
              ),
            ),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                top: LifeOSTokens.spaceXs,
              ),
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(color: textColor),
              ),
            ),
          ),
        ],
      ),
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
        const KnowledgeSkeleton(height: 96),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const KnowledgeSkeleton(height: 72),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const KnowledgeSkeleton(height: 72),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const KnowledgeSkeleton(height: 72),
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
