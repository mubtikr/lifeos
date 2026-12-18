/// Memory Inspector screen (TASK-406, T-W7-02; Doc 07 §6.5-53, Doc 01 §8).
///
/// Master-detail redesign with inline refresh (list, scroll and focus stay
/// mounted), debounced local/server search, pagination, facets, source
/// provenance and supersession chains, undoable delete, bulk actions on
/// desktop, Arabic-Indic digit input, 422 classification (validation vs core
/// budget) and localized server messages. Mobile is a single column with a
/// detail sheet; desktop is a filter rail + list + detail pane with keyboard
/// shortcuts. Fully token-driven and RTL-safe.
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/settings/memory_inspector/application/memory_inspector_controller.dart';
import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:lifeos_app/features/settings/memory_inspector/l10n/memory_inspector_strings.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/widgets/fact_card.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/widgets/memory_budget_meter.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/widgets/memory_detail_panel.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/widgets/scope_filter_chips.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Memory Inspector screen.
class MemoryInspectorScreen extends ConsumerStatefulWidget {
  /// Creates the Memory Inspector screen.
  const MemoryInspectorScreen({super.key});

  /// Route path (registered in `core/router/app_router.dart`).
  static const String routePath = '/settings/memory';

  @override
  ConsumerState<MemoryInspectorScreen> createState() =>
      _MemoryInspectorScreenState();
}

class _EditMemoryResult {
  const _EditMemoryResult({
    required this.text,
    required this.pillarKey,
    required this.importance,
  });

  final String text;
  final String? pillarKey;
  final String importance;
}

