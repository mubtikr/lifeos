/// One day slot in the Weekly Memory Filmstrip (TASK-103B, D12).
library;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A single day's memory card.
class FilmstripSlot extends StatelessWidget {
  /// Creates the slot.
  const FilmstripSlot({required this.slot, super.key});

  /// The day and its anchor, when one exists.
  final FilmstripSlotDto slot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    final anchor = slot.anchor;
    final weekday = localizations.narrowWeekdays[slot.date.weekday % 7];
    return Container(
      width: LifeOSTokens.spaceXl * 2,
      decoration: BoxDecoration(
        color: elevatedColor(context),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        border: Border.all(
          color: anchor == null
              ? borderColor(context)
              : LifeOSTokens.pillarSpiritual,
        ),
      ),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(weekday, style: theme.textTheme.labelSmall),
              const Spacer(),
              LifeOsTabularText(
                '${slot.date.day}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: LifeOsTheme.mutedText(theme.brightness),
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (anchor != null) ...[
            Expanded(
              child: Text(
                anchor.sentence,
                style: theme.textTheme.bodySmall,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Row(
              children: [
                if (anchor.energyRating != null)
                  _metric(context, Icons.bolt_outlined, anchor.energyRating!),
                if (anchor.focusRating != null) ...[
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  _metric(
                    context,
                    Icons.center_focus_strong_outlined,
                    anchor.focusRating!,
                  ),
                ],
              ],
            ),
          ] else
            Expanded(
              child: Text(
                '—',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LifeOsTheme.mutedText(theme.brightness),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _metric(BuildContext context, IconData icon, int value) {
    final theme = Theme.of(context);
    final color = LifeOsTheme.mutedText(theme.brightness);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: LifeOSTokens.spaceSm, color: color),
        LifeOsTabularText(
          '$value',
          style: theme.textTheme.labelSmall?.copyWith(color: color),
        ),
      ],
    );
  }
}
