/// Card 4's Next Up list (TASK-103B, D3; T-W1-01).
library;

import 'package:lifeos_app/features/today/domain/today_items.dart';
import 'package:lifeos_app/features/today/l10n/today_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The next scheduled blocks, or a calm empty guidance face.
class NextUpList extends StatelessWidget {
  /// Creates the list.
  const NextUpList({required this.items, this.onPlan, super.key});

  /// The next blocks (usually empty until calendar sync lands).
  final List<NextUpItem> items;

  /// Retained for API compatibility; the hero owns the single Plan today CTA,
  /// so the empty face never renders a second Plan button.
  final VoidCallback? onPlan;

  @override
  Widget build(BuildContext context) {
    final strings = TodayStrings.of(context);
    final theme = Theme.of(context);
    if (items.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.nextUp,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.nothingScheduled,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.nextUp,
          style: theme.textTheme.titleSmall,
        ),
        for (final item in items)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              top: LifeOSTokens.spaceXs,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: LifeOSTokens.spaceSm,
              ),
              child: Row(
                children: [
                  if (item.timeLabel != null) ...[
                    // Clock labels stay LTR in Arabic RTL layouts.
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: LifeOsTabularText(
                        item.timeLabel!,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: LifeOsTheme.secondaryText(theme.brightness),
                        ),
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
          ),
      ],
    );
  }
}
