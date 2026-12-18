/// Work vs Private ClickUp queues for the Horizon tab (TASK-205B; T-W6-01;
/// H-P1-2).
///
/// Tasks arrive from the multi-workspace ClickUp connector (TASK-205A) and
/// are split by workspace/pillar tag (Work = `career_income`/`career`,
/// Private = `business_mission`/`business`). Rows are actionable: the leading
/// control completes the task optimistically (the controller reverts on a
/// server failure), the trailing control logs a 25-minute focus session, and
/// completed tasks can be hidden or shown. All copy and clocks are
/// locale-aware; every color, radius and spacing value comes from
/// [LifeOSTokens].
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/horizon/application/horizon_controller.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/features/horizon/l10n/horizon_formats.dart';
import 'package:lifeos_app/features/horizon/l10n/horizon_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Stacked Work and Private queue cards.
class WorkPrivateQueues extends ConsumerStatefulWidget {
  /// Creates the queues block.
  const WorkPrivateQueues({required this.timeline, this.now, super.key});

  /// The composed timeline snapshot.
  final HorizonTimeline timeline;

  /// Fixed clock reference for due-date chips in tests and goldens.
  final DateTime? now;

  @override
  ConsumerState<WorkPrivateQueues> createState() => _WorkPrivateQueuesState();
}

class _WorkPrivateQueuesState extends ConsumerState<WorkPrivateQueues> {
  final Set<String> _pending = <String>{};
  bool _showDoneWork = false;
  bool _showDonePrivate = false;

  Future<void> _complete(HorizonQueueTask task) async {
    final id = task.id;
    if (id == null || _pending.contains(id)) return;
    final strings = HorizonStrings.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _pending.add(id));
    final ok = await ref
        .read(horizonControllerProvider.notifier)
        .completeTask(id);
    if (!mounted) return;
    setState(() => _pending.remove(id));
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok ? strings.taskCompleted : strings.taskCompleteFailed,
          ),
        ),
      );
  }

  Future<void> _focus(HorizonQueueTask task) async {
    final id = task.id;
    if (id == null || _pending.contains(id)) return;
    final strings = HorizonStrings.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _pending.add(id));
    final ok = await ref
        .read(horizonControllerProvider.notifier)
        .logFocusTime(id);
    if (!mounted) return;
    setState(() => _pending.remove(id));
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(ok ? strings.focusLogged : strings.focusFailed),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final reference = widget.now ?? DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _QueueCard(
          title: strings.workQueueTitle,
          tasks: widget.timeline.workQueue,
          accent: LifeOSTokens.pillarFinance,
          showDone: _showDoneWork,
          onToggleDone: () => setState(() => _showDoneWork = !_showDoneWork),
          now: reference,
          pending: _pending,
          onComplete: _complete,
          onFocus: _focus,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _QueueCard(
          title: strings.privateQueueTitle,
          tasks: widget.timeline.privateQueue,
          accent: LifeOSTokens.pillarKnowledge,
          showDone: _showDonePrivate,
          onToggleDone: () =>
              setState(() => _showDonePrivate = !_showDonePrivate),
          now: reference,
          pending: _pending,
          onComplete: _complete,
          onFocus: _focus,
        ),
      ],
    );
  }
}

class _QueueCard extends StatelessWidget {
  const _QueueCard({
    required this.title,
    required this.tasks,
    required this.accent,
    required this.showDone,
    required this.onToggleDone,
    required this.now,
    required this.pending,
    required this.onComplete,
    required this.onFocus,
  });

