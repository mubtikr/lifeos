/// Work vs Private ClickUp queues for the Horizon tab (TASK-205B).
///
/// Tasks arrive from the multi-workspace ClickUp connector (TASK-205A) and
/// are split by workspace/pillar tag (Work = `career_income`/`career`,
/// Private = `business_mission`/`business`).
library;

import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Side-by-side Work and Private queue cards.
class WorkPrivateQueues extends StatelessWidget {
  /// Creates the queues block.
  const WorkPrivateQueues({required this.timeline, super.key});

  /// The composed timeline snapshot.
  final HorizonTimeline timeline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _QueueCard(
            title: l10n.horizonWorkQueue,
            tasks: timeline.workQueue,
            accent: LifeOSTokens.pillarFinance,
            emptyLabel: l10n.horizonQueueEmpty,
          ),
        ),
        const SizedBox(width: LifeOSTokens.spaceXs),
        Expanded(
          child: _QueueCard(
            title: l10n.horizonPrivateQueue,
            tasks: timeline.privateQueue,
            accent: LifeOSTokens.pillarKnowledge,
            emptyLabel: l10n.horizonQueueEmpty,
          ),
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
    required this.emptyLabel,
  });

  final String title;
  final List<HorizonQueueTask> tasks;
  final Color accent;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                  borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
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
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (tasks.isEmpty)
            Text(
              emptyLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LifeOsTheme.mutedText(theme.brightness),
              ),
            )
          else
            for (var index = 0; index < tasks.length; index++) ...[
              if (index > 0) const SizedBox(height: LifeOSTokens.spaceXs),
              _TaskRow(task: tasks[index]),
            ],
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.task});

  final HorizonQueueTask task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = task.isDone
        ? LifeOsTheme.mutedText(theme.brightness)
        : theme.brightness == Brightness.dark
        ? LifeOSTokens.textPrimaryDark
        : LifeOSTokens.textPrimaryLight;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          task.isDone
              ? Icons.check_circle_outline
              : Icons.radio_button_unchecked,
          size: LifeOSTokens.spaceSm,
          color: color,
        ),
        const SizedBox(width: LifeOSTokens.spaceXs),
        Expanded(
          child: Text(
            task.title,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: color,
              decoration: task.isDone ? TextDecoration.lineThrough : null,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
