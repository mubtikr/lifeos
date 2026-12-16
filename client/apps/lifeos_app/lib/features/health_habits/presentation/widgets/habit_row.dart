/// One building/maintenance habit row: Momentum Ring, BJ Fogg anchor line,
/// stage ladder and 1-tap check-in pills (Doc 03 §3.3, task spec).
library;

import 'package:lifeos_app/features/health_habits/domain/habit_check_in.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/habit_ladder.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A single habit row inside the Active Building Habits card.
class HabitRow extends StatelessWidget {
  /// Creates a habit row.
  const HabitRow({
    required this.habit,
    required this.onCheckIn,
    this.dimmed = false,
    super.key,
  });

  /// Habit data.
  final HabitCard habit;

  /// Check-in handler (done / skipped / grace).
  final void Function(HabitCard habit, HabitCheckInStatus status) onCheckIn;

  /// Muted styling for maintenance-tier rows.
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    final momentum = habit.momentumScore.toDouble();
    final anchor = habit.anchorEvent;
    final action = habit.seedAction ?? habit.targetAction;
    return Opacity(
      opacity: dimmed ? 0.75 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MomentumRing(
                value: momentum,
                pillarColor: LifeOSTokens.pillarHealth,
                size: LifeOSTokens.spaceXl + LifeOSTokens.spaceXs,
                strokeWidth: LifeOSTokens.spaceUnit * 0.75,
                semanticLabel: strings.habitMomentumSemantics(
                  habit.title,
                  momentum.round(),
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.title,
                      style: theme.textTheme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (anchor != null && action != null) ...[
                      const SizedBox(height: LifeOSTokens.spaceXs),
                      Text(
                        strings.anchorLine(anchor, action),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          HabitLadder(habit: habit),
          if (habit.progression.needsFrictionAudit) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            DecoratedBox(
              decoration: BoxDecoration(
                color: LifeOSTokens.statusWarning.withValues(
                  alpha: LifeOSTokens.pillarTintAlpha,
                ),
                borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
                border: Border.all(color: LifeOSTokens.statusWarning),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: LifeOSTokens.spaceXs,
                  vertical: LifeOSTokens.spaceXs / 2,
                ),
                child: Text(
                  strings.missedWarning,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: LifeOSTokens.statusWarning,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            children: [
              for (final status in HabitCheckInStatus.values)
                _CheckInPill(
                  label: strings.checkInLabel(status),
                  onTap: () => onCheckIn(habit, status),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CheckInPill extends StatelessWidget {
  const _CheckInPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        child: InkWell(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: LifeOSTokens.spaceTouchTarget,
              minWidth: LifeOSTokens.spaceTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceSm,
                vertical: LifeOSTokens.spaceXs,
              ),
              child: Center(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: LifeOSTokens.pillarHealth,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
