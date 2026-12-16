/// Manual subscription registration sheet (TASK-402B; Doc 03 §5.2-7
/// "allows manual registration with renewal date, cost, and billing cycle").
///
/// Subscriptions detected automatically from Finance arrive through the
/// backend sync; this sheet covers manual entry via
/// `POST /api/v1/knowledge/subscriptions`.
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_decimal.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_choice_chip.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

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
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (context) => RegisterSubscriptionSheet(onRegister: onRegister),
);

/// The sheet body rendered inside the modal bottom sheet.
class RegisterSubscriptionSheet extends StatefulWidget {
  /// Creates the register-subscription sheet.
  const RegisterSubscriptionSheet({required this.onRegister, super.key});

  /// Persists the subscription; `true` closes the sheet.
  final Future<bool> Function({
    required String providerName,
    required BillingCycle billingCycle,
    required String cost,
    required String currency,
    String? nextRenewalDate,
  })
  onRegister;

  @override
  State<RegisterSubscriptionSheet> createState() =>
      _RegisterSubscriptionSheetState();
}

class _RegisterSubscriptionSheetState extends State<RegisterSubscriptionSheet> {
  final _provider = TextEditingController();
  final _cost = TextEditingController();
  final _currency = TextEditingController(text: 'EGP');
  final _renewal = TextEditingController();
  BillingCycle _cycle = BillingCycle.monthly;
  bool _busy = false;
  bool _failed = false;
  bool _invalid = false;

  @override
  void dispose() {
    _provider.dispose();
    _cost.dispose();
    _currency.dispose();
    _renewal.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final provider = _provider.text.trim();
    final cost = KnowledgeAmount.tryParse(_cost.text);
    if (provider.isEmpty || cost == null || cost.isNegative) {
      // Never let the primary CTA look broken on missing/invalid input
      // (TASK-402B review round 1 — same defect class as intake finding 7).
      setState(() {
        _invalid = true;
        _failed = false;
      });
      return;
    }
    setState(() {
      _busy = true;
      _failed = false;
      _invalid = false;
    });
    final currencyText = _currency.text.trim();
    final renewalText = _renewal.text.trim();
    final ok = await widget.onRegister(
      providerName: provider,
      billingCycle: _cycle,
      cost: cost.toStorageString(),
      currency: currencyText.isEmpty ? 'EGP' : currencyText,
      nextRenewalDate: renewalText.isEmpty ? null : renewalText,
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
    final surface = dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight;
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
    );
    return Material(
      color: surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadiusDirectional.vertical(
        top: Radius.circular(LifeOSTokens.radiusSheet),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.registerSheetTitle,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                TextField(
                  controller: _provider,
                  style: theme.textTheme.bodyMedium,
                  onChanged: (_) {
                    if (_invalid) setState(() => _invalid = false);
                  },
                  decoration: InputDecoration(
                    hintText: strings.providerHint,
                    border: fieldBorder,
                  ),
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                Text(
                  strings.billingCycleLabel,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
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
                        onTap: _busy
                            ? null
                            : () => setState(() => _cycle = cycle),
                      ),
                  ],
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                TextField(
                  controller: _cost,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: theme.textTheme.bodyMedium,
                  onChanged: (_) {
                    if (_invalid) setState(() => _invalid = false);
                  },
                  decoration: InputDecoration(
                    hintText: strings.costHint,
                    border: fieldBorder,
                  ),
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                TextField(
                  controller: _currency,
                  style: theme.textTheme.bodyMedium,
                  decoration: InputDecoration(
                    hintText: strings.currencyHint,
                    border: fieldBorder,
                  ),
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                TextField(
                  controller: _renewal,
                  style: theme.textTheme.bodyMedium,
                  decoration: InputDecoration(
                    hintText: strings.nextRenewalHint,
                    border: fieldBorder,
                  ),
                ),
                if (_invalid) ...[
                  const SizedBox(height: LifeOSTokens.spaceXs),
                  Text(
                    strings.registerInvalid,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: dark
                          ? LifeOSTokens.statusWarning
                          : LifeOSTokens.textPrimaryLight,
                    ),
                  ),
                ],
                if (_failed) ...[
                  const SizedBox(height: LifeOSTokens.spaceXs),
                  Text(
                    strings.registerFailed,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: dark
                          ? LifeOSTokens.statusUrgent
                          : LifeOSTokens.textPrimaryLight,
                    ),
                  ),
                ],
                const SizedBox(height: LifeOSTokens.spaceSm),
                LifeOsButton(
                  label: strings.registerConfirm,
                  onPressed: _busy ? null : _submit,
                ),
                LifeOsTextButton(
                  label: strings.cancel,
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
