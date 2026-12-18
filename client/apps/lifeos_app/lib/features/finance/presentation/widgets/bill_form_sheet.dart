/// Recurring bill create / edit / delete form sheet.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/domain/finance_input.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/l10n/finance_dates.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/wallet_form_sheet.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the add/edit recurring bill sheet; pass [schedule] to edit.
Future<void> showBillFormSheet(
  BuildContext context, {
  RecurringSchedule? schedule,
}) => showFinanceSheet<void>(
  context: context,
  builder: (context) => BillFormSheet(schedule: schedule),
);

/// Add / edit / delete recurring bill form.
class BillFormSheet extends ConsumerStatefulWidget {
  /// Creates the bill form; omit [schedule] for a new bill.
  const BillFormSheet({this.schedule, super.key});

  /// Existing schedule when editing.
  final RecurringSchedule? schedule;

  @override
  ConsumerState<BillFormSheet> createState() => _BillFormSheetState();
}

class _BillFormSheetState extends ConsumerState<BillFormSheet> {
  late final TextEditingController _titleController = TextEditingController(
    text: widget.schedule?.title ?? '',
  );
  late final TextEditingController _amountController = TextEditingController(
    text: widget.schedule == null
        ? ''
        : formatMoneyForInput(widget.schedule!.amount),
  );
  late final TextEditingController _leadController = TextEditingController(
    text: '${widget.schedule?.alertLeadHours ?? 72}',
  );
  late String _direction = widget.schedule?.direction ?? 'bill';
  late String _currency = widget.schedule?.currency ?? 'EGP';
  late String _cadence = widget.schedule?.cadence ?? 'monthly';
  late DateTime _dueDate =
      parseIsoDate(widget.schedule?.nextDueDate) ??
      financeDayOnly(DateTime.now().toUtc());
  late String? _accountId = widget.schedule?.accountId;
  String? _titleError;
  String? _amountError;
  String? _leadError;
  String? _submitError;
  bool _busy = false;

