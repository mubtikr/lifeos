/// Subscription create/edit sheet (TASK-402B; T-P3-02; Doc 03 §5.2-7).
///
/// Manual registration via `POST /api/v1/knowledge/subscriptions` and editing
/// or date fixing via `PATCH /api/v1/knowledge/subscriptions/{id}`. Currency
/// is chosen from chips (no free-text ISO codes) and the renewal date uses a
/// localized date picker instead of a raw `YYYY-MM-DD` field.
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_audit.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_decimal.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_choice_chip.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_sheet_frame.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

const List<String> _currencyCodes = ['EGP', 'USD', 'SAR'];

String _isoDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

/// Opens the register-subscription sheet.
Future<void> showRegisterSubscriptionSheet(
  BuildContext context, {
  required Future<bool> Function({
    required String providerName,
    required BillingCycle billingCycle,
    required String cost,
    required String currency,
    String? nextRenewalDate,
  })
  onRegister,
  DateTime? today,
}) => showKnowledgeSheet<void>(
  context,
  builder: (sheetContext) {
    final strings = KnowledgeStrings.of(sheetContext);
    return _SubscriptionForm(
      title: strings.registerSheetTitle,
      confirmLabel: strings.registerConfirm,
      failureMessage: strings.registerFailed,
      today: today ?? DateTime.now(),
      onSave:
          ({
            required providerName,
            required cost,
            required currency,
            required billingCycle,
            nextRenewalDate,
          }) => onRegister(
            providerName: providerName,
            billingCycle: billingCycle,
            cost: cost,
            currency: currency,
            nextRenewalDate: nextRenewalDate,
          ),
    );
  },
);

/// Opens the edit-subscription sheet for [subscription].
Future<void> showEditSubscriptionSheet(
  BuildContext context, {
  required KnowledgeSubscriptionView subscription,
  required Future<bool> Function({
    required String providerName,
    required String cost,
    required String currency,
    required BillingCycle billingCycle,
    required bool clearNextRenewalDate,
    String? nextRenewalDate,
  })
  onSave,
  required DateTime today,
}) => showKnowledgeSheet<void>(
  context,
  builder: (sheetContext) {
    final strings = KnowledgeStrings.of(sheetContext);
    return _SubscriptionForm(
      title: strings.editSubscriptionTitle,
      confirmLabel: strings.saveChanges,
      failureMessage: strings.subscriptionUpdateFailed,
      today: today,
      initialProvider: subscription.providerName,
      initialCost:
          KnowledgeAmount.tryParse(subscription.cost)?.format() ??
          subscription.cost,
      initialCurrency: subscription.currency,
      initialCycle: subscription.billingCycle,
      initialRenewal: parseDateOnly(subscription.nextRenewalDate),
      onSave:
          ({
            required providerName,
            required cost,
            required currency,
            required billingCycle,
            nextRenewalDate,
          }) => onSave(
            providerName: providerName,
            cost: cost,
            currency: currency,
            billingCycle: billingCycle,
            nextRenewalDate: nextRenewalDate,
            clearNextRenewalDate:
                nextRenewalDate == null && subscription.nextRenewalDate != null,
          ),
    );
  },
);

class _SubscriptionForm extends StatefulWidget {
  const _SubscriptionForm({
    required this.title,
    required this.confirmLabel,
    required this.failureMessage,
    required this.today,
    required this.onSave,
    this.initialProvider = '',
    this.initialCost = '',
    this.initialCurrency = 'EGP',
    this.initialCycle = BillingCycle.monthly,
    this.initialRenewal,
  });

  final String title;
  final String confirmLabel;
  final String failureMessage;
  final DateTime today;
  final String initialProvider;
  final String initialCost;
  final String initialCurrency;
  final BillingCycle initialCycle;
  final DateTime? initialRenewal;
  final Future<bool> Function({
    required String providerName,
    required String cost,
    required String currency,
    required BillingCycle billingCycle,
    String? nextRenewalDate,
  })
  onSave;

  @override
  State<_SubscriptionForm> createState() => _SubscriptionFormState();
}

class _SubscriptionFormState extends State<_SubscriptionForm> {
  late final TextEditingController _provider;
  late final TextEditingController _cost;
  late String _currency;
  late BillingCycle _cycle;
  DateTime? _renewal;
  bool _busy = false;
  bool _failed = false;
  bool _providerMissing = false;
  bool _costInvalid = false;

