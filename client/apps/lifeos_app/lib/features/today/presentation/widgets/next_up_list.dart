/// Card 4's Next Up list (TASK-103B, D3; Doc 01 §5-17.5).
library;

import 'package:lifeos_app/features/today/domain/today_items.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The next scheduled blocks, or a calm empty guidance face.
class NextUpList extends StatelessWidget {
  /// Creates the list.
  const NextUpList({required this.items, required this.onPlan, super.key});

  /// The next blocks (usually empty until calendar sync lands).
  final List<NextUpItem> items;

  /// Opens the Morning ritual from the empty face.
  final VoidCallback onPlan;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (items.isEmpty) {
      return EmptyStateView(
        title: l10n.nextUp,
        message: l10n.nothingScheduled,
        actionLabel: l10n.planDay,
        onAction: onPlan,
        // The hero owns the single Dawn Gold CTA (Doc 01 §8-7).
        primary: false,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.nextUp,
          style: theme.textTheme.titleSmall,
        ),
        for (final item in items)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              top: LifeOSTokens.spaceXs,
            ),
            child: Row(
              children: [
                if (item.timeLabel != null) ...[
                  LifeOsTabularText(
                    item.timeLabel!,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: LifeOsTheme.secondaryText(theme.brightness),
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceSm),
                ],
                Expanded(
                  child: Text(item.title, style: theme.textTheme.bodyMedium),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
