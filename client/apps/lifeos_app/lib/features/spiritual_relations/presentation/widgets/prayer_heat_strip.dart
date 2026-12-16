/// Weekly prayer consistency heat-strip (Doc 01 §5-21.3, TASK-401):
/// Sanctuary Teal intensity per day plus a tabular day number.
library;

import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:lifeos_app/features/spiritual_relations/l10n/spiritual_relations_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One heat-strip row of seven (or `days.length`) consistency bars.
class PrayerHeatStrip extends StatelessWidget {
  /// Creates the heat-strip.
  const PrayerHeatStrip({required this.days, required this.strings, super.key});

  /// Per-day performed/missed counts, oldest first.
  final List<HeatDay> days;

  /// Localized copy.
  final SpiritualRelationsStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final empty = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var index = 0; index < days.length; index++)
          Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                end: index == days.length - 1 ? 0 : LifeOSTokens.spaceXs / 2,
              ),
              child: Semantics(
                container: true,
                label: strings.heatDaySemantics(
                  days[index].date,
                  days[index].performed,
                  days[index].missed,
                ),
                child: Column(
                  children: [
                    ExcludeSemantics(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: days[index].performed == 0
                              ? empty
                              : LifeOSTokens.pillarSpiritual.withValues(
                                  alpha: 0.25 + (0.75 * days[index].intensity),
                                ),
                          borderRadius: BorderRadius.circular(
                            LifeOSTokens.radiusCardMacos,
                          ),
                        ),
                        child: const SizedBox(
                          height: LifeOSTokens.spaceXl,
                          width: double.infinity,
                        ),
                      ),
                    ),
                    const SizedBox(height: LifeOSTokens.spaceXs / 2),
                    ExcludeSemantics(
                      child: LifeOsTabularText(
                        _dayNumber(days[index].date),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: LifeOsTheme.mutedText(theme.brightness),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  static String _dayNumber(String date) {
    if (date.length >= 10) {
      final day = date.substring(8, 10);
      final parsed = int.tryParse(day);
      return parsed?.toString() ?? day;
    }
    return date;
  }
}
