/// Wallet create / edit / adjust-balance sheets and the delete flow.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/domain/finance_input.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The six wallet account types supported by the server contract.
const List<String> walletAccountTypes = [
  'cash',
  'bank',
  'wallet',
  'credit_card',
  'investment',
  'business',
];

/// Selectable ISO currency codes for new wallets.
const List<String> walletCurrencies = ['EGP', 'USD', 'EUR', 'SAR'];

/// Opens the new-wallet sheet.
Future<void> showAddWalletSheet(BuildContext context) => showFinanceSheet<void>(
  context: context,
  builder: (context) => const WalletFormSheet(),
);

/// Opens the edit-wallet sheet prefilled from [account].
Future<void> showEditWalletSheet(
  BuildContext context,
  FinanceAccount account,
) => showFinanceSheet<void>(
  context: context,
  builder: (context) => WalletFormSheet(account: account),
);

/// Opens the adjust-balance (reconcile) sheet for [account].
Future<void> showAdjustBalanceSheet(
  BuildContext context,
  FinanceAccount account,
) => showFinanceSheet<void>(
  context: context,
  builder: (context) => AdjustBalanceSheet(account: account),
);

/// Confirms and deletes [account], mapping 409 conflicts to calm copy.
Future<void> runDeleteWalletFlow(
  BuildContext context,
  WidgetRef ref,
  FinanceAccount account,
  FinanceStrings strings,
) async {
  final confirmed = await showFinanceConfirmDialog(
    context: context,
    title: strings.deleteWalletConfirmTitle,
    message: strings.deleteWalletConfirmMessage,
    confirmLabel: strings.deleteWallet,
    cancelLabel: strings.cancel,
  );
  if (!confirmed || !context.mounted) return;
  final controller = ref.read(financeDashboardControllerProvider.notifier);
  final ok = await controller.deleteWallet(account.id);
  if (!context.mounted) return;
  if (ok) {
    showFinanceSnack(context, strings.walletDeleted);
    return;
  }
  showFinanceSnack(
    context,
    strings.failureMessage(
      controller.lastFailure?.code,
      fallback: strings.walletSaveFailed,
    ),
  );
}

InputDecoration _financeFieldDecoration(
  ThemeData theme, {
  String? label,
  String? hint,
  String? error,
  String? helper,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    errorText: error,
    helperText: helper,
    helperMaxLines: 3,
    errorMaxLines: 3,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
    ),
  );
}

/// Create / edit wallet form (name, six types, currency, opening balance).
class WalletFormSheet extends ConsumerStatefulWidget {
  /// Creates the wallet form sheet; omit [account] for a new wallet.
  const WalletFormSheet({this.account, super.key});

  /// Wallet being edited, or null when creating.
  final FinanceAccount? account;

  @override
  ConsumerState<WalletFormSheet> createState() => _WalletFormSheetState();
}

