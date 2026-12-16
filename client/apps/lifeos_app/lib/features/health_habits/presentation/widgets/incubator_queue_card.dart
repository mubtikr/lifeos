/// Habit Incubator Queue card (Doc 03 §3.3 Capacity Cap routing, plan D8).
library;

import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_numerals.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The incubator queue: habits waiting for a free building slot.
class IncubatorQueueCard extends StatelessWidget {
  /// Creates the incubator queue card.
  const IncubatorQueueCard({
    required this.face,
    required this.incubator,
    required this.activationRefused,
    required this.onActivate,
    required this.onRetry,
    super.key,
  });

  /// Current card face.
  final HealthCardFace face;

  /// Habits with stage `incubator`.
  final List<HabitCard> incubator;

  /// Whether the last activation was refused for a busy slot.
  final bool activationRefused;

  /// Activate handler for a habit id.
  final ValueChanged<String> onActivate;

  /// Retry handler for the error face.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    return LifeOsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.incubatorTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceSm),
          switch (face) {
            HealthCardFace.loading => const LoadingShimmer(
              height: LifeOSTokens.spaceXl,
            ),
            HealthCardFace.error => ErrorStateView(
              title: strings.incubatorErrorTitle,
              message: strings.screenErrorMessage,
              retryLabel: strings.retry,
              onRetry: onRetry,
            ),
            HealthCardFace.empty => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.incubatorEmptyTitle,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  strings.incubatorEmptyMessage,
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ],
            ),
            HealthCardFace.populated ||
            HealthCardFace.offline => _content(context),
          },
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    if (incubator.isEmpty) {
      final strings = HealthStrings.of(context);
      final theme = Theme.of(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.incubatorEmptyTitle,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.incubatorEmptyMessage,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
        ],
      );
    }
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (activationRefused) ...[
          Text(
            strings.activateRefused,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOSTokens.statusWarning,
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        for (var i = 0; i < incubator.length; i++) ...[
          _IncubatorRow(
            habit: incubator[i],
            onActivate: () => onActivate(incubator[i].id),
          ),
          if (i < incubator.length - 1)
            const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.capacityFullNote,
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
      ],
    );
  }
}

class _IncubatorRow extends StatelessWidget {
  const _IncubatorRow({required this.habit, required this.onActivate});

  final HabitCard habit;
  final VoidCallback onActivate;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    final unlock = habit.unlockExplanation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          habit.title,
          style: theme.textTheme.titleSmall,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (habit.seedAction != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            habit.seedAction!,
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ],
        if (unlock != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          HealthNumerals(
            strings.unlockLabel(unlock.stabilityThresholdPct),
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            unlock.criteria,
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(label: strings.activateCta, onPressed: onActivate),
      ],
    );
  }
}
