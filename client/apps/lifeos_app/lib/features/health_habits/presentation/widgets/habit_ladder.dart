/// Seed → Sprout → Rooted → Maintenance ladder from real progression data
/// (TASK-303B plan D7).
library;

import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_stage.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_numerals.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Token-colored stage ladder reflecting a habit's live progression.
class HabitLadder extends StatelessWidget {
  /// Creates the ladder for [habit].
  const HabitLadder({required this.habit, super.key});

  /// Habit whose stage and progression drive the ladder.
  final HabitCard habit;

  static const List<HabitStage> _rungs = [
    HabitStage.seed,
    HabitStage.sprout,
    HabitStage.rooted,
    HabitStage.maintenance,
  ];

  int get _currentIndex => switch (habit.stage) {
    HabitStage.seed => 0,
    HabitStage.sprout => 1,
    HabitStage.rooted => 2,
    HabitStage.maintenance => 3,
    HabitStage.incubator => -1,
  };

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final consistency =
        habit.progression.consistency14dPct?.format(fractionDigits: 1) ?? '0';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            for (var i = 0; i < _rungs.length; i++)
              _RungChip(
                label: strings.stageLabel(_rungs[i]),
                current: i == _currentIndex,
                reached: _currentIndex >= i && _currentIndex >= 0,
              ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceSm,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            HealthNumerals(
              strings.consistencyLabel(consistency),
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
            Text(
              strings.nextStageLabel(habit.progression.nextStage),
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
        ),
      ],
    );
  }
}

class _RungChip extends StatelessWidget {
  const _RungChip({
    required this.label,
    required this.current,
    required this.reached,
  });

  final String label;
  final bool current;
  final bool reached;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: current
            ? LifeOSTokens.pillarHealth.withValues(
                alpha: LifeOSTokens.pillarTintAlpha,
              )
            : Colors.transparent,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        border: Border.all(
          color: current || reached
              ? LifeOSTokens.pillarHealth
              : (theme.brightness == Brightness.dark
                    ? LifeOSTokens.surfacesBorderSubtleDark
                    : LifeOSTokens.surfacesBorderSubtleLight),
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs / 2,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: current ? LifeOSTokens.pillarHealth : muted,
          ),
        ),
      ),
    );
  }
}
