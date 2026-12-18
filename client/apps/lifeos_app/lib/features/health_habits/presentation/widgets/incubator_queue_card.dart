/// Habit Incubator Queue card (Doc 03 §3.3 Capacity Cap routing, plan D8;
/// T-W3-01 structured unlock criteria + blocking habits).
library;

import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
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
    this.buildingNames = const [],
    this.onEdit,
    this.onDelete,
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

  /// Titles of habits currently occupying the building slots.
  final List<String> buildingNames;

  /// Opens the edit sheet for an incubating habit.
  final ValueChanged<HabitCard>? onEdit;

  /// Deletes an incubating habit (after confirmation).
  final ValueChanged<HabitCard>? onDelete;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    return LifeOsSurface(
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
            buildingNames: buildingNames,
            onActivate: () => onActivate(incubator[i].id),
            onEdit: onEdit == null ? null : () => onEdit!(incubator[i]),
            onDelete: onDelete == null ? null : () => onDelete!(incubator[i]),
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
  const _IncubatorRow({
    required this.habit,
    required this.buildingNames,
    required this.onActivate,
    this.onEdit,
    this.onDelete,
  });

  final HabitCard habit;
  final List<String> buildingNames;
  final VoidCallback onActivate;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    final unlock = habit.unlockExplanation;
    final unlockLine = strings.unlockLine(habit);
    final blocking = (unlock?.blocking.isNotEmpty ?? false)
        ? unlock!.blocking
        : buildingNames;
    final hasStructured =
        unlock != null &&
        (unlock.continuousTargetDays > 0 ||
            unlock.blocking.isNotEmpty ||
            unlock.code != null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                habit.title,
                style: theme.textTheme.titleSmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onEdit != null || onDelete != null)
              PopupMenuButton<String>(
                tooltip: strings.habitMoreActions,
                icon: Icon(
                  Icons.more_horiz,
                  size: LifeOSTokens.spaceLg,
                  color: muted,
                  semanticLabel: strings.habitMoreActions,
                ),
                onSelected: (value) {
                  if (value == 'edit') onEdit?.call();
                  if (value == 'delete') onDelete?.call();
                },
                itemBuilder: (context) => [
                  if (onEdit != null)
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(strings.editCta),
                    ),
                  if (onDelete != null)
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(strings.deleteCta),
                    ),
                ],
              ),
          ],
        ),
        if (habit.seedAction != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            habit.seedAction!,
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ],
        if (unlockLine.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            unlockLine,
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ],
        if (blocking.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.blockingHabitsLine(blocking),
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ] else if (!hasStructured &&
            unlock != null &&
            unlock.criteria.trim().isNotEmpty) ...[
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
