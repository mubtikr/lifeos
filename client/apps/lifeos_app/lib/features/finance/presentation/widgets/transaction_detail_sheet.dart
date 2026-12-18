/// Transaction detail sheet with inline edit and confirmed delete.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/l10n/finance_dates.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/amount_text.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the transaction detail sheet for [transaction].
Future<void> showTransactionDetailSheet(
  BuildContext context,
  FinanceTransaction transaction, {
  bool startEditing = false,
}) => showFinanceSheet<void>(
  context: context,
  builder: (context) => TransactionDetailSheet(
    transaction: transaction,
    startEditing: startEditing,
  ),
);

/// Read-only details with inline edit and confirmed delete.
class TransactionDetailSheet extends ConsumerStatefulWidget {
  /// Creates the detail sheet.
  const TransactionDetailSheet({
    required this.transaction,
    this.startEditing = false,
    super.key,
  });

  /// Ledger row being inspected.
  final FinanceTransaction transaction;

  /// Opens directly in edit mode (from the row overflow menu).
  final bool startEditing;

  @override
  ConsumerState<TransactionDetailSheet> createState() =>
      _TransactionDetailSheetState();
}

class _TransactionDetailSheetState
    extends ConsumerState<TransactionDetailSheet> {
  late final TextEditingController _merchantController = TextEditingController(
    text: widget.transaction.merchant ?? '',
  );
  late final TextEditingController _counterpartyController =
      TextEditingController(text: widget.transaction.counterparty ?? '');
  late final TextEditingController _noteController = TextEditingController(
    text: widget.transaction.note ?? '',
  );
  late IntentBucket? _bucket = widget.transaction.effectiveBucket;
  late bool _editing = widget.startEditing;
  bool _showRaw = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _merchantController.dispose();
    _counterpartyController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final strings = FinanceStrings.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final merchant = _merchantController.text.trim();
    final counterparty = _counterpartyController.text.trim();
    final note = _noteController.text.trim();
    final ok = await controller.updateTransaction(
      widget.transaction.id,
      intentBucket: _bucket?.wireValue,
      merchant: merchant.isEmpty ? null : merchant,
      counterparty: counterparty.isEmpty ? null : counterparty,
      note: note.isEmpty ? null : note,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showFinanceMessengerSnack(messenger, strings.transactionUpdated);
      return;
    }
    setState(() {
      _busy = false;
      _error = strings.failureMessage(
        controller.lastFailure?.code,
        fallback: strings.transactionUpdateFailed,
      );
    });
  }

  Future<void> _delete() async {
    if (_busy) return;
    final strings = FinanceStrings.of(context);
    final confirmed = await showFinanceConfirmDialog(
      context: context,
      title: strings.deleteTransactionConfirmTitle,
      message: strings.deleteTransactionConfirmMessage,
      confirmLabel: strings.deleteTransaction,
      cancelLabel: strings.cancel,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final ok = await controller.deleteTransaction(widget.transaction.id);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showFinanceMessengerSnack(messenger, strings.transactionDeleted);
      return;
    }
    setState(() {
      _busy = false;
      _error = strings.failureMessage(
        controller.lastFailure?.code,
        fallback: strings.transactionDeleteFailed,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = FinanceStrings.of(context);
    final theme = Theme.of(context);
    final tx = widget.transaction;
    final rawText = tx.rawText?.trim();
    final hasRaw = rawText != null && rawText.isNotEmpty;
    return FinanceSheetFrame(
      title: _editing
          ? strings.editTransactionTitle
          : strings.transactionDetailTitle,
      closeTooltip: strings.close,
      onClose: _busy ? null : () => Navigator.of(context).pop(),
      children: [
        Center(
          child: AmountText(
            amount: tx.amount,
            currency: tx.currency,
            sign: tx.isCredit ? '+' : '-',
            style: theme.textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (_editing)
          ..._editFields(strings, theme)
        else
          ..._detailRows(strings, theme, tx, hasRaw ? rawText : null),
        if (_error != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            _error!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOSTokens.statusUrgent,
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (_editing) ...[
          LifeOsButton(
            label: _busy ? strings.saving : strings.save,
            onPressed: _busy ? null : _save,
          ),
          LifeOsTextButton(
            label: strings.cancel,
            onPressed: _busy
                ? null
                : () => setState(() {
                    _editing = false;
                    _error = null;
                  }),
          ),
        ] else ...[
          LifeOsButton(
            label: strings.edit,
            onPressed: _busy
                ? null
                : () => setState(() {
                    _editing = true;
                    _error = null;
                  }),
          ),
          LifeOsTextButton(
            label: strings.deleteTransaction,
            onPressed: _busy ? null : _delete,
          ),
        ],
      ],
    );
  }

  List<Widget> _detailRows(
    FinanceStrings strings,
    ThemeData theme,
    FinanceTransaction tx,
    String? rawText,
  ) {
    return [
      _DetailRow(
        label: strings.sourceLabel,
        value: strings.sourceKindLabel(tx.sourceKind),
      ),
      if (tx.confidencePercent != null)
        _DetailRow(
          label: strings.predictedBucket,
          value: strings.confidenceLabel(tx.confidencePercent!),
        ),
      _DetailRow(
        label: strings.dateLabel,
        value: financeDateLabel(tx.createdAt, arabic: strings.isArabic),
      ),
      _DetailRow(
        label: strings.walletLabel,
        value: tx.accountName ?? strings.walletUnresolved,
      ),
      _DetailRow(
        label: strings.bucketSelectorLabel,
        value: tx.effectiveBucket == null
            ? strings.needsReview
            : strings.bucketLabel(tx.effectiveBucket!),
      ),
      _DetailRow(
        label: strings.partyLabel,
        value: tx.displayParty ?? strings.unknownParty,
      ),
      if (tx.note != null && tx.note!.trim().isNotEmpty)
        _DetailRow(label: strings.noteLabel, value: tx.note!.trim()),
      if (rawText != null) ...[
        const SizedBox(height: LifeOSTokens.spaceXs),
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(
              LifeOSTokens.spaceTouchTarget,
              LifeOSTokens.spaceTouchTarget,
            ),
          ),
          onPressed: () => setState(() => _showRaw = !_showRaw),
          child: Text(
            _showRaw
                ? strings.hideOriginalMessage
                : strings.showOriginalMessage,
          ),
        ),
        if (_showRaw)
          Container(
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? LifeOSTokens.surfacesElevatedDark
                  : LifeOSTokens.surfacesElevatedLight,
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            ),
            child: Text(
              rawText,
              style: theme.textTheme.bodyMedium,
            ),
          ),
      ],
    ];
  }

  List<Widget> _editFields(FinanceStrings strings, ThemeData theme) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
    );
    return [
      TextField(
        controller: _merchantController,
        enabled: !_busy,
        decoration: InputDecoration(
          labelText: strings.merchantLabel,
          border: border,
        ),
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      TextField(
        controller: _counterpartyController,
        enabled: !_busy,
        decoration: InputDecoration(
          labelText: strings.counterpartyLabel,
          border: border,
        ),
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      Text(strings.bucketSelectorLabel, style: theme.textTheme.labelMedium),
      const SizedBox(height: LifeOSTokens.spaceXs),
      Wrap(
        spacing: LifeOSTokens.spaceXs,
        runSpacing: LifeOSTokens.spaceXs,
        children: [
          for (final bucket in IntentBucket.spending)
            FinancePill(
              label: strings.bucketLabel(bucket),
              color: bucketColor(bucket),
              selected: _bucket == bucket,
              onTap: _busy ? null : () => setState(() => _bucket = bucket),
            ),
        ],
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      TextField(
        controller: _noteController,
        enabled: !_busy,
        decoration: InputDecoration(
          labelText: strings.noteLabel,
          border: border,
        ),
      ),
    ];
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
