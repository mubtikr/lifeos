/// Quran/Adhkar tiny-habit presets card (Doc 02 §6.2-5, TASK-401).
library;

import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:lifeos_app/features/spiritual_relations/l10n/spiritual_relations_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the server-defined tiny-habit presets plus a link to the existing
/// Habits deep view (habit creation stays in TASK-303A's habits flow).
class TinyHabitsCard extends StatelessWidget {
  /// Creates the tiny-habits card.
  const TinyHabitsCard({
    required this.presets,
    required this.strings,
    required this.onOpenHabits,
    super.key,
  });

  /// Quran/Adhkar presets from the contract.
  final List<TinyHabitPreset> presets;

  /// Localized copy.
  final SpiritualRelationsStrings strings;

  /// Opens the existing Habits view.
  final VoidCallback onOpenHabits;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(strings.tinyHabitsTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.tinyHabitsCaption,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
          for (final preset in presets) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: LifeOSTokens.pillarSpiritual.withValues(
                        alpha: LifeOSTokens.pillarTintAlpha,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const SizedBox(
                      height: LifeOSTokens.spaceXs,
                      width: LifeOSTokens.spaceXs,
                    ),
                  ),
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: Text(
                    preset.titleFor(isArabic: strings.isArabic),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTextButton(
            label: strings.openHabits,
            onPressed: onOpenHabits,
          ),
        ],
      ),
    );
  }
}
