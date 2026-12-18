/// Active Building Habits card: 2/2 capacity indicator, habit rows and the
/// 66-day Seed/Sprout/Rooted ladder (Doc 03 §3.3, task spec).
library;

import 'package:lifeos_app/features/health_habits/domain/habit_capacity.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_check_in.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/habit_row.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Active Building Habits card.
class BuildingHabitsCard extends StatelessWidget {
  /// Creates the building habits card.
  const BuildingHabitsCard({
    required this.face,
    required this.building,
    required this.maintenance,
    required this.capacity,
    required this.onCheckIn,
    required this.onAddHabit,
    required this.onRetry,
    this.todayIso,
    this.onUndo,
    this.onEdit,
    this.onPause,
    this.onResume,
    this.onDelete,
    super.key,
  });

  /// Current card face.
  final HealthCardFace face;

  /// Habits occupying a building slot (seed/sprout/rooted).
  final List<HabitCard> building;

  /// Habits in maintenance (slot freed).
  final List<HabitCard> maintenance;

  /// Capacity Cap view.
  final CapacityView capacity;

  /// Check-in handler.
  final void Function(HabitCard habit, HabitCheckInStatus status) onCheckIn;

  /// Opens the Add Habit sheet.
  final VoidCallback onAddHabit;

  /// Retry handler for the error face.
  final VoidCallback onRetry;

  /// Local civil date (`YYYY-MM-DD`) used for today's status/history.
  final String? todayIso;

  /// Undoes today's check-in for a habit.
  final ValueChanged<HabitCard>? onUndo;

  /// Opens the edit sheet for a habit.
  final ValueChanged<HabitCard>? onEdit;

  /// Pauses a habit.
  final ValueChanged<HabitCard>? onPause;

  /// Resumes a paused habit.
  final ValueChanged<HabitCard>? onResume;

  /// Deletes a habit (after confirmation).
  final ValueChanged<HabitCard>? onDelete;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    return LifeOsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.habitsTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              _CapacityPill(capacity: capacity),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          switch (face) {
            HealthCardFace.loading => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LoadingShimmer(),
                SizedBox(height: LifeOSTokens.spaceSm),
                LoadingShimmer(),
              ],
            ),
            HealthCardFace.error => ErrorStateView(
              title: strings.habitsErrorTitle,
              message: strings.screenErrorMessage,
              retryLabel: strings.retry,
              onRetry: onRetry,
            ),
            HealthCardFace.empty => EmptyStateView(
              title: strings.habitsEmptyTitle,
              message: strings.habitsEmptyMessage,
              actionLabel: strings.habitsAddCta,
              onAction: onAddHabit,
            ),
            HealthCardFace.populated ||
            HealthCardFace.offline => _content(context),
          },
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    if (building.isEmpty && maintenance.isEmpty) {
      return EmptyStateView(
        title: strings.habitsEmptyTitle,
        message: strings.habitsEmptyMessage,
        actionLabel: strings.habitsAddCta,
        onAction: onAddHabit,
        primary: false,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (capacity.isFull) ...[
          Text(
            strings.capacityFullNote,
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        for (var i = 0; i < building.length; i++) ...[
          HabitRow(
            habit: building[i],
            onCheckIn: onCheckIn,
            todayIso: todayIso,
            onUndo: onUndo == null ? null : () => onUndo!(building[i]),
            onEdit: onEdit == null ? null : () => onEdit!(building[i]),
            onPause: onPause == null ? null : () => onPause!(building[i]),
            onResume: onResume == null ? null : () => onResume!(building[i]),
            onDelete: onDelete == null ? null : () => onDelete!(building[i]),
          ),
          if (i < building.length - 1)
            const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        if (maintenance.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.maintenanceTitle,
            style: theme.textTheme.labelMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          for (var i = 0; i < maintenance.length; i++) ...[
            HabitRow(
              habit: maintenance[i],
              onCheckIn: onCheckIn,
              dimmed: true,
              todayIso: todayIso,
              onUndo: onUndo == null
                  ? null
                  : () => onUndo!(maintenance[i]),
              onEdit: onEdit == null ? null : () => onEdit!(maintenance[i]),
              onPause: onPause == null ? null : () => onPause!(maintenance[i]),
              onResume: onResume == null
                  ? null
                  : () => onResume!(maintenance[i]),
              onDelete: onDelete == null
                  ? null
                  : () => onDelete!(maintenance[i]),
            ),
            if (i < maintenance.length - 1)
              const SizedBox(height: LifeOSTokens.spaceSm),
          ],
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(
          strings.ladderCaption,
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: strings.habitsAddCta,
          onPressed: onAddHabit,
        ),
      ],
    );
  }
}

class _CapacityPill extends StatelessWidget {
  const _CapacityPill({required this.capacity});

  final CapacityView capacity;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LifeOSTokens.pillarHealth.withValues(
          alpha: LifeOSTokens.pillarTintAlpha,
        ),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        border: Border.all(color: LifeOSTokens.pillarHealth),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceSm,
          vertical: LifeOSTokens.spaceXs / 2,
        ),
        child: LifeOsTabularText(
          strings.capacityLabel(
            capacity.displayedCount,
            CapacityView.maxActiveBuilding,
          ),
          style: theme.textTheme.labelMedium?.copyWith(
            color: LifeOSTokens.pillarHealth,
          ),
        ),
      ),
    );
  }
}
