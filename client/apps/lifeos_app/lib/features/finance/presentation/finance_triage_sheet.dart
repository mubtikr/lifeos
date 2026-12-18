/// Copilot-Money-style swipeable Finance Triage Bottom Sheet (Doc 01 §5-18).
///
/// Opens through [showFinanceTriageSheet] — server-backed confirm/skip with
/// an honest offline outbox, progress, undo and desktop keyboard shortcuts.
/// All five mandatory states render inside the sheet.
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/application/finance_triage_controller.dart';
import 'package:lifeos_app/features/finance/data/finance_repository.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/triage_transaction_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the triage sheet as a bottom sheet (or centred dialog on desktop).
Future<void> showFinanceTriageSheet(
  BuildContext context, {
  VoidCallback? onOpenFinance,
}) => showFinanceSheet<void>(
  context: context,
  builder: (context) => FinanceTriageSheet(onOpenFinance: onOpenFinance),
);

/// The triage sheet body.
class FinanceTriageSheet extends ConsumerWidget {
  /// Creates the triage sheet.
  const FinanceTriageSheet({this.onOpenFinance, super.key});

  /// Optional callback to jump into Finance from the empty face.
  final VoidCallback? onOpenFinance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = FinanceStrings.of(context);
    final async = ref.watch(financeTriageControllerProvider);
    final controller = ref.read(financeTriageControllerProvider.notifier);
    void close() => Navigator.of(context).maybePop();

    if (async is! AsyncData<FinanceTriageState>) {
      return _TriageScaffold(
        strings: strings,
        onClose: close,
        children: _loadingBody(strings),
      );
    }
    return switch (async.value) {
      FinanceTriageLoading() => _TriageScaffold(
        strings: strings,
        onClose: close,
        children: _loadingBody(strings),
      ),
      FinanceTriageError() => _TriageScaffold(
        strings: strings,
        onClose: close,
        children: [
          ErrorStateView(
            title: strings.triageErrorTitle,
            message: strings.triageErrorMessage,
            retryLabel: strings.retry,
            onRetry: controller.refresh,
          ),
        ],
      ),
      FinanceTriageEmpty() => _TriageScaffold(
        strings: strings,
        onClose: close,
        children: [
          EmptyStateView(
            title: strings.triageEmptyTitle,
            message: strings.triageEmptyMessage,
            actionLabel: strings.triageEmptyAction,
            onAction: () {
              onOpenFinance?.call();
              close();
            },
          ),
        ],
      ),
      FinanceTriageCompleted(
        :final reviewedCount,
        :final reviewedByBucket,
        :final canUndo,
      ) =>
        _TriageScaffold(
          strings: strings,
          onClose: close,
          children: [
            _CompletedBody(
              strings: strings,
              reviewedCount: reviewedCount,
              reviewedByBucket: reviewedByBucket,
              canUndo: canUndo,
              onDone: close,
              onUndo: () => _undo(ref, context, strings),
            ),
          ],
        ),
      FinanceTriagePopulated(
        :final entries,
        :final reviewedCount,
        :final canUndo,
      ) =>
        _TriageDataScaffold(
          strings: strings,
          entries: entries,
          reviewedCount: reviewedCount,
          canUndo: canUndo,
          offline: false,
          onClose: close,
          onUndo: () => _undo(ref, context, strings),
        ),
      FinanceTriageOffline(
        :final entries,
        :final reviewedCount,
        :final canUndo,
      ) =>
        _TriageDataScaffold(
          strings: strings,
          entries: entries,
          reviewedCount: reviewedCount,
          canUndo: canUndo,
          offline: true,
          onClose: close,
          onUndo: () => _undo(ref, context, strings),
        ),
    };
  }

  Future<void> _undo(
    WidgetRef ref,
    BuildContext context,
    FinanceStrings strings,
  ) async {
    final ok = await ref
        .read(financeTriageControllerProvider.notifier)
        .undoLastConfirmation();
    if (!context.mounted) return;
    if (!ok) showFinanceSnack(context, strings.undoFailed);
  }
}

class _TriageScaffold extends StatelessWidget {
  const _TriageScaffold({
    required this.strings,
    required this.onClose,
    required this.children,
  });

  final FinanceStrings strings;
  final VoidCallback onClose;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return FinanceSheetFrame(
      title: strings.triageTitle,
      closeTooltip: strings.close,
      onClose: onClose,
      children: children,
    );
  }
}

class _TriageDataScaffold extends ConsumerWidget {
  const _TriageDataScaffold({
    required this.strings,
    required this.entries,
    required this.reviewedCount,
    required this.canUndo,
    required this.offline,
    required this.onClose,
    required this.onUndo,
  });

  final FinanceStrings strings;
  final List<TriageEntry> entries;
  final int reviewedCount;
  final bool canUndo;
  final bool offline;
  final VoidCallback onClose;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final track = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final total = reviewedCount + entries.length;
    final progress = total == 0 ? 0.0 : reviewedCount / total;
    final wide = MediaQuery.sizeOf(context).width >= financeExpandedBreakpoint;
    final entry = entries.first;
    return FinanceSheetFrame(
      title: strings.triageTitle,
      closeTooltip: strings.close,
      onClose: onClose,
      trailing: Text(
        strings.triageProgress(reviewedCount + 1, total),
        style: theme.textTheme.labelMedium?.copyWith(
          color: LifeOsTheme.secondaryText(theme.brightness),
        ),
      ),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: LifeOSTokens.spaceXs / 2,
            backgroundColor: track,
            color: LifeOSTokens.pillarFinance,
            semanticsLabel: strings.triageProgress(reviewedCount, total),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (offline) ...[
          OfflineBanner(message: strings.triageOfflineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        _TriageCardHost(
          key: ValueKey(entry.transaction.id),
          entry: entry,
          strings: strings,
          canUndo: canUndo,
          onUndo: onUndo,
        ),
        if (wide) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.triageKeyboardHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.mutedText(theme.brightness),
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: strings.dismiss,
          onPressed: onClose,
        ),
      ],
    );
  }
}