class _WalletFormSheetState extends ConsumerState<WalletFormSheet> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.account?.name ?? '',
  );
  final _openingController = TextEditingController();
  late String _type = widget.account?.accountType ?? 'wallet';
  late String _currency = widget.account?.currency ?? 'EGP';
  String? _nameError;
  String? _openingError;
  String? _submitError;
  bool _busy = false;

  bool get _isEdit => widget.account != null;

  @override
  void dispose() {
    _nameController.dispose();
    _openingController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final strings = FinanceStrings.of(context);
    final name = _nameController.text.trim();
    String? nameError;
    if (name.isEmpty) {
      nameError = strings.walletNameRequired;
    } else if (name.length > 80) {
      nameError = strings.walletNameTooLong;
    }
    String? openingError;
    String? openingStorage;
    if (!_isEdit) {
      final raw = _openingController.text.trim();
      if (raw.isNotEmpty) {
        final parsed = parseMoneyInput(raw);
        if (parsed == null) {
          openingError = raw.startsWith('-')
              ? strings.openingBalanceNegative
              : strings.openingBalanceInvalid;
        } else {
          openingStorage = parsed.toStorageString();
        }
      }
    }
    if (nameError != null || openingError != null) {
      setState(() {
        _nameError = nameError;
        _openingError = openingError;
        _submitError = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _nameError = null;
      _openingError = null;
      _submitError = null;
    });
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final account = widget.account;
    final bool ok;
    if (account == null) {
      ok = await controller.addWallet(
        name: name,
        accountType: _type,
        currency: _currency,
        openingBalance: openingStorage,
      );
    } else {
      ok = await controller.updateWallet(
        id: account.id,
        name: name,
        accountType: _type,
        currency: _currency,
      );
    }
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = false;
      _submitError = strings.failureMessage(
        controller.lastFailure?.code,
        fallback: account == null
            ? strings.walletCreateFailed
            : strings.walletSaveFailed,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = FinanceStrings.of(context);
    final theme = Theme.of(context);
    return FinanceSheetFrame(
      title: _isEdit ? strings.editWalletTitle : strings.newWalletTitle,
      closeTooltip: strings.close,
      onClose: _busy ? null : () => Navigator.of(context).pop(),
      children: [
        TextField(
          controller: _nameController,
          enabled: !_busy,
          textInputAction: TextInputAction.next,
          decoration: _financeFieldDecoration(
            theme,
            label: strings.walletNameLabel,
            hint: strings.walletNameHint,
            error: _nameError,
          ),
          onChanged: (_) {
            if (_nameError != null) setState(() => _nameError = null);
          },
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.walletTypeLabel, style: theme.textTheme.labelMedium),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            for (final type in walletAccountTypes)
              FinancePill(
                label: strings.walletTypeLabelFor(type),
                color: LifeOSTokens.pillarFinance,
                selected: _type == type,
                onTap: _busy ? null : () => setState(() => _type = type),
              ),
          ],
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
        if (!_isEdit) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          TextField(
            controller: _openingController,
            enabled: !_busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: _financeFieldDecoration(
              theme,
              label: strings.openingBalanceLabel,
              hint: strings.openingBalanceHint,
              error: _openingError,
            ),
            onChanged: (_) {
              if (_openingError != null) setState(() => _openingError = null);
            },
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
          label: _busy
              ? strings.saving
              : (_isEdit ? strings.save : strings.addWallet),
          onPressed: _busy ? null : _submit,
        ),
        LifeOsTextButton(
          label: strings.cancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// Reconcile sheet that records the wallet's real balance.
class AdjustBalanceSheet extends ConsumerStatefulWidget {
  /// Creates the adjust-balance sheet.
  const AdjustBalanceSheet({required this.account, super.key});

  /// Wallet being reconciled.
  final FinanceAccount account;

  @override
  ConsumerState<AdjustBalanceSheet> createState() => _AdjustBalanceSheetState();
}

class _AdjustBalanceSheetState extends ConsumerState<AdjustBalanceSheet> {
  late final TextEditingController _balanceController = TextEditingController(
    text: formatMoneyForInput(widget.account.balance),
  );
  final _noteController = TextEditingController();
  String? _balanceError;
  String? _submitError;
  bool _busy = false;

  @override
  void dispose() {
    _balanceController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final strings = FinanceStrings.of(context);
    final raw = _balanceController.text.trim();
    final parsed = parseMoneyInput(
      raw,
      allowNegative: widget.account.isLiability,
    );
    if (parsed == null) {
      setState(() {
        _balanceError = raw.startsWith('-')
            ? strings.openingBalanceNegative
            : strings.actualBalanceInvalid;
        _submitError = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _balanceError = null;
      _submitError = null;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final note = _noteController.text.trim();
    final ok = await controller.reconcileWallet(
      id: widget.account.id,
      actualBalance: parsed.toStorageString(),
      note: note.isEmpty ? null : note,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showFinanceMessengerSnack(messenger, strings.balanceAdjusted);
      return;
    }
    setState(() {
      _busy = false;
      _submitError = strings.failureMessage(
        controller.lastFailure?.code,
        fallback: strings.walletSaveFailed,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = FinanceStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return FinanceSheetFrame(
      title: strings.adjustBalanceTitle,
      closeTooltip: strings.close,
      onClose: _busy ? null : () => Navigator.of(context).pop(),
      children: [
        Text(
          widget.account.name,
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.adjustBalanceHelp,
          style: theme.textTheme.bodySmall?.copyWith(color: secondary),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          controller: _balanceController,
          enabled: !_busy,
          keyboardType: const TextInputType.numberWithOptions(
            signed: true,
            decimal: true,
          ),
          decoration: _financeFieldDecoration(
            theme,
            label: strings.actualBalanceLabel,
            error: _balanceError,
          ),
          onChanged: (_) {
            if (_balanceError != null) setState(() => _balanceError = null);
          },
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          controller: _noteController,
          enabled: !_busy,
          decoration: _financeFieldDecoration(
            theme,
            label: strings.adjustBalanceNote,
          ),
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
          label: _busy ? strings.saving : strings.adjustBalanceAction,
          onPressed: _busy ? null : _submit,
        ),
        LifeOsTextButton(
          label: strings.cancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
