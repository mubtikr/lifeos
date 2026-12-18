/// AI Memory Inspector screen (TASK-406; Doc 07 §6.5-53, Doc 01 §8).
///
/// Searchable list of stored `memory_facts`, filterable by Current Truth vs
/// Historical and pillar, with source provenance pills and 1-tap Pin / Edit /
/// Delete controls. Implements all five mandatory states with exact copy
/// (loading obsidian shimmer, empty + no-results, populated, offline/cached,
/// calm error), fully token-driven and RTL-safe.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/settings/memory_inspector/application/memory_inspector_controller.dart';
import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:lifeos_app/features/settings/memory_inspector/l10n/memory_inspector_strings.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/widgets/fact_card.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/widgets/scope_filter_chips.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The AI Memory Inspector screen.
class MemoryInspectorScreen extends ConsumerStatefulWidget {
  /// Creates the AI Memory Inspector screen.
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _togglePin(MemoryFactView fact) async {
    final strings = MemoryInspectorStrings.of(context);
    final outcome = await ref
        .read(memoryInspectorControllerProvider.notifier)
        .togglePin(fact);
    if (!mounted || outcome == MemoryActionOutcome.ok) return;
    final message = switch (outcome) {
      MemoryActionOutcome.coreBudget => strings.coreBudgetError,
      _ => strings.pinFailed,
    };
    _showSnack(message);
  }

