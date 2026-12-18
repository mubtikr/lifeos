/// Recurring bills card driven by the 72h pre-charge alerts (plan D11).
library;

import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Lists upcoming recurring bills/income in the pre-charge window.
class RecurringBillsCard extends StatelessWidget {
  /// Creates the recurring bills card.
  const RecurringBillsCard({
    required this.alerts,
    required this.strings,
    super.key,
  });

  /// Pre-charge alerts from the API.
  final List<RecurringBillAlert> alerts;

  /// Localized copy.
  final FinanceStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.billsTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceSm),
          if (alerts.isEmpty)
            Text(
              strings.billsEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
            )
          else
            for (final alert in alerts)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: LifeOSTokens.spaceXs,
                ),
                child: Row(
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
                            style: theme.textTheme.bodyMedium,
                          ),
                          Text(
                            alert.hoursUntilDue < 0
                                ? strings.billOverdue
                                : strings.billDueIn(alert.hoursUntilDue),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: alert.hoursUntilDue < 0
                                  ? LifeOSTokens.statusUrgent
                                  : secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: LifeOSTokens.spaceXs),
                    LifeOsTabularText(
                      '${alert.isBill ? '-' : '+'}${alert.amount.format()} '
                      '${alert.currency}',
                      style: theme.textTheme.labelLarge,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