List<Widget> _loadingBody(FinanceStrings strings) => [
  Text(strings.loading),
  const SizedBox(height: LifeOSTokens.spaceSm),
  const LoadingShimmer(height: 160),
  const SizedBox(height: LifeOSTokens.spaceSm),
  const LoadingShimmer(height: 96),
];

class _CompletedBody extends StatelessWidget {
  const _CompletedBody({
    required this.strings,
    required this.reviewedCount,
    required this.reviewedByBucket,
    required this.canUndo,
    required this.onDone,
    required this.onUndo,
  });

  final FinanceStrings strings;
  final int reviewedCount;
  final Map<IntentBucket, int> reviewedByBucket;
  final bool canUndo;
  final VoidCallback onDone;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final buckets = reviewedByBucket.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.triageCompletedTitle,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.triageCompletedMessage(reviewedCount),
          style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
        ),
        if (buckets.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.triageReviewSummary,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          for (final bucket in buckets)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FinancePill(
                        label: strings.bucketLabel(bucket.key),
                        color: bucketColor(bucket.key),
                        selected: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  LifeOsTabularText(
                    '${bucket.value}',
                    style: theme.textTheme.labelLarge,
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (canUndo)
          LifeOsTextButton(
            label: strings.undo,
            onPressed: onUndo,
          ),
        LifeOsButton(
          label: strings.triageDoneAction,
          onPressed: onDone,
        ),
      ],
    );
  }
}

class _TriageCardHost extends ConsumerStatefulWidget {
  const _TriageCardHost({
    required this.entry,
    required this.strings,
    required this.canUndo,
    required this.onUndo,
    super.key,
  });

  final TriageEntry entry;
  final FinanceStrings strings;
  final bool canUndo;
  final VoidCallback onUndo;

  @override
  ConsumerState<_TriageCardHost> createState() => _TriageCardHostState();
}

class _TriageCardHostState extends ConsumerState<_TriageCardHost> {
  IntentBucket? _selected;
  final _noteController = TextEditingController();
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final predicted = widget.entry.transaction.effectiveBucket;
    _selected = predicted != null && IntentBucket.spending.contains(predicted)
        ? predicted
        : null;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final selected = _selected;
    if (_busy || selected == null) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final sync = await ref
        .read(financeTriageControllerProvider.notifier)
        .confirm(
          transactionId: widget.entry.transaction.id,
          bucket: selected,
          note: _noteController.text,
        );
    if (!mounted) return;
    if (sync == null) {
      setState(() {
        _busy = false;
        _failed = true;
      });
      return;
    }
    await HapticFeedback.selectionClick();
    if (!mounted) return;
    showFinanceSnack(
      context,
      sync == TriageSync.queuedOffline
          ? widget.strings.savedOffline
          : widget.strings.confirmed,
    );
  }

  Future<void> _skip() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final sync = await ref
        .read(financeTriageControllerProvider.notifier)
        .skip(widget.entry.transaction.id);
    if (!mounted) return;
    if (sync == null) {
      setState(() {
        _busy = false;
        _failed = true;
      });
      return;
    }
    await HapticFeedback.selectionClick();
    if (!mounted) return;
    if (sync == TriageSync.queuedOffline) {
      showFinanceSnack(context, widget.strings.savedOffline);
    }
  }

  void _selectBucket(IntentBucket bucket) {
    if (_busy) return;
    setState(() => _selected = bucket);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = widget.strings;
    const buckets = IntentBucket.spending;
    const digits = [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
      LogicalKeyboardKey.digit5,
    ];
    final shortcuts = <ShortcutActivator, VoidCallback>{
      for (var i = 0; i < buckets.length && i < digits.length; i++)
        SingleActivator(digits[i]): () => _selectBucket(buckets[i]),
      const SingleActivator(LogicalKeyboardKey.enter): _confirm,
      const SingleActivator(LogicalKeyboardKey.numpadEnter): _confirm,
      const SingleActivator(LogicalKeyboardKey.keyS): _skip,
      if (widget.canUndo)
        const SingleActivator(LogicalKeyboardKey.keyU): widget.onUndo,
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          Navigator.of(context).maybePop(),
    };
    return CallbackShortcuts(
      bindings: shortcuts,
      child: Focus(
        autofocus: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Dismissible(
              key: ValueKey('dismiss-${widget.entry.transaction.id}'),
              direction: DismissDirection.endToStart,
              confirmDismiss: (_) async {
                await _skip();
                return false;
              },
              background: Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: LifeOSTokens.spaceSm,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    strings.skip,
                    style: theme.textTheme.labelLarge,
                  ),
                ),
              ),
              child: TriageTransactionCard(
                entry: widget.entry,
                strings: strings,
                selectedBucket: _selected,
                onBucketSelected: _selectBucket,
                noteController: _noteController,
              ),
            ),
            if (_selected == null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                strings.chooseCategoryHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
            ],
            if (_failed) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                strings.triageConfirmFailed,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LifeOSTokens.statusUrgent,
                ),
              ),
            ],
            const SizedBox(height: LifeOSTokens.spaceSm),
            Row(
              children: [
                Expanded(
                  child: LifeOsButton(
                    label: strings.confirm,
                    onPressed: (_busy || _selected == null) ? null : _confirm,
                  ),
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: LifeOsTextButton(
                    label: strings.skip,
                    onPressed: _busy ? null : _skip,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