  Future<void> _deleteFact(MemoryFactView fact) async {
    final strings = MemoryInspectorStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.deleteDialogTitle),
        content: Text(strings.deleteDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          TextButton(
            key: const ValueKey<String>('memory-delete-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.deleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final outcome = await ref
        .read(memoryInspectorControllerProvider.notifier)
        .deleteMemory(fact.id);
    if (!mounted || outcome == MemoryActionOutcome.ok) return;
    _showSnack(strings.deleteFailed);
  }

  Future<void> _editFact(MemoryFactView fact) async {
    final strings = MemoryInspectorStrings.of(context);
    final result = await showDialog<_EditMemoryResult>(
      context: context,
      builder: (dialogContext) => _EditMemoryDialog(
        fact: fact,
        strings: strings,
      ),
    );
    if (result == null || !mounted) return;
    final outcome = await ref
        .read(memoryInspectorControllerProvider.notifier)
        .editMemory(
          fact: fact,
          text: result.text,
          pillarKey: result.pillarKey,
          importance: result.importance,
        );
    if (!mounted || outcome == MemoryActionOutcome.ok) return;
    _showSnack(strings.editFailed);
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = MemoryInspectorStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final async = ref.watch(memoryInspectorControllerProvider);

    void retry() => ref.invalidate(memoryInspectorControllerProvider);

    final body = switch (async) {
      AsyncLoading<MemoryInspectorState>() => _LoadingView(strings: strings),
      AsyncError<MemoryInspectorState>() => _ErrorView(
        strings: strings,
        onRetry: retry,
      ),
      AsyncData<MemoryInspectorState>(:final value) => switch (value) {
        MemoryInspectorLoading() => _LoadingView(strings: strings),
        MemoryInspectorError() => _ErrorView(strings: strings, onRetry: retry),
        final MemoryInspectorPopulated data => _dataView(
          data,
          offline: false,
          strings: strings,
          theme: theme,
          dark: dark,
        ),
        final MemoryInspectorOffline data => _dataView(
          data,
          offline: true,
          strings: strings,
          theme: theme,
          dark: dark,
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

  Widget _dataView(
    MemoryInspectorData data, {
    required bool offline,
    required MemoryInspectorStrings strings,
    required ThemeData theme,
    required bool dark,
  }) {
    final controller = ref.read(memoryInspectorControllerProvider.notifier);
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final fill = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        LifeOSTokens.spaceMd,
        LifeOSTokens.spaceMd,
        LifeOSTokens.spaceMd,
        LifeOSTokens.spaceLg,
      ),
      children: [
        TextField(
          key: const ValueKey<String>('memory-search-field'),
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onChanged: controller.search,
          onSubmitted: controller.searchNow,
          style: theme.textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: strings.searchHint,
            hintStyle: theme.textTheme.bodyMedium?.copyWith(
              color: LifeOsTheme.mutedText(theme.brightness),
            ),
            prefixIcon: Icon(Icons.search, color: secondary),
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
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Wrap(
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
                onTap: () => controller.setScope(scope),
              ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            MemoryFilterChip(
              chipKey: const ValueKey<String>('memory-pillar-all'),
              label: strings.pillarAll,
              selected: data.pillarKey == null,
              onTap: () => controller.setPillar(null),
            ),
            for (final pillar in memoryPillars)
              MemoryFilterChip(
                chipKey: ValueKey<String>('memory-pillar-$pillar'),
                label: strings.pillar(pillar),
                selected: data.pillarKey == pillar,
                onTap: () => controller.setPillar(pillar),
              ),
          ],
        ),
        if (offline) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          OfflineBanner(message: strings.offlineBanner),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (data.isEmpty)
          LifeOsSurface(
            child: EmptyStateView(
              title: data.hasQuery
                  ? strings.noResultsTitle(data.query)
                  : strings.emptyTitle,
              message: data.hasQuery
                  ? strings.noResultsMessage
                  : strings.emptyMessage,
              actionLabel: strings.refresh,
              onAction: controller.refresh,
            ),
          )
        else
          for (final fact in data.facts)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceSm,
              ),
              child: FactCard(
                fact: fact,
                showHistorical: data.scope == MemoryScope.historical,
                onPin: () => _togglePin(fact),
                onEdit: () => _editFact(fact),
                onDelete: () => _deleteFact(fact),
              ),
            ),
      ],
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
  const _EditMemoryDialog({required this.fact, required this.strings});

  final MemoryFactView fact;
  final MemoryInspectorStrings strings;

  @override
  State<_EditMemoryDialog> createState() => _EditMemoryDialogState();
}

class _EditMemoryDialogState extends State<_EditMemoryDialog> {
  late final TextEditingController _text = TextEditingController(
    text: widget.fact.factText,
  );
  late final TextEditingController _importance = TextEditingController(
    text: widget.fact.importance,
  );
  late String _pillar = widget.fact.pillarKey ?? '';
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    _importance.dispose();
    super.dispose();
  }

  void _submit() {
    final strings = widget.strings;
    final text = _text.text.trim();
    final importance = _importance.text.trim();
    final parsed = double.tryParse(importance);
    if (text.isEmpty || parsed == null || parsed < 0 || parsed > 1) {
      setState(() => _error = strings.editInvalid);
      return;
    }
    Navigator.of(context).pop(
      _EditMemoryResult(
        text: text,
        pillarKey: _pillar.isEmpty ? null : _pillar,
        importance: importance,
      ),
    );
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
              maxLines: 3,
              decoration: InputDecoration(labelText: strings.editFactLabel),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            DropdownButtonFormField<String>(
              key: const ValueKey<String>('memory-edit-pillar'),
              initialValue: _pillar,
              decoration: InputDecoration(labelText: strings.editPillarLabel),
              items: [
                const DropdownMenuItem<String>(value: '', child: Text('—')),
                for (final pillar in pillarOptions)
                  DropdownMenuItem<String>(
                    value: pillar,
                    child: Text(strings.pillar(pillar)),
                  ),
              ],
              onChanged: (value) => setState(() => _pillar = value ?? ''),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            TextField(
              key: const ValueKey<String>('memory-edit-importance'),
              controller: _importance,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: strings.editImportanceLabel,
                errorText: _error,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        TextButton(
          key: const ValueKey<String>('memory-edit-save'),
          onPressed: _submit,
          child: Text(strings.save),
        ),
      ],
    );
  }
}
