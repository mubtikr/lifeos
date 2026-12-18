/// Card 2 of Today Home: the Dawn Gold Highlight hero (TASK-103B, D4;
/// T-W1-01).
///
/// Doc 01 §5-17.2: gold border, the Highlight title, a progress bar, and a
/// single primary CTA in the thumb zone. The empty face offers "Plan today"
/// instead — either way exactly one Dawn Gold button renders (Doc 01 §8-7).
/// A quiet secondary action opens the full Evening Shutdown flow.
library;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/today/l10n/today_strings.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The hero Highlight card.
class HeroHighlightCard extends StatelessWidget {
  /// Creates the hero card.
  const HeroHighlightCard({
    required this.highlight,
    required this.onPlan,
    required this.onEnterLaserMode,
    this.onCloseDay,
    this.now,
    super.key,
  });

  /// Today's locked Highlight, or null before it is planned.
  final HighlightDto? highlight;

  /// Opens the Morning Highlight Ritual.
  final VoidCallback onPlan;

  /// Starts Laser Mode (wire-up point for TASK-105).
  final VoidCallback onEnterLaserMode;

  /// Opens the full Evening Shutdown flow directly (quiet secondary action).
  final VoidCallback? onCloseDay;

  /// Fixed clock for goldens and tests; wall clock when null.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final strings = TodayStrings.of(context);
    final theme = Theme.of(context);
    final highlight = this.highlight;
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor(context),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        border: Border.all(color: LifeOSTokens.pillarHighlight),
      ),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.todayHighlight,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
              ),
              if (highlight != null) _categoryChip(context, strings, highlight),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            highlight?.title ?? strings.heroEmptyMessage,
            style: highlight == null
                ? theme.textTheme.titleMedium
                : theme.textTheme.titleLarge,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          if (highlight != null)
            _progress(context, strings, highlight)
          else
            const SizedBox.shrink(),
          const SizedBox(height: LifeOSTokens.spaceSm),
          SizedBox(
            width: double.infinity,
            child: LifeOsButton(
              label: highlight == null
                  ? strings.heroPlanToday
                  : strings.enterLaserMode,
              onPressed: highlight == null ? onPlan : onEnterLaserMode,
            ),
          ),
          if (onCloseDay != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Semantics(
                button: true,
                child: LifeOsTextButton(
                  label: strings.closeDay,
                  onPressed: onCloseDay,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _categoryChip(
    BuildContext context,
    TodayStrings strings,
    HighlightDto highlight,
  ) {
    final label = strings.categoryLabel(highlight.category);
    return Container(
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          LifeOSTokens.pillarHighlight.withValues(
            alpha: LifeOSTokens.pillarTintAlpha,
          ),
          elevatedColor(context),
        ),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
      ),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: LifeOSTokens.spaceXs,
        vertical: LifeOSTokens.spaceUnit / 2,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }

  Widget _progress(
    BuildContext context,
    TodayStrings strings,
    HighlightDto highlight,
  ) {
    // The API sends RFC 3339 with +00:00; the window belongs to the user's
    // wall clock, never UTC.
    final start = DateTime.tryParse(
      highlight.scheduledStart ?? '',
    )?.toLocal();
    final end = DateTime.tryParse(highlight.scheduledEnd ?? '')?.toLocal();
    final value = _fraction(start, end);
    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.heroProgressLabel,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: LifeOsTheme.mutedText(
                      Theme.of(context).brightness,
                    ),
                  ),
                ),
              ),
              if (start != null && end != null)
                // LTR isolate keeps `start–end` order in RTL Arabic while the
                // rendered text stays the plain wall-clock string.
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: LifeOsTabularText(
                    '${_clock(start)}–${_clock(end)}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: LifeOsTheme.secondaryText(
                        Theme.of(context).brightness,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          ClipRRect(
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            child: LinearProgressIndicator(
              value: value,
              color: LifeOSTokens.pillarHighlight,
              backgroundColor: borderColor(context),
            ),
          ),
        ],
      ),
    );
  }

  double _fraction(DateTime? start, DateTime? end) {
    if (start == null || end == null) return 0;
    final total = end.difference(start).inMinutes;
    if (total <= 0) return 0;
    final elapsed = (now ?? DateTime.now()).difference(start).inMinutes;
    return (elapsed / total).clamp(0, 1);
  }

  String _clock(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(value.hour)}:${two(value.minute)}';
  }
}