class _MemoryInspectorScreenState extends ConsumerState<MemoryInspectorScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode(debugLabel: 'memory-search');
  final _listController = ScrollController();

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    _listController.dispose();
    super.dispose();
  }

  MemoryInspectorController get _controller =>
      ref.read(memoryInspectorControllerProvider.notifier);

  MemoryInspectorData? get _data {
    final value = ref.read(memoryInspectorControllerProvider).value;
    return value is MemoryInspectorData ? value : null;
  }

  MemoryFactView? _factById(MemoryInspectorData? data, String? id) {
    if (data == null || id == null) return null;
    for (final fact in data.facts) {
      if (fact.id == id) return fact;
    }
    return null;
  }

  String? _successorText(MemoryInspectorData data, MemoryFactView fact) {
    final id = fact.supersededBy;
    if (id == null) return null;
    final direct = _factById(data, id);
    if (direct != null) return direct.factText;
    final chain = data.history?.chain ?? const <MemoryHistoryEntry>[];
    for (final entry in chain) {
      if (entry.id == id && entry.factText.trim().isNotEmpty) {
        return entry.factText.trim();
      }
    }
    return null;
  }

  void _showSnack(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 6),
          action: action,
        ),
      );
  }

  String _failureMessage(
    MemoryActionOutcome outcome, {
    required String fallback,
  }) {
    final strings = MemoryInspectorStrings.of(context);
    if (outcome == MemoryActionOutcome.coreBudget) {
      return strings.coreBudgetError;
    }
    final failure = _controller.lastFailure;
    if (failure != null &&
        (failure.code != null || failure.serverDetail != null)) {
      return strings.serverMessage(
        code: failure.code,
        detail: failure.serverDetail,
      );
    }
    return fallback;
  }

  Future<void> _togglePin(MemoryFactView fact) async {
    final strings = MemoryInspectorStrings.of(context);
    final outcome = await _controller.togglePin(fact);
    if (!mounted || outcome == MemoryActionOutcome.ok) return;
    var message = _failureMessage(outcome, fallback: strings.pinFailed);
    if (outcome == MemoryActionOutcome.coreBudget) {
      final data = _data;
      if (data != null && data.budget.limitTokens > 0) {
        final budget = strings.budget(
          data.budget.usedTokens,
          data.budget.limitTokens,
        );
        message = '$message\n$budget';
      }
    }
    _showSnack(message);
  }

  Future<void> _editFact(MemoryFactView fact) async {
    final strings = MemoryInspectorStrings.of(context);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _EditMemoryDialog(
        fact: fact,
        strings: strings,
        onSubmit: (result) async {
          final outcome = await _controller.editMemory(
            fact: fact,
            text: result.text,
            pillarKey: result.pillarKey,
            importance: result.importance,
          );
          if (outcome == MemoryActionOutcome.ok) return null;
          if (outcome == MemoryActionOutcome.coreBudget) {
            return strings.coreBudgetError;
          }
          if (outcome == MemoryActionOutcome.validation) {
            final failure = _controller.lastFailure;
            return strings.serverMessage(
              code: failure?.code,
              detail: failure?.serverDetail,
            );
          }
          return strings.editFailed;
        },
      ),
    );
    if (!mounted || saved != true) return;
    _showSnack(strings.editSaved);
  }

  Future<bool?> _confirmDialog({
    required String title,
    required String body,
    required String confirmLabel,
    required String confirmKey,
    required String cancelLabel,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(cancelLabel),
          ),
          TextButton(
            key: ValueKey<String>(confirmKey),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  Future<void> _restoreFact(MemoryFactView fact) async {
    final strings = MemoryInspectorStrings.of(context);
    final outcome = await _controller.restoreMemory(fact.id, fallback: fact);
    if (!mounted) return;
    if (outcome == MemoryActionOutcome.ok) {
      _showSnack(strings.restoredSnack);
    } else {
      _showSnack(
        _failureMessage(outcome, fallback: strings.restoreFailed),
      );
    }
  }

  Future<void> _deleteFact(MemoryFactView fact) async {
    final strings = MemoryInspectorStrings.of(context);
    final confirmed = await _confirmDialog(
      title: strings.deleteDialogTitle,
      body: strings.deleteDialogBody,
      confirmLabel: strings.deleteConfirm,
      confirmKey: 'memory-delete-confirm',
      cancelLabel: strings.cancel,
    );
    if (confirmed != true || !mounted) return;
    final outcome = await _controller.deleteMemory(fact.id);
    if (!mounted) return;
    if (outcome == MemoryActionOutcome.ok) {
      _showSnack(
        strings.deletedSnack,
        action: SnackBarAction(
          label: strings.undo,
          onPressed: () => _restoreFact(fact),
        ),
      );
      return;
    }
    _showSnack(_failureMessage(outcome, fallback: strings.deleteFailed));
  }

  Future<void> _bulkAction(MemoryBulkAction action) async {
    final strings = MemoryInspectorStrings.of(context);
    final data = _data;
    final count = data?.bulkSelection.length ?? 0;
    if (count == 0) return;
    if (action == MemoryBulkAction.delete) {
      final confirmed = await _confirmDialog(
        title: strings.bulkDeleteTitle,
        body: strings.bulkDeleteBody(count),
        confirmLabel: strings.bulkDelete,
        confirmKey: 'memory-bulk-delete-confirm',
        cancelLabel: strings.cancel,
      );
      if (confirmed != true || !mounted) return;
    }
    final outcome = await _controller.bulkAction(action);
    if (!mounted) return;
    if (outcome == MemoryActionOutcome.ok) {
      _showSnack(strings.bulkDone(count));
    } else {
      _showSnack(_failureMessage(outcome, fallback: strings.bulkFailed));
    }
  }

  void _openDetail(MemoryFactView fact) {
    _controller.select(fact.id);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => Consumer(
        builder: (context, ref, _) {
          final strings = MemoryInspectorStrings.of(context);
          final async = ref.watch(memoryInspectorControllerProvider);
          final value = async.value;
          final data = value is MemoryInspectorData ? value : null;
          final current = _factById(data, fact.id) ?? fact;
          void close() => Navigator.of(sheetContext).pop();
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: MemoryDetailPanel(
              fact: current,
              strings: strings,
              history: data?.history,
              historyLoading: data?.historyLoading ?? false,
              historyUnavailable: data?.historyUnavailable ?? false,
              successorText: data == null
                  ? null
                  : _successorText(data, current),
              onClose: close,
              onPin: () {
                close();
                _togglePin(current);
              },
              onEdit: () {
                close();
                _editFact(current);
              },
              onDelete: () {
                close();
                _deleteFact(current);
              },
            ),
          );
        },
      ),
    ).whenComplete(() {
      if (mounted) _controller.select(null);
    });
  }

  void _moveSelection(int delta) {
    final data = _data;
    if (data == null || data.facts.isEmpty) return;
    final currentIndex = data.facts.indexWhere(
      (fact) => fact.id == data.selectedId,
    );
    final nextIndex = (currentIndex + delta).clamp(0, data.facts.length - 1);
    final next = data.facts[nextIndex];
    if (next.id != data.selectedId) _controller.select(next.id);
  }

  MemoryFactView? _selectedFact() {
    final data = _data;
    return _factById(data, data?.selectedId);
  }

  void _handleSlash() => _searchFocus.requestFocus();

  void _handleEscape() {
    if (_searchFocus.hasFocus) {
      _searchFocus.unfocus();
      return;
    }
    final data = _data;
    if (data != null && data.bulkMode) {
      _controller.setBulkMode(false);
      return;
    }
    if (data?.selectedId != null) _controller.select(null);
  }

  void _handlePinShortcut() {
    final fact = _selectedFact();
    if (fact != null) _togglePin(fact);
  }

  void _handleEditShortcut() {
    final fact = _selectedFact();
    if (fact != null) _editFact(fact);
  }

  void _handleDeleteShortcut() {
    final fact = _selectedFact();
    if (fact != null) _deleteFact(fact);
  }

  @override
  Widget build(BuildContext context) {
    final strings = MemoryInspectorStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final async = ref.watch(memoryInspectorControllerProvider);
    final caps = ref.watch(platformCapabilitiesProvider);

    void retry() => _controller.refresh();

    final body = switch (async) {
      AsyncLoading<MemoryInspectorState>() => _LoadingView(strings: strings),
      AsyncError<MemoryInspectorState>() => _ErrorView(
        strings: strings,
        onRetry: retry,
      ),
      AsyncData<MemoryInspectorState>(:final value) => switch (value) {
        MemoryInspectorLoading() => _LoadingView(strings: strings),
        MemoryInspectorError() => _ErrorView(strings: strings, onRetry: retry),
        final MemoryInspectorPopulated data =>
          caps.isDesktop
              ? _desktopBody(
                  data,
                  offline: false,
                  strings: strings,
                  theme: theme,
                )
              : _mobileBody(
                  data,
                  offline: false,
                  strings: strings,
                  theme: theme,
                ),
        final MemoryInspectorOffline data =>
          caps.isDesktop
              ? _desktopBody(
                  data,
                  offline: true,
                  strings: strings,
                  theme: theme,
                )
              : _mobileBody(
                  data,
                  offline: true,
                  strings: strings,
                  theme: theme,
                ),
      },
    };

    return Scaffold(
      backgroundColor: dark
          ? LifeOSTokens.surfacesCanvasDark
          : LifeOSTokens.surfacesCanvasLight,
      appBar: AppBar(title: Text(strings.title)),
      body: SafeArea(child: body),
    );
  }

  Widget _searchField(
    MemoryInspectorStrings strings,
    ThemeData theme, {
    bool desktop = false,
  }) {
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final dark = theme.brightness == Brightness.dark;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final fill = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    return TextField(
      key: const ValueKey<String>('memory-search-field'),
      controller: _searchController,
      focusNode: _searchFocus,
      textInputAction: TextInputAction.search,
      onChanged: _controller.search,
      onSubmitted: _controller.searchNow,
      style: theme.textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: strings.searchHint,
        hintStyle: theme.textTheme.bodyMedium?.copyWith(
          color: LifeOsTheme.mutedText(theme.brightness),
        ),
        prefixIcon: Icon(Icons.search, color: secondary),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                key: const ValueKey<String>('memory-search-clear'),
                tooltip: strings.clearSearch,
                icon: Icon(Icons.close, color: secondary, size: 18),
                onPressed: () {
                  _searchController.clear();
                  _controller.searchNow('');
                  setState(() {});
                },
              ),
        filled: true,
        fillColor: fill,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceSm,
          vertical: LifeOSTokens.spaceSm,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
          borderSide: const BorderSide(color: LifeOSTokens.pillarHighlight),
        ),
      ),
    );
  }

  Widget _scopeChips(MemoryInspectorData data, MemoryInspectorStrings strings) {
    return Wrap(
      spacing: LifeOSTokens.spaceXs,
      runSpacing: LifeOSTokens.spaceXs,
      children: [
        for (final scope in MemoryScope.values)
          MemoryFilterChip(
            chipKey: ValueKey<String>('memory-scope-${scope.name}'),
            label: scope == MemoryScope.current
                ? strings.scopeCurrent
                : strings.scopeHistorical,
            selected: data.scope == scope,
            onTap: () => _controller.setScope(scope),
          ),
      ],
    );
  }

  Widget _pillarChips(
    MemoryInspectorData data,
    MemoryInspectorStrings strings, {
    bool withCounts = false,
  }) {
    String labelFor(String? key) {
      final base = key == null ? strings.pillarAll : strings.pillar(key);
      if (!withCounts) return base;
      final counts = data.facets.pillars;
      final count = key == null
          ? counts.values.fold<int>(0, (sum, value) => sum + value)
          : counts[key];
      if (count == null || count == 0) return base;
      return '$base · $count';
    }

    return Wrap(
      spacing: LifeOSTokens.spaceXs,
      runSpacing: LifeOSTokens.spaceXs,
      children: [
        MemoryFilterChip(
          chipKey: const ValueKey<String>('memory-pillar-all'),
          label: labelFor(null),
          selected: data.pillarKey == null,
          onTap: () => _controller.setPillar(null),
        ),
        for (final pillar in memoryPillars)
          MemoryFilterChip(
            chipKey: ValueKey<String>('memory-pillar-$pillar'),
            label: labelFor(pillar),
            selected: data.pillarKey == pillar,
            onTap: () => _controller.setPillar(pillar),
          ),
      ],
    );
  }

  Widget _inlineProgress(
    MemoryInspectorData data,
    MemoryInspectorStrings strings,
  ) {
    if (!data.refreshing) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: LifeOSTokens.spaceXs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LinearProgressIndicator(
            key: ValueKey<String>('memory-refreshing'),
            minHeight: 2,
            backgroundColor: Colors.transparent,
            valueColor: AlwaysStoppedAnimation<Color>(
              LifeOSTokens.pillarHighlight,
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Semantics(
            liveRegion: true,
            child: Text(
              strings.refreshing,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: LifeOsTheme.mutedText(Theme.of(context).brightness),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _countRow(MemoryInspectorData data, MemoryInspectorStrings strings) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: LifeOSTokens.spaceXs,
        bottom: LifeOSTokens.spaceXs,
      ),
      child: Text(
        strings.showingCount(data.facts.length, data.total),
        key: const ValueKey<String>('memory-count'),
        style: theme.textTheme.labelSmall?.copyWith(
          color: LifeOsTheme.mutedText(theme.brightness),
        ),
      ),
    );
  }

  Widget _listView(
    MemoryInspectorData data, {
    required MemoryInspectorStrings strings,
    required bool desktop,
  }) {
    final theme = Theme.of(context);
    if (data.isEmpty) {
      return ListView(
        controller: _listController,
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
        children: [
          LifeOsSurface(
            key: const ValueKey<String>('memory-empty-state'),
            child: EmptyStateView(
              title: data.hasQuery
                  ? strings.noResultsTitle(data.query)
                  : strings.emptyTitle,
              message: data.hasQuery
                  ? strings.noResultsMessage
                  : strings.emptyMessage,
              actionLabel: strings.refresh,
              onAction: _controller.refresh,
            ),
          ),
        ],
      );
    }
    return ListView.builder(
      key: const ValueKey<String>('memory-list'),
      controller: _listController,
      padding: const EdgeInsetsDirectional.only(
        bottom: LifeOSTokens.spaceLg,
      ),
      itemCount: data.facts.length + 1,
      itemBuilder: (context, index) {
        if (index == data.facts.length) {
          return _listFooter(data, strings, theme);
        }
        final fact = data.facts[index];
        final selected = data.selectedId == fact.id;
        return Padding(
          padding: const EdgeInsetsDirectional.only(
            bottom: LifeOSTokens.spaceSm,
          ),
          child: FactCard(
            fact: fact,
            showHistorical: data.scope == MemoryScope.historical,
            successorText: _successorText(data, fact),
            selected: selected,
            bulkMode: desktop && data.bulkMode,
            bulkSelected: data.bulkSelection.contains(fact.id),
            onToggleBulk: () => _controller.toggleBulkSelection(fact.id),
            onTap: () {
              if (desktop) {
                if (selected) {
                  _controller.select(null);
                } else {
                  _controller.select(fact.id);
                }
              } else {
                _openDetail(fact);
              }
            },
            onPin: () => _togglePin(fact),
            onEdit: () => _editFact(fact),
            onDelete: () => _deleteFact(fact),
          ),
        );
      },
    );
  }

  Widget _listFooter(
    MemoryInspectorData data,
    MemoryInspectorStrings strings,
    ThemeData theme,
  ) {
    if (data.loadingMore) {
      return Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          vertical: LifeOSTokens.spaceSm,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            Text(
              strings.loadingMore,
              style: theme.textTheme.labelSmall?.copyWith(
                color: LifeOsTheme.mutedText(theme.brightness),
              ),
            ),
          ],
        ),
      );
    }
    if (!data.hasMore) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: LifeOSTokens.spaceXs,
      ),
      child: Center(
        child: LifeOsTextButton(
          key: const ValueKey<String>('memory-load-more'),
          label: strings.loadMore,
          onPressed: _controller.loadMore,
        ),
      ),
    );
  }

  Widget _bulkBar(
    MemoryInspectorData data,
    MemoryInspectorStrings strings,
    ThemeData theme,
  ) {
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final selectedCount = data.bulkSelection.length;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: LifeOSTokens.spaceXs),
      child: Wrap(
        spacing: LifeOSTokens.spaceXs,
        runSpacing: LifeOSTokens.spaceXs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          MemoryFilterChip(
            chipKey: const ValueKey<String>('memory-bulk-toggle'),
            label: data.bulkMode ? strings.selectDone : strings.selectFacts,
            selected: data.bulkMode,
            onTap: () => _controller.setBulkMode(!data.bulkMode),
          ),
          if (data.bulkMode) ...[
            Text(
              strings.selectedCount(selectedCount),
              key: const ValueKey<String>('memory-bulk-count'),
              style: theme.textTheme.labelMedium?.copyWith(color: secondary),
            ),
            LifeOsTextButton(
              key: const ValueKey<String>('memory-bulk-pin'),
              label: strings.bulkPin,
              onPressed: selectedCount == 0
                  ? null
                  : () => _bulkAction(MemoryBulkAction.pin),
            ),
            LifeOsTextButton(
              key: const ValueKey<String>('memory-bulk-unpin'),
              label: strings.bulkUnpin,
              onPressed: selectedCount == 0
                  ? null
                  : () => _bulkAction(MemoryBulkAction.unpin),
            ),
            LifeOsTextButton(
              key: const ValueKey<String>('memory-bulk-delete'),
              label: strings.bulkDelete,
              onPressed: selectedCount == 0
                  ? null
                  : () => _bulkAction(MemoryBulkAction.delete),
            ),
          ],
        ],
      ),
    );
  }

  Widget _mobileBody(
    MemoryInspectorData data, {
    required bool offline,
    required MemoryInspectorStrings strings,
    required ThemeData theme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceMd,
            LifeOSTokens.spaceMd,
            LifeOSTokens.spaceMd,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _searchField(strings, theme),
              const SizedBox(height: LifeOSTokens.spaceSm),
              _scopeChips(data, strings),
              const SizedBox(height: LifeOSTokens.spaceXs),
              _pillarChips(data, strings),
              if (data.budget.usedTokens > 0 ||
                  data.budget.limitTokens > 0) ...[
                const SizedBox(height: LifeOSTokens.spaceSm),
                MemoryBudgetMeter(budget: data.budget),
              ],
              if (offline) ...[
                const SizedBox(height: LifeOSTokens.spaceSm),
                OfflineBanner(message: strings.offlineBanner),
              ],
              _inlineProgress(data, strings),
              _countRow(data, strings),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: LifeOSTokens.spaceMd,
            ),
            child: _listView(data, strings: strings, desktop: false),
          ),
        ),
      ],
    );
  }

  Widget _desktopBody(
    MemoryInspectorData data, {
    required bool offline,
    required MemoryInspectorStrings strings,
    required ThemeData theme,
  }) {
    final dark = theme.brightness == Brightness.dark;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.slash): _handleSlash,
        const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
            _moveSelection(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
            _moveSelection(-1),
        const SingleActivator(LogicalKeyboardKey.keyP): _handlePinShortcut,
        const SingleActivator(LogicalKeyboardKey.keyE): _handleEditShortcut,
        const SingleActivator(LogicalKeyboardKey.delete): _handleDeleteShortcut,
        const SingleActivator(LogicalKeyboardKey.escape): _handleEscape,
      },
      child: Focus(
        autofocus: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 232,
              child: _filterRail(data, offline, strings, theme),
            ),
            VerticalDivider(width: 1, color: border),
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  LifeOSTokens.spaceMd,
                  LifeOSTokens.spaceMd,
                  LifeOSTokens.spaceMd,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _searchField(strings, theme, desktop: true),
                    const SizedBox(height: LifeOSTokens.spaceXs),
                    _bulkBar(data, strings, theme),
                    _inlineProgress(data, strings),
                    _countRow(data, strings),
                    Expanded(
                      child: _listView(data, strings: strings, desktop: true),
                    ),
                  ],
                ),
              ),
            ),
            VerticalDivider(width: 1, color: border),
            Expanded(
              flex: 4,
              child: _detailPane(data, strings, theme),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterRail(
    MemoryInspectorData data,
    bool offline,
    MemoryInspectorStrings strings,
    ThemeData theme,
  ) {
    final dark = theme.brightness == Brightness.dark;
    return ColoredBox(
      color: dark
          ? LifeOSTokens.surfacesSurfaceDark
          : LifeOSTokens.surfacesSurfaceLight,
      child: ListView(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        children: [
          _scopeChips(data, strings),
          const SizedBox(height: LifeOSTokens.spaceSm),
          _pillarChips(data, strings, withCounts: true),
          if (offline) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            OfflineBanner(message: strings.offlineBanner),
          ],
          if (data.budget.usedTokens > 0 || data.budget.limitTokens > 0) ...[
            const SizedBox(height: LifeOSTokens.spaceMd),
            MemoryBudgetMeter(budget: data.budget),
          ],
          if (data.stats != null) ...[
            const SizedBox(height: LifeOSTokens.spaceMd),
            Text(
              strings.showingCount(
                data.stats!.pinnedCount,
                data.stats!.totalFacts,
              ),
              key: const ValueKey<String>('memory-stats-pinned'),
              style: theme.textTheme.labelSmall?.copyWith(
                color: LifeOsTheme.mutedText(theme.brightness),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailPane(
    MemoryInspectorData data,
    MemoryInspectorStrings strings,
    ThemeData theme,
  ) {
    final fact = _factById(data, data.selectedId);
    if (fact == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          child: Text(
            strings.detailEmpty,
            key: const ValueKey<String>('memory-detail-empty'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
        ),
      );
    }
    return MemoryDetailPanel(
      fact: fact,
      strings: strings,
      history: data.history,
      historyLoading: data.historyLoading,
      historyUnavailable: data.historyUnavailable,
      successorText: _successorText(data, fact),
      onPin: () => _togglePin(fact),
      onEdit: () => _editFact(fact),
      onDelete: () => _deleteFact(fact),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.strings});

  final MemoryInspectorStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        LifeOSTokens.spaceMd,
        LifeOSTokens.spaceMd,
        LifeOSTokens.spaceMd,
        LifeOSTokens.spaceLg,
      ),
      children: [
        Text(
          strings.loading,
          style: theme.textTheme.labelMedium?.copyWith(
            color: LifeOsTheme.mutedText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.strings, required this.onRetry});

  final MemoryInspectorStrings strings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        LifeOSTokens.spaceMd,
        LifeOSTokens.spaceMd,
        LifeOSTokens.spaceMd,
        LifeOSTokens.spaceLg,
      ),
      children: [
        LifeOsSurface(
          child: ErrorStateView(
            title: strings.errorTitle,
            message: strings.errorMessage,
            retryLabel: strings.retry,
            onRetry: onRetry,
          ),
        ),
      ],
    );
  }
}

class _EditMemoryDialog extends StatefulWidget {
  const _EditMemoryDialog({
    required this.fact,
    required this.strings,
    required this.onSubmit,
  });

  final MemoryFactView fact;
  final MemoryInspectorStrings strings;
  final Future<String?> Function(_EditMemoryResult result) onSubmit;

  @override
  State<_EditMemoryDialog> createState() => _EditMemoryDialogState();
}

class _EditMemoryDialogState extends State<_EditMemoryDialog> {
  late final TextEditingController _text = TextEditingController(
    text: widget.fact.factText,
  );
  late final TextEditingController _importance = TextEditingController(
    text: importancePercentValue(widget.fact.importance),
  );
  late String _pillar = widget.fact.pillarKey ?? '';
  String? _textError;
  String? _importanceError;
  String? _serverError;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    _importance.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final strings = widget.strings;
    final text = _text.text.trim();
    final parsed = parseImportanceInput(_importance.text);
    setState(() {
      _serverError = null;
      _textError = text.isEmpty ? strings.editEmptyText : null;
      _importanceError = parsed == null ? strings.editInvalid : null;
    });
    if (text.isEmpty || parsed == null) return;
    setState(() => _busy = true);
    final error = await widget.onSubmit(
      _EditMemoryResult(
        text: text,
        pillarKey: _pillar.isEmpty ? null : _pillar,
        importance: parsed,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _serverError = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    // pillar_key is free-form in the backend contract: keep an unknown stored
    // value selectable so the dropdown never asserts on its initial value.
    final pillarOptions = [
      ...memoryPillars,
      if (_pillar.isNotEmpty && !memoryPillars.contains(_pillar)) _pillar,
    ];
    return AlertDialog(
      title: Text(strings.editDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey<String>('memory-edit-text'),
              controller: _text,
              enabled: !_busy,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: strings.editFactLabel,
                errorText: _textError,
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            DropdownButtonFormField<String>(
              key: const ValueKey<String>('memory-edit-pillar'),
              initialValue: _pillar,
              decoration: InputDecoration(labelText: strings.editPillarLabel),
              items: [
                DropdownMenuItem<String>(
                  value: '',
                  child: Text(strings.editNoPillar),
                ),
                for (final pillar in pillarOptions)
                  DropdownMenuItem<String>(
                    value: pillar,
                    child: Text(strings.pillar(pillar)),
                  ),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _pillar = value ?? ''),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            TextField(
              key: const ValueKey<String>('memory-edit-importance'),
              controller: _importance,
              enabled: !_busy,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: strings.editImportanceLabel,
                errorText: _importanceError,
              ),
            ),
            if (_serverError != null) ...[
              const SizedBox(height: LifeOSTokens.spaceSm),
              Semantics(
                liveRegion: true,
                child: Text(
                  _serverError!,
                  key: const ValueKey<String>('memory-edit-error'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: LifeOSTokens.statusUrgent,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey<String>('memory-edit-cancel'),
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        TextButton(
          key: const ValueKey<String>('memory-edit-save'),
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(strings.save),
        ),
      ],
    );
  }
}
