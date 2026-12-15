/// Copilot-Money-style swipeable Finance Triage Bottom Sheet (Doc 01 §5-18).
///
/// Opens through [showFinanceTriageSheet] — the public entry point that the
/// Today Home triage banner wires to in follow-up F7 (outside Allowed PR
/// Scope). All five mandatory states render inside the sheet.
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/application/finance_triage_controller.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/triage_transaction_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the swipeable triage sheet as a calm spring modal bottom sheet.
Future<void> showFinanceTriageSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const FinanceTriageSheet(),
    );

/// The triage sheet body.
class FinanceTriageSheet extends ConsumerWidget {
  /// Creates the triage sheet.
  const FinanceTriageSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = FinanceStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final surface = dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final async = ref.watch(financeTriageControllerProvider);

    final content = switch (async) {
      AsyncLoading<FinanceTriageState>() => _SheetLoading(strings: strings),
      AsyncError<FinanceTriageState>() => _SheetError(
        strings: strings,
        onRetry: () => ref.invalidate(financeTriageControllerProvider),
      ),
      AsyncData<FinanceTriageState>(:final value) => switch (value) {
        FinanceTriageLoading() => _SheetLoading(strings: strings),
        FinanceTriageError() => _SheetError(
          strings: strings,
          onRetry: () => ref.invalidate(financeTriageControllerProvider),
        ),
        FinanceTriageEmpty() => _SheetEmpty(strings: strings),
        FinanceTriagePopulated(:final entries) => _TriageBody(
          entries: entries,
          offline: false,
          strings: strings,
        ),
        FinanceTriageOffline(:final entries) => _TriageBody(
          entries: entries,
          offline: true,
          strings: strings,
        ),
      },
    };

    return Material(
      color: surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadiusDirectional.vertical(
        top: Radius.circular(LifeOSTokens.radiusSheet),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.92,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              LifeOSTokens.spaceSm,
              LifeOSTokens.spaceXs,
              LifeOSTokens.spaceSm,
              LifeOSTokens.spaceMd,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: LifeOSTokens.spaceXl,
                    height: LifeOSTokens.spaceXs / 2,
                    decoration: BoxDecoration(
                      color: border,
                      borderRadius: BorderRadius.circular(
                        LifeOSTokens.radiusSheet,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.triageTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                content,
                const SizedBox(height: LifeOSTokens.spaceXs),
                LifeOsTextButton(
                  label: strings.dismiss,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetLoading extends StatelessWidget {
  const _SheetLoading({required this.strings});

  final FinanceStrings strings;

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
        const LoadingShimmer(height: 160),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: 96),
      ],
    );
  }
}

class _SheetError extends StatelessWidget {
  const _SheetError({required this.strings, required this.onRetry});

  final FinanceStrings strings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ErrorStateView(
      title: strings.triageErrorTitle,
      message: strings.triageErrorMessage,
      retryLabel: strings.retry,
      onRetry: onRetry,
    );
  }
}

class _SheetEmpty extends StatelessWidget {
  const _SheetEmpty({required this.strings});

  final FinanceStrings strings;

  @override
  Widget build(BuildContext context) {
    return EmptyStateView(
      title: strings.triageEmptyTitle,
      message: strings.triageEmptyMessage,
      actionLabel: strings.triageEmptyAction,
      onAction: () => Navigator.of(context).maybePop(),
    );
  }
}

class _TriageBody extends StatelessWidget {
  const _TriageBody({
    required this.entries,
    required this.offline,
    required this.strings,
  });

  final List<TriageEntry> entries;
  final bool offline;
  final FinanceStrings strings;

  @override
  Widget build(BuildContext context) {
    final entry = entries.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (offline) ...[
          OfflineBanner(message: strings.triageOfflineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        _TriageCardHost(
          key: ValueKey(entry.transaction.id),
          entry: entry,
          strings: strings,
        ),
      ],
    );
  }
}

class _TriageCardHost extends ConsumerStatefulWidget {
  const _TriageCardHost({
    required this.entry,
    required this.strings,
    super.key,
  });

  final TriageEntry entry;
  final FinanceStrings strings;

  @override
  ConsumerState<_TriageCardHost> createState() => _TriageCardHostState();
}

class _TriageCardHostState extends ConsumerState<_TriageCardHost> {
  late IntentBucket _selected;
  final _noteController = TextEditingController();
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _selected =
        widget.entry.transaction.effectiveBucket ?? IntentBucket.essentialNeed;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ok = await ref
        .read(financeTriageControllerProvider.notifier)
        .confirm(
          transactionId: widget.entry.transaction.id,
          bucket: _selected,
          note: _noteController.text,
        );
    if (!mounted) return;
    if (ok) {
      await HapticFeedback.selectionClick();
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  void _skip() {
    ref
        .read(financeTriageControllerProvider.notifier)
        .skip(widget.entry.transaction.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = widget.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Dismissible(
          key: ValueKey('dismiss-${widget.entry.transaction.id}'),
          onDismissed: (_) => _skip(),
          background: Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceXs,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(strings.dismiss, style: theme.textTheme.labelLarge),
            ),
          ),
          child: TriageTransactionCard(
            entry: widget.entry,
            strings: strings,
            selectedBucket: _selected,
            onBucketSelected: (bucket) => setState(() => _selected = bucket),
            noteController: _noteController,
          ),
        ),
        if (_failed) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.triageErrorMessage,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOSTokens.statusUrgent,
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(
          label: strings.confirm,
          onPressed: _busy ? null : _confirm,
        ),
      ],
    );
  }
}
