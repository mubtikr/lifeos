/// Recurring bills card driven by the 72h pre-charge alerts (plan D11).
library;

import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/amount_text.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Lists upcoming recurring bills/income with pay, snooze and edit actions.
class RecurringBillsCard extends StatelessWidget {
  /// Creates the recurring bills card.
  const RecurringBillsCard({
    required this.alerts,
    required this.strings,
    required this.onMarkPaid,
    required this.onSnooze,
    required this.onEdit,
    required this.onAdd,
    super.key,
  });

  /// Pre-charge alerts from the API.
  final List<RecurringBillAlert> alerts;

  /// Localized copy.
  final FinanceStrings strings;

  /// Marks an alert's schedule paid.
  final ValueChanged<RecurringBillAlert> onMarkPaid;

  /// Pushes an alert's schedule forward by one day.
  final ValueChanged<RecurringBillAlert> onSnooze;

  /// Opens the edit form for an alert's schedule.
  final ValueChanged<RecurringBillAlert> onEdit;

  /// Opens the add-bill form.
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final border = theme.brightness == Brightness.dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.billsTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    LifeOSTokens.spaceTouchTarget,
                    LifeOSTokens.spaceTouchTarget,
                  ),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: LifeOSTokens.spaceXs,
                  ),
                ),
                onPressed: onAdd,
                child: Text(strings.billAdd),
              ),
            ],
          ),
          if (alerts.isEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: LifeOSTokens.spaceXs,
              ),
              child: Text(
                strings.billsEmpty,
                style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
              ),
            )
          else
            for (var i = 0; i < alerts.length; i++) ...[
              if (i > 0) Divider(height: 1, color: border),
              _AlertRow(
                alert: alerts[i],
                strings: strings,
                onMarkPaid: () => onMarkPaid(alerts[i]),
                onSnooze: () => onSnooze(alerts[i]),
                onEdit: () => onEdit(alerts[i]),
              ),
            ],
        ],
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    required this.alert,
    required this.strings,
    required this.onMarkPaid,
    required this.onSnooze,
    required this.onEdit,
  });

  final RecurringBillAlert alert;
  final FinanceStrings strings;
  final VoidCallback onMarkPaid;
  final VoidCallback onSnooze;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final overdue = alert.hoursUntilDue < 0;
    final dueLabel = overdue
        ? strings.billOverdue
        : strings.billDueIn(alert.hoursUntilDue);
    final hasSchedule = alert.id != null && alert.id!.isNotEmpty;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: LifeOSTokens.spaceXs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alert.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: LifeOSTokens.spaceXs / 2),
                    Text(
                      '$dueLabel · ${strings.cadenceLabel(alert.cadence)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: overdue ? LifeOSTokens.statusUrgent : secondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              AmountText(
                amount: alert.amount,
                currency: alert.currency,
                sign: alert.isBill ? '-' : '+',
                style: theme.textTheme.labelLarge,
                textAlign: TextAlign.end,
              ),
            ],
          ),
          if (hasSchedule) ...[
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              children: [
                _BillAction(
                  label: strings.billMarkPaid,
                  onPressed: onMarkPaid,
                ),
                _BillAction(label: strings.billSnooze, onPressed: onSnooze),
                _BillAction(label: strings.edit, onPressed: onEdit),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _BillAction extends StatelessWidget {
  const _BillAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(
          LifeOSTokens.spaceTouchTarget,
          LifeOSTokens.spaceTouchTarget,
        ),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
        ),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}
