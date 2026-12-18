import 'package:lifeos_app/features/macos_menubar/domain/focus_breakdown.dart';
import 'package:lifeos_app/features/macos_menubar/l10n/menubar_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Live Focus Breakdown today: Deep Work vs. Work Maintenance vs. Drift
/// (Doc 01 §6A.23-2). Timers sit in a [RepaintBoundary] (Doc 01 §8-2) and
/// durations use tabular numerals (Doc 01 §8-13-3).
class FocusBreakdownList extends StatelessWidget {
  /// Creates the list.
  const FocusBreakdownList({
    required this.strings,
    required this.breakdown,
    super.key,
  });

  /// Active localization.
  final MenubarStrings strings;

  /// Today's aggregated seconds.
  final FocusBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final buckets = <(String, int, Color)>[
      (strings.deepWork, breakdown.deepWorkSec, LifeOSTokens.pillarHealth),
      (
        strings.workMaintenance,
        breakdown.workMaintenanceSec,
        LifeOSTokens.pillarFinance,
      ),
      (strings.drift, breakdown.driftSec, LifeOSTokens.statusWarning),
    ];
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.breakdownTitle,
            style: theme.textTheme.labelMedium?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
            textAlign: TextAlign.start,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          RepaintBoundary(
            child: Row(
              children: [
                for (final bucket in buckets)
                  Expanded(
                    child: Semantics(
                      container: true,
                      label:
                          '${bucket.$1}: ${strings.minutes(
                            FocusBreakdown.minutes(bucket.$2),
                          )}',
                      child: ExcludeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: bucket.$3.withValues(
                                  alpha: LifeOSTokens.pillarTintAlpha,
                                ),
                                borderRadius: BorderRadius.circular(
                                  LifeOSTokens.radiusCardMacos,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: LifeOSTokens.spaceXs,
                                  vertical: LifeOSTokens.spaceXs / 2,
                                ),
                                child: Text(
                                  strings.minutes(
                                    FocusBreakdown.minutes(bucket.$2),
                                  ),
                                  style: theme.textTheme.labelMedium,
                                ),
                              ),
                            ),
                            const SizedBox(height: LifeOSTokens.spaceXs / 2),
                            Text(
                              bucket.$1,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: LifeOsTheme.secondaryText(
                                  theme.brightness,
                                ),
                              ),
                              textAlign: TextAlign.start,
                              maxLines: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