  bool get _isEdit => widget.schedule != null;

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _leadController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.utc(2020),
      lastDate: DateTime.utc(2100),
    );
    if (picked == null) return;
    setState(() => _dueDate = financeDayOnly(picked));
  }

  Future<void> _submit() async {
    if (_busy) return;
    final strings = FinanceStrings.of(context);
    final title = _titleController.text.trim();
    final rawAmount = _amountController.text.trim();
    final amount = parseMoneyInput(rawAmount);
    final lead = int.tryParse(_leadController.text.trim());
    String? titleError;
    String? amountError;
    String? leadError;
    if (title.isEmpty) {
      titleError = strings.billTitleRequired;
    }
    if (amount == null) {
      amountError = rawAmount.startsWith('-')
          ? strings.amountNegative
          : strings.amountInvalid;
    } else if (!amount.isPositive) {
      amountError = strings.amountPositive;
    }
    if (lead == null || lead < 1 || lead > 168) {
      leadError = strings.billAlertLeadInvalid;
    }
    if (titleError != null || amountError != null || leadError != null) {
      setState(() {
        _titleError = titleError;
        _amountError = amountError;
        _leadError = leadError;
        _submitError = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _titleError = null;
      _amountError = null;
      _leadError = null;
      _submitError = null;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final ok = await controller.saveBill(
      title: title,
      direction: _direction,
      amount: amount!.toStorageString(),
      currency: _currency,
      cadence: _cadence,
      nextDueDate: formatIsoDate(_dueDate),
      id: widget.schedule?.id,
      accountId: _accountId,
      alertLeadHours: lead,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showFinanceMessengerSnack(messenger, strings.billSaved);
      return;
    }
    setState(() {
      _busy = false;
      _submitError = strings.failureMessage(
        controller.lastFailure?.code,
        fallback: strings.billSaveFailed,
      );
    });
  }

  Future<void> _delete() async {
    final schedule = widget.schedule;
    if (schedule == null || _busy) return;
    final strings = FinanceStrings.of(context);
    final confirmed = await showFinanceConfirmDialog(
      context: context,
      title: strings.billDeleteConfirmTitle,
      message: strings.billDeleteConfirmMessage,
      confirmLabel: strings.delete,
      cancelLabel: strings.cancel,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _submitError = null;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final ok = await controller.deleteBill(schedule.id);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showFinanceMessengerSnack(messenger, strings.billDeleted);
      return;
    }
    setState(() {
      _busy = false;
      _submitError = strings.failureMessage(
        controller.lastFailure?.code,
        fallback: strings.billActionFailed,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = FinanceStrings.of(context);
    final theme = Theme.of(context);
    final accounts = ref.watch(financeDashboardControllerProvider).value;
    final wallets = accounts is FinanceDashboardData
        ? accounts.accounts
        : const <FinanceAccount>[];
    return FinanceSheetFrame(
      title: _isEdit ? strings.edit : strings.billAdd,
      closeTooltip: strings.close,
      onClose: _busy ? null : () => Navigator.of(context).pop(),
      children: [
        TextField(
          controller: _titleController,
          enabled: !_busy,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: strings.billTitleLabel,
            errorText: _titleError,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            ),
          ),
          onChanged: (_) {
            if (_titleError != null) setState(() => _titleError = null);
          },
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.billTypeLabel, style: theme.textTheme.labelMedium),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            FinancePill(
              label: strings.billTypeBill,
              color: LifeOSTokens.statusWarning,
              selected: _direction == 'bill',
              onTap: _busy ? null : () => setState(() => _direction = 'bill'),
            ),
            FinancePill(
              label: strings.billTypeIncome,
              color: LifeOSTokens.pillarHealth,
              selected: _direction == 'income',
              onTap: _busy ? null : () => setState(() => _direction = 'income'),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          controller: _amountController,
          enabled: !_busy,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: strings.billAmountLabel,
            errorText: _amountError,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            ),
          ),
          onChanged: (_) {
            if (_amountError != null) setState(() => _amountError = null);
          },
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.currencyLabel, style: theme.textTheme.labelMedium),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            for (final currency in walletCurrencies)
              FinancePill(
                label: currency,
                color: LifeOSTokens.pillarFinance,
                selected: _currency == currency,
                onTap: _busy
                    ? null
                    : () => setState(() => _currency = currency),
              ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.billCadenceLabel, style: theme.textTheme.labelMedium),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            for (final cadence in const ['weekly', 'monthly', 'custom'])
              FinancePill(
                label: strings.cadenceLabel(cadence),
                color: LifeOSTokens.pillarFinance,
                selected: _cadence == cadence,
                onTap: _busy ? null : () => setState(() => _cadence = cadence),
              ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.billNextDueLabel, style: theme.textTheme.labelMedium),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Row(
          children: [
            Expanded(
              child: Text(
                financeDateLabel(_dueDate, arabic: strings.isArabic),
                style: theme.textTheme.bodyLarge,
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
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          controller: _leadController,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: strings.billAlertLeadLabel,
            errorText: _leadError,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            ),
          ),
          onChanged: (_) {
            if (_leadError != null) setState(() => _leadError = null);
          },
        ),
        if (wallets.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(strings.billAccountLabel, style: theme.textTheme.labelMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            children: [
              FinancePill(
                label: strings.walletUnresolved,
                color: LifeOSTokens.pillarFinance,
                selected: _accountId == null,
                onTap: _busy ? null : () => setState(() => _accountId = null),
              ),
              for (final account in wallets)
                FinancePill(
                  label: account.name,
                  color: LifeOSTokens.pillarFinance,
                  selected: _accountId == account.id,
                  onTap: _busy
                      ? null
                      : () => setState(
                          () => _accountId = _accountId == account.id
                              ? null
                              : account.id,
                        ),
                ),
            ],
          ),
        ],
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
          label: _busy ? strings.saving : strings.billSave,
          onPressed: _busy ? null : _submit,
        ),
        if (_isEdit)
          LifeOsTextButton(
            label: strings.delete,
            onPressed: _busy ? null : _delete,
          ),
        LifeOsTextButton(
          label: strings.cancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
