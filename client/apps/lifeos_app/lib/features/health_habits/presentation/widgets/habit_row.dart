/// One building/maintenance habit row: Momentum Ring, BJ Fogg anchor line,
/// stage ladder, 1-tap check-in pills, today's logged state with undo, a
/// compact 14-day history strip and the habit actions menu (Doc 03 §3.3,
/// T-W3-01).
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
    this.todayIso,
    this.onUndo,
    this.onEdit,
    this.onPause,
    this.onResume,
    this.onDelete,
    this.busy = false,
    super.key,
  });

  /// Habit data.
  final HabitCard habit;

  /// Check-in handler (done / skipped / grace).
  final void Function(HabitCard habit, HabitCheckInStatus status) onCheckIn;

  /// Muted styling for maintenance-tier rows.
  final bool dimmed;

  /// Local civil date (`YYYY-MM-DD`) used for today's status/history.
  final String? todayIso;

  /// Undoes today's check-in when one exists.
  final VoidCallback? onUndo;

  /// Opens the edit sheet.
  final VoidCallback? onEdit;

  /// Pauses the habit.
  final VoidCallback? onPause;

  /// Resumes a paused habit.
  final VoidCallback? onResume;

  /// Deletes the habit (after confirmation).
  final VoidCallback? onDelete;

  /// True while a mutation on this row is in flight.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    final momentum = habit.momentumScore.toDouble();
    final anchor = habit.anchorEvent;
    final action = habit.seedAction ?? habit.targetAction;
    final todayStatus = todayIso == null
        ? habit.todayStatus
        : habit.statusForDate(todayIso!);
    final hasMenu =
        onEdit != null ||
        onPause != null ||
        onResume != null ||
        onDelete != null;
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
                    if (habit.progression.consistency14dPct != null) ...[
                      const SizedBox(height: LifeOSTokens.spaceXs),
                      LifeOsTabularText(
                        strings.consistencyLabel(
                          habit.progression.consistency14dPct?.format(
                                fractionDigits: 1,
                              ) ??
                              '0',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (hasMenu)
                PopupMenuButton<_HabitAction>(
                  tooltip: strings.habitMoreActions,
                  icon: Icon(
                    Icons.more_horiz,
                    size: LifeOSTokens.spaceLg,
                    color: muted,
                    semanticLabel: strings.habitMoreActions,
                  ),
                  onSelected: (choice) {
                    switch (choice) {
                      case _HabitAction.edit:
                        onEdit?.call();
                      case _HabitAction.pause:
                        onPause?.call();
                      case _HabitAction.resume:
                        onResume?.call();
                      case _HabitAction.delete:
                        onDelete?.call();
                    }
                  },
                  itemBuilder: (context) => [
                    if (onEdit != null)
                      PopupMenuItem(
                        value: _HabitAction.edit,
                        child: Text(strings.editCta),
                      ),
                    if (habit.active && onPause != null)
                      PopupMenuItem(
                        value: _HabitAction.pause,
                        child: Text(strings.pauseConditionCta),
                      ),
                    if (!habit.active && onResume != null)
                      PopupMenuItem(
                        value: _HabitAction.resume,
                        child: Text(strings.resumeConditionCta),
                      ),
                    if (onDelete != null)
                      PopupMenuItem(
                        value: _HabitAction.delete,
                        child: Text(strings.deleteCta),
                      ),
                  ],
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
          if (!habit.active) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.conditionPausedLabel,
              style: theme.textTheme.labelMedium?.copyWith(color: muted),
            ),
          ],
          if (habit.history14d.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            _HistoryStrip(habit: habit, strings: strings, theme: theme),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (todayStatus != null)
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _StatusChip(
                  label: strings.habitTodayLabel(todayStatus),
                  status: todayStatus,
                ),
                if (onUndo != null)
                  Semantics(
                    button: true,
                    child: LifeOsTextButton(
                      label: strings.undoLabel,
                      onPressed: busy ? null : onUndo,
                    ),
                  ),
              ],
            )
          else
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              children: [
                for (final status in HabitCheckInStatus.values)
                  _CheckInPill(
                    label: strings.checkInLabel(status),
                    onTap: busy ? null : () => onCheckIn(habit, status),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

enum _HabitAction { edit, pause, resume, delete }

class _HistoryStrip extends StatelessWidget {
  const _HistoryStrip({
    required this.habit,
    required this.strings,
    required this.theme,
  });

  final HabitCard habit;
  final HealthStrings strings;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final entries = habit.history14d.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final done = habit.history14d.values
        .where((status) => status == HabitCheckInStatus.done)
        .length;
    final muted = LifeOsTheme.mutedText(theme.brightness);
    return Semantics(
      container: true,
      label: strings.habitHistorySemantics(habit.title, done, entries.length),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.habitHistoryTitle,
            style: theme.textTheme.labelSmall?.copyWith(color: muted),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          Wrap(
            spacing: LifeOSTokens.spaceXs / 2,
            runSpacing: LifeOSTokens.spaceXs / 2,
            children: [
              for (final entry in entries)
                SizedBox.square(
                  dimension: LifeOSTokens.spaceXs,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: switch (entry.value) {
                        HabitCheckInStatus.done => LifeOSTokens.pillarHealth,
                        HabitCheckInStatus.skipped =>
                          LifeOSTokens.statusWarning,
                        HabitCheckInStatus.grace => LifeOSTokens.statusUrgent,
                      },
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.status});

  final String label;
  final HabitCheckInStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (status) {
      HabitCheckInStatus.done => LifeOSTokens.pillarHealth,
      HabitCheckInStatus.skipped => LifeOSTokens.statusWarning,
      HabitCheckInStatus.grace => LifeOSTokens.statusUrgent,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: LifeOSTokens.pillarTintAlpha),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        border: Border.all(color: color),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceSm,
          vertical: LifeOSTokens.spaceXs,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.brightness == Brightness.dark
                ? color
                : LifeOSTokens.textPrimaryLight,
          ),
        ),
      ),
    );
  }
}

class _CheckInPill extends StatelessWidget {
  const _CheckInPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Semantics(
      button: true,
      enabled: onTap != null,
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
