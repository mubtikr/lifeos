/// Weekly Scorecard inline card: 6-pillar momentum rings + Memory Strip
/// day count (TASK-404; Doc 07 §6.4-51).
library;

import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/pillar_color.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the weekly scorecard with per-pillar momentum rings.
class WeeklyScorecardCard extends StatelessWidget {
  /// Creates the card.
  const WeeklyScorecardCard({required this.card, super.key});

  /// Card payload.
  final WeeklyScorecardCardView card;

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final days = card.memoryStripDays < 0 ? 0 : card.memoryStripDays;
    final shownDays = days > 7 ? 7 : days;
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.weeklyScorecardTitle,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (card.headline.isNotEmpty)
            Text(card.headline, style: theme.textTheme.bodyMedium),
          if (card.pillarMomentum.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            Wrap(
              spacing: LifeOSTokens.spaceSm,
              runSpacing: LifeOSTokens.spaceSm,
              children: [
                for (final line in card.pillarMomentum)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MomentumRing(
                        value: line.momentum,
                        pillarColor: pillarColor(line.pillar),
                        size: LifeOSTokens.spaceXl,
                        strokeWidth: LifeOSTokens.spaceXs / 2,
                        semanticLabel:
                            '${strings.pillar(line.pillar)} '
                            '${line.momentum.round()}%',
                      ),
                      const SizedBox(height: LifeOSTokens.spaceXs / 2),
                      Text(
                        strings.pillar(line.pillar),
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
              ],
            ),
          ],
          if (days > 0) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            Row(
              children: [
                for (var day = 0; day < shownDays; day += 1)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: LifeOSTokens.spaceXs / 2,
                    ),
                    child: Container(
                      width: LifeOSTokens.spaceMd,
                      height: LifeOSTokens.spaceMd,
                      decoration: BoxDecoration(
                        color: theme.brightness == Brightness.dark
                            ? LifeOSTokens.surfacesElevatedDark
                            : LifeOSTokens.surfacesElevatedLight,
                        borderRadius: BorderRadius.circular(
                          LifeOSTokens.spaceXs / 2,
                        ),
                        border: Border.all(
                          color: theme.brightness == Brightness.dark
                              ? LifeOSTokens.surfacesBorderSubtleDark
                              : LifeOSTokens.surfacesBorderSubtleLight,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.memoryStripDays(days),
              style: theme.textTheme.labelMedium?.copyWith(color: secondary),
            ),
          ],
        ],
      ),
    );
  }
}