  @override
  void initState() {
    super.initState();
    _provider = TextEditingController(text: widget.initialProvider);
    _cost = TextEditingController(text: widget.initialCost);
    _currency = widget.initialCurrency;
    _cycle = widget.initialCycle;
    _renewal = widget.initialRenewal;
  }

  @override
  void dispose() {
    _provider.dispose();
    _cost.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = widget.today;
    final initial = _renewal ?? today.add(const Duration(days: 30));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 10),
    );
    if (!mounted || picked == null) return;
    setState(() => _renewal = picked);
  }

  Future<void> _submit() async {
    if (_busy) return;
    final provider = _provider.text.trim();
    final cost = KnowledgeAmount.tryParse(_cost.text);
    final providerMissing = provider.isEmpty;
    final costInvalid = cost == null || cost.isNegative;
    if (providerMissing || costInvalid) {
      // Never let the primary CTA look broken on missing/invalid input
      // (TASK-402B review round 1 — same defect class as intake finding 7).
      setState(() {
        _providerMissing = providerMissing;
        _costInvalid = costInvalid;
        _failed = false;
      });
      return;
    }
    setState(() {
      _busy = true;
      _failed = false;
      _providerMissing = false;
      _costInvalid = false;
    });
    final renewal = _renewal;
    final ok = await widget.onSave(
      providerName: provider,
      cost: cost.toStorageString(),
      currency: _currency,
      billingCycle: _cycle,
      nextRenewalDate: renewal == null ? null : _isoDate(renewal),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = KnowledgeStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
    );
    final labelStyle = theme.textTheme.labelLarge?.copyWith(color: secondary);
    final errorStyle = theme.textTheme.bodySmall?.copyWith(
      color: dark ? LifeOSTokens.statusWarning : LifeOSTokens.textPrimaryLight,
    );
    final currencies = [
      ..._currencyCodes,
      if (!_currencyCodes.contains(_currency)) _currency,
    ];
    final renewal = _renewal;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.title, style: theme.textTheme.titleMedium),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.providerLabel, style: labelStyle),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TextField(
          key: const ValueKey<String>('subscription-provider-field'),
          controller: _provider,
          style: theme.textTheme.bodyMedium,
          onChanged: (_) {
            if (_providerMissing) setState(() => _providerMissing = false);
          },
          decoration: InputDecoration(
            hintText: strings.providerHint,
            border: fieldBorder,
          ),
        ),
        if (_providerMissing) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(strings.providerRequired, style: errorStyle),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.costLabel, style: labelStyle),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TextField(
          key: const ValueKey<String>('subscription-cost-field'),
          controller: _cost,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: theme.textTheme.bodyMedium,
          onChanged: (_) {
            if (_costInvalid) setState(() => _costInvalid = false);
          },
          decoration: InputDecoration(
            hintText: strings.costHint,
            border: fieldBorder,
          ),
        ),
        if (_costInvalid) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(strings.costInvalid, style: errorStyle),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.currencyLabel, style: labelStyle),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            for (final code in currencies)
              KnowledgeChoiceChip(
                key: ValueKey<String>('currency-$code'),
                label: code,
                selected: _currency == code,
                onTap: _busy ? null : () => setState(() => _currency = code),
              ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.billingCycleLabel, style: labelStyle),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            for (final cycle in BillingCycle.values)
              KnowledgeChoiceChip(
                key: ValueKey<String>('billing-cycle-${cycle.name}'),
                label: strings.cycleLabel(cycle),
                selected: _cycle == cycle,
                onTap: _busy ? null : () => setState(() => _cycle = cycle),
              ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.nextRenewalHint, style: labelStyle),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey<String>('renewal-date-pick'),
                onPressed: _busy ? null : _pickDate,
                icon: const Icon(Icons.calendar_today, size: 18),
                label: Text(
                  renewal == null
                      ? strings.pickDate
                      : strings.formatDate(renewal),
                ),
              ),
            ),
            if (renewal != null)
              IconButton(
                key: const ValueKey<String>('renewal-date-clear'),
                tooltip: strings.clearDate,
                icon: const Icon(Icons.close),
                onPressed: _busy ? null : () => setState(() => _renewal = null),
              ),
          ],
        ),
        if (_failed) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            widget.failureMessage,
            style: theme.textTheme.bodySmall?.copyWith(
              color: dark
                  ? LifeOSTokens.statusUrgent
                  : LifeOSTokens.textPrimaryLight,
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(
          key: const ValueKey<String>('subscription-save'),
          label: widget.confirmLabel,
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
