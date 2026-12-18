/// Manual entry sheet: structured expense/income/transfer plus quick add.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/domain/finance_input.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/l10n/finance_dates.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Which structured entry mode the sheet opens with.
enum ManualEntryMode {
  /// Log an expense.
  expense,

  /// Log income.
  income,

  /// Move money between two wallets.
  transfer,
}

/// Opens the manual entry sheet (expense by default).
Future<void> showManualEntrySheet(
  BuildContext context, {
  ManualEntryMode mode = ManualEntryMode.expense,
}) => showFinanceSheet<void>(
  context: context,
  builder: (context) => ManualEntrySheet(initialMode: mode),
);

/// Structured expense/income/transfer entry with a quick-add alternative.
class ManualEntrySheet extends ConsumerStatefulWidget {
  /// Creates the manual entry sheet.
  const ManualEntrySheet({
    this.initialMode = ManualEntryMode.expense,
    super.key,
  });

  /// Initial mode selection.
  final ManualEntryMode initialMode;

  @override
  ConsumerState<ManualEntrySheet> createState() => _ManualEntrySheetState();
}

class _ManualEntrySheetState extends ConsumerState<ManualEntrySheet> {
  final _amountController = TextEditingController();
  final _partyController = TextEditingController();
  final _noteController = TextEditingController();
  final _quickController = TextEditingController();
  late ManualEntryMode _mode = widget.initialMode;
  late String? _accountId;
  String? _fromId;
  String? _toId;
  IntentBucket? _bucket;
  late DateTime _date = financeDayOnly(DateTime.now().toUtc());
  String? _amountError;
  String? _walletError;
  String? _submitError;
  String? _quickError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final accounts = _accountsFrom(
      ref.read(financeDashboardControllerProvider),
    );
    if (accounts.isNotEmpty) {
      _accountId = accounts.first.id;
      _fromId = accounts.first.id;
      if (accounts.length > 1) _toId = accounts[1].id;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _partyController.dispose();
    _noteController.dispose();
    _quickController.dispose();
    super.dispose();
  }