  final String title;
  final List<HorizonQueueTask> tasks;
  final Color accent;
  final bool showDone;
  final VoidCallback onToggleDone;
  final DateTime now;
  final Set<String> pending;
  final Future<void> Function(HorizonQueueTask task) onComplete;
  final Future<void> Function(HorizonQueueTask task) onFocus;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final openCount = tasks.where((task) => !task.isDone).length;
    final doneCount = tasks.length - openCount;
    final visible = showDone
        ? tasks
        : [
            for (final task in tasks)
              if (!task.isDone) task,
          ];
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(dimension: LifeOSTokens.spaceUnit),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.dark
                      ? LifeOSTokens.surfacesElevatedDark
                      : LifeOSTokens.surfacesElevatedLight,
                  borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: LifeOSTokens.spaceXs,
                    vertical: LifeOSTokens.spaceXs / 2,
                  ),
                  child: LifeOsTabularText(
                    horizonDigits('$openCount', isArabic: strings.isArabic),
                    style: theme.textTheme.labelSmall?.copyWith(color: muted),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (visible.isEmpty)
            Text(
              strings.queueEmpty,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            )
          else
            for (final task in visible)
              _TaskRow(
                task: task,
                now: now,
                busy: task.id != null && pending.contains(task.id),
                onComplete: () => unawaited(onComplete(task)),
                onFocus: () => unawaited(onFocus(task)),
              ),
          if (doneCount > 0) ...[
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(0, LifeOSTokens.spaceTouchTarget),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: LifeOSTokens.spaceXs,
                ),
                foregroundColor: LifeOsTheme.secondaryText(theme.brightness),
              ),
              onPressed: onToggleDone,
              child: Text(showDone ? strings.hideDone : strings.showDone),
            ),
          ],
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.now,
    required this.busy,
    required this.onComplete,
    required this.onFocus,
  });

  final HorizonQueueTask task;
  final DateTime now;
  final bool busy;
  final VoidCallback onComplete;
  final VoidCallback onFocus;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final primary = dark
        ? LifeOSTokens.textPrimaryDark
        : LifeOSTokens.textPrimaryLight;
    final color = task.isDone ? muted : primary;
    final actionable = task.isActionable && !task.isDone && !busy;
    final due = task.dueAt;
    final overdue = due != null && due.isBefore(now) && !task.isDone;
    final listName = task.listName?.trim();
    return Row(
      children: [
        IconButton(
          onPressed: actionable ? onComplete : null,
          tooltip: strings.completeTaskSemantics(task.title),
          constraints: const BoxConstraints(
            minWidth: LifeOSTokens.spaceTouchTarget,
            minHeight: LifeOSTokens.spaceTouchTarget,
          ),
          icon: Icon(
            task.isDone
                ? Icons.check_circle_outline
                : Icons.radio_button_unchecked,
            size: LifeOSTokens.spaceSm + LifeOSTokens.spaceXs / 2,
            color: task.isDone ? LifeOSTokens.statusPositive : color,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                task.title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: color,
                  decoration: task.isDone ? TextDecoration.lineThrough : null,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (due != null || (listName != null && listName.isNotEmpty)) ...[
                const SizedBox(height: LifeOSTokens.spaceXs / 4),
                Wrap(
                  spacing: LifeOSTokens.spaceXs,
                  runSpacing: LifeOSTokens.spaceXs / 4,
                  children: [
                    if (due != null)
                      _MetaChip(
                        label: overdue
                            ? strings.overdue
                            : strings.due(
                                horizonShortDate(
                                  due,
                                  isArabic: strings.isArabic,
                                ),
                              ),
                        urgent: overdue,
                      ),
                    if (listName != null && listName.isNotEmpty)
                      _MetaChip(label: listName),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (actionable)
          IconButton(
            onPressed: onFocus,
            tooltip: strings.focusAction,
            constraints: const BoxConstraints(
              minWidth: LifeOSTokens.spaceTouchTarget,
              minHeight: LifeOSTokens.spaceTouchTarget,
            ),
            icon: Icon(Icons.timer_outlined, color: muted),
          ),
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label, this.urgent = false});

  final String label;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final background = urgent
        ? LifeOSTokens.statusUrgent.withValues(
            alpha: LifeOSTokens.pillarTintAlpha,
          )
        : (dark
              ? LifeOSTokens.surfacesElevatedDark
              : LifeOSTokens.surfacesElevatedLight);
    final foreground = urgent
        ? (dark ? LifeOSTokens.statusUrgent : LifeOSTokens.textPrimaryLight)
        : LifeOsTheme.secondaryText(theme.brightness);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs / 4,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: foreground),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