  List<FinanceAccount> _accountsFrom(AsyncValue<FinanceDashboardState> async) {
    final value = async.value;
    return value is FinanceDashboardData
        ? value.accounts
        : const <FinanceAccount>[];
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.utc(2020),
      lastDate: DateTime.utc(2100),
    );
    if (picked == null) return;
    setState(() => _date = financeDayOnly(picked));
  }

  FinanceAccount? _findAccount(List<FinanceAccount> accounts, String? id) {
    for (final account in accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  Future<void> _submit(List<FinanceAccount> accounts) async {
    if (_busy) return;
    final strings = FinanceStrings.of(context);
    final rawAmount = _amountController.text.trim();
    final amount = parseMoneyInput(rawAmount);
    String? amountError;
    if (rawAmount.isEmpty) {
      amountError = strings.amountRequired;
    } else if (amount == null) {
      amountError = rawAmount.startsWith('-')
          ? strings.amountNegative
          : strings.amountInvalid;
    } else if (!amount.isPositive) {
      amountError = strings.amountPositive;
    }
    String? walletError;
    FinanceAccount? account;
    FinanceAccount? from;
    FinanceAccount? to;
    if (_mode == ManualEntryMode.transfer) {
      from = _findAccount(accounts, _fromId);
      to = _findAccount(accounts, _toId);
      if (from == null || to == null || from.id == to.id) {
        walletError = strings.transferAccountsRequired;
      } else if (from.currency != to.currency) {
        walletError = strings.transferCurrencyMismatch;
      }
    } else {
      account = _findAccount(accounts, _accountId);
      if (account == null) walletError = strings.accountRequired;
    }
    if (amountError != null || walletError != null) {
      setState(() {
        _amountError = amountError;
        _walletError = walletError;
        _submitError = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _amountError = null;
      _walletError = null;
      _submitError = null;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final note = _noteController.text.trim();
    final party = _partyController.text.trim();
    final occurredAt = _date.toUtc().toIso8601String();
    final bool ok;
    if (_mode == ManualEntryMode.transfer) {
      ok = await controller.createTransfer(
        fromAccountId: from!.id,
        toAccountId: to!.id,
        amount: amount!.toStorageString(),
        currency: from.currency,
        note: note.isEmpty ? null : note,
        occurredAt: occurredAt,
      );
    } else {
      final isExpense = _mode == ManualEntryMode.expense;
      ok = await controller.createManualTransaction(
        accountId: account!.id,
        direction: isExpense ? 'debit' : 'credit',
        amount: amount!.toStorageString(),
        currency: account.currency,
        merchant: party.isEmpty ? null : party,
        intentBucket: isExpense ? _bucket?.wireValue : null,
        note: note.isEmpty ? null : note,
        occurredAt: occurredAt,
      );
    }
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _busy = false;
        _submitError = strings.failureMessage(
          controller.lastFailure?.code,
          fallback: strings.saveFailed,
        );
      });
      return;
    }
    final created = controller.lastCreatedTransaction;
    final message = switch (_mode) {
      ManualEntryMode.expense => strings.addedExpense,
      ManualEntryMode.income => strings.addedIncome,
      ManualEntryMode.transfer => strings.addedTransfer,
    };
    Navigator.of(context).pop();
    showFinanceMessengerSnack(
      messenger,
      message,
      actionLabel: _mode == ManualEntryMode.transfer ? null : strings.undo,
      onAction: _mode == ManualEntryMode.transfer || created == null
          ? null
          : () async {
              final undone = await controller.deleteTransaction(created.id);
              if (!undone) {
                showFinanceMessengerSnack(messenger, strings.undoFailed);
              }
            },
    );
  }

  Future<void> _quickSubmit() async {
    if (_busy) return;
    final strings = FinanceStrings.of(context);
    final text = _quickController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _busy = true;
      _quickError = null;
      _submitError = null;
    });
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final ok = await controller.quickAdd(text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = false;
      _quickError = strings.failureMessage(
        controller.lastFailure?.code,
        fallback: strings.manualEntryFailed,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = FinanceStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final accounts = _accountsFrom(
      ref.watch(financeDashboardControllerProvider),
    );
    final title = switch (_mode) {
      ManualEntryMode.expense => strings.manualEntryTitle,
      ManualEntryMode.income => strings.addIncome,
      ManualEntryMode.transfer => strings.transferAction,
    };
    final selectedAccount = _findAccount(accounts, _accountId);
    return FinanceSheetFrame(
      title: title,
      closeTooltip: strings.close,
      onClose: _busy ? null : () => Navigator.of(context).pop(),
      children: [
        Row(
          children: [
            Expanded(
              child: FinancePill(
                label: strings.segmentedExpense,
                color: LifeOSTokens.statusWarning,
                selected: _mode == ManualEntryMode.expense,
                onTap: _busy
                    ? null
                    : () => setState(() => _mode = ManualEntryMode.expense),
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            Expanded(
              child: FinancePill(
                label: strings.segmentedIncome,
                color: LifeOSTokens.pillarHealth,
                selected: _mode == ManualEntryMode.income,
                onTap: _busy
                    ? null
                    : () => setState(() => _mode = ManualEntryMode.income),
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            Expanded(
              child: FinancePill(
                label: strings.segmentedTransfer,
                color: LifeOSTokens.pillarFinance,
                selected: _mode == ManualEntryMode.transfer,
                onTap: _busy
                    ? null
                    : () => setState(() => _mode = ManualEntryMode.transfer),
              ),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (accounts.isEmpty)
          Text(
            strings.noWalletsForEntry,
            style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
          )
        else if (_mode == ManualEntryMode.transfer) ...[
          Text(strings.transferFromLabel, style: theme.textTheme.labelMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            children: [
              for (final account in accounts)
                FinancePill(
                  label: account.name,
                  color: LifeOSTokens.pillarFinance,
                  selected: _fromId == account.id,
                  onTap: _busy
                      ? null
                      : () => setState(() => _fromId = account.id),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(strings.transferToLabel, style: theme.textTheme.labelMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            children: [
              for (final account in accounts)
                FinancePill(
                  label: account.name,
                  color: LifeOSTokens.pillarFinance,
                  selected: _toId == account.id,
                  onTap: _busy
                      ? null
                      : () => setState(() => _toId = account.id),
                ),
            ],
          ),
        ] else ...[
          Text(strings.walletLabel, style: theme.textTheme.labelMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            children: [
              for (final account in accounts)
                FinancePill(
                  label: account.name,
                  color: LifeOSTokens.pillarFinance,
                  selected: _accountId == account.id,
                  onTap: _busy
                      ? null
                      : () => setState(() => _accountId = account.id),
                ),
            ],
          ),
        ],
        if (_walletError != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            _walletError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOSTokens.statusUrgent,
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          controller: _amountController,
          enabled: !_busy,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: strings.amountLabel,
            errorText: _amountError,
            suffixText: _mode == ManualEntryMode.transfer
                ? null
                : selectedAccount?.currency,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            ),
          ),
          onChanged: (_) {
            if (_amountError != null) setState(() => _amountError = null);
          },
        ),
        if (_mode != ManualEntryMode.transfer) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          TextField(
            controller: _partyController,
            enabled: !_busy,
            decoration: InputDecoration(
              labelText: strings.partyLabel,
              hintText: strings.partyHint,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(
                  LifeOSTokens.radiusCardIos,
                ),
              ),
            ),
          ),
        ],
        if (_mode == ManualEntryMode.expense) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.bucketSelectorLabel,
            style: theme.textTheme.labelMedium,
          ),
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
                  onTap: _busy
                      ? null
                      : () => setState(
                          () => _bucket = _bucket == bucket ? null : bucket,
                        ),
                ),
            ],
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          controller: _noteController,
          enabled: !_busy,
          decoration: InputDecoration(
            labelText: strings.noteLabel,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            ),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.dateLabel,
                    style: theme.textTheme.labelMedium,
                  ),
                  const SizedBox(height: LifeOSTokens.spaceXs / 2),
                  Text(
                    financeDateLabel(_date, arabic: strings.isArabic),
                    style: theme.textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  LifeOSTokens.spaceTouchTarget,
                  LifeOSTokens.spaceTouchTarget,
                ),
              ),
              onPressed: _busy ? null : _pickDate,
              child: Text(strings.pickDate),
            ),
          ],
        ),
        if (_submitError != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            _submitError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOSTokens.statusUrgent,
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(
          label: _busy ? strings.saving : strings.saveTransaction,
          onPressed: (_busy || accounts.isEmpty)
              ? null
              : () => _submit(accounts),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Divider(
          height: 1,
          color: theme.brightness == Brightness.dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.quickAddLabel, style: theme.textTheme.labelMedium),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TextField(
          controller: _quickController,
          enabled: !_busy,
          onSubmitted: (_) => _quickSubmit(),
          style: theme.textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: strings.manualEntryHint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            ),
          ),
        ),
        if (_quickError != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            _quickError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOSTokens.statusUrgent,
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: strings.manualEntrySubmit,
          onPressed: _busy ? null : _quickSubmit,
        ),
        LifeOsTextButton(
          label: strings.cancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
