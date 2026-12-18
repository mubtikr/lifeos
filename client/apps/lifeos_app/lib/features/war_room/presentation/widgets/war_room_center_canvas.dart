/// Strategy War Room center canvas (TASK-405, Doc 01 §6B-24-2).
///
/// Side-by-side **Actual passive Mac telemetry** vs **Planned Highlight &
/// Prayer anchors** for the day and week, plus the Memory Timeline and ClickUp
/// Workspaces sections. All five mandatory faces are explicit (Doc 01 §8-9);
/// every colour/space/radius comes from `LifeOSTokens`; animated bars sit in
/// `RepaintBoundary` (Doc 01 §8-8).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/domain/supervisor_models.dart';
import 'package:lifeos_app/features/today/l10n/supervisor_strings.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_app/features/war_room/application/war_room_controller.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_layout.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';
import 'package:lifeos_app/features/war_room/l10n/war_room_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Center pane of the War Room.
class WarRoomCenterCanvas extends StatelessWidget {
  /// Creates the center canvas.
  const WarRoomCenterCanvas({
    required this.async,
    required this.onRetry,
    required this.onLockHighlight,
    super.key,
  });

  /// The controller state.
  final AsyncValue<WarRoomState> async;

  /// Retry handler for the Error face.
  final VoidCallback onRetry;

  /// Opens the Today Highlight flow from the Empty CTA.
  final VoidCallback onLockHighlight;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final content = switch (async) {
      AsyncLoading() ||
      AsyncData(value: WarRoomLoading()) => const _CenterLoading(),
      AsyncError() => ErrorStateView(
        title: strings.errorTitle,
        message: strings.errorMessage,
        retryLabel: strings.retry,
        onRetry: onRetry,
      ),
      AsyncData(value: WarRoomError()) => ErrorStateView(
        title: strings.errorTitle,
        message: strings.errorMessage,
        retryLabel: strings.retry,
        onRetry: onRetry,
      ),
      AsyncData(value: WarRoomEmpty()) => EmptyStateView(
        title: strings.emptyTitle,
        message: strings.emptyMessage,
        actionLabel: strings.emptyCta,
        onAction: onLockHighlight,
      ),
      AsyncData(value: final WarRoomPopulated populated) => _PopulatedCanvas(
        data: populated,
        onRetry: onRetry,
      ),
    };
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      child: content,
    );
  }
}

class _CenterLoading extends StatelessWidget {
  const _CenterLoading();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LoadingShimmer(height: 16),
        SizedBox(height: LifeOSTokens.spaceSm),
        LoadingShimmer(height: 120),
        SizedBox(height: LifeOSTokens.spaceSm),
        LoadingShimmer(height: 120),
      ],
    );
  }
}

class _PopulatedCanvas extends StatelessWidget {
  const _PopulatedCanvas({required this.data, required this.onRetry});

  final WarRoomPopulated data;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final body = switch (data.section) {
      WarRoomSection.today => RepaintBoundary(
        child: _DayTimeline(day: data.day),
      ),
      WarRoomSection.weeklyWarRoom => RepaintBoundary(
        child: _WeekTimeline(week: data.week),
      ),
      WarRoomSection.memoryTimeline => _MemoryTimeline(
        notes: data.inspector.linkedNotes,
        onRetry: onRetry,
      ),
      WarRoomSection.clickupWorkspaces => _ClickUpWorkspaces(
        tasks: data.inspector.clickupTasks,
        onRetry: onRetry,
      ),
      WarRoomSection.financeLedger ||
      WarRoomSection.healthHabits ||
      WarRoomSection.knowledgeLibrary ||
      WarRoomSection.connectorsSettings => RepaintBoundary(
        child: _WeekTimeline(week: data.week),
      ),
    };
    if (!data.offline) return body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OfflineBanner(message: strings.offlineBanner),
        const SizedBox(height: LifeOSTokens.spaceSm),
        body,
      ],
    );
  }
}

class _DayTimeline extends ConsumerWidget {
  const _DayTimeline({required this.day});

  final WarRoomDay day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = WarRoomStrings.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Heading(strings.actualHeading),
              const SizedBox(height: LifeOSTokens.spaceSm),
              if (!day.hasActual)
                _MutedNote(strings.noTelemetryForDay)
              else
                ..._actualMetrics(context, day, strings),
            ],
          ),
        ),
        const SizedBox(width: LifeOSTokens.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Heading(strings.plannedHeading),
              const SizedBox(height: LifeOSTokens.spaceSm),
              if (day.highlight == null)
                _MutedNote(strings.nothingPlannedForDay)
              else
                _HighlightAnchor(
                  highlight: day.highlight!,
                  label: strings.highlightLabel,
                ),
              if (day.prayers.isNotEmpty) ...[
                const SizedBox(height: LifeOSTokens.spaceSm),
                Text(
                  strings.prayersLabel,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                Wrap(
                  spacing: LifeOSTokens.spaceXs,
                  runSpacing: LifeOSTokens.spaceXs,
                  children: [
                    for (final prayer in day.prayers)
                      _PrayerChip(
                        label: strings.prayerName(prayer.name),
                      ),
                  ],
                ),
              ],
              const _ProposedSlotChips(),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _actualMetrics(
    BuildContext context,
    WarRoomDay day,
    WarRoomStrings strings,
  ) {
    final total = day.trackedSec;
    final metrics = <(String, int, Color)>[
      (
        strings.deepWorkLabel,
        day.deepWorkSec,
        LifeOSTokens.pillarHighlight,
      ),
      (
        strings.workMaintenanceLabel,
        day.workMaintenanceSec,
        LifeOSTokens.pillarKnowledge,
      ),
      (
        strings.driftLabel,
        day.driftSec,
        LifeOSTokens.statusWarning,
      ),
    ];
    return [
      for (final metric in metrics)
        Padding(
          padding: const EdgeInsetsDirectional.only(
            bottom: LifeOSTokens.spaceXs,
          ),
          child: _MetricBar(
            label: metric.$1,
            valueLabel: strings.minutesLabel(metric.$2 ~/ 60),
            share: total > 0 ? metric.$2 / total : 0,
            color: metric.$3,
          ),
        ),
    ];
  }
}

class _WeekTimeline extends StatelessWidget {
  const _WeekTimeline({required this.week});

  final List<WarRoomDay> week;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Heading(strings.actualHeading),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final day in week)
                    Expanded(
                      child: _WeekActualColumn(
                        day: day,
                        weekday: strings.weekdayShort(day.date.weekday),
                        dateLabel: strings.shortDate(day.date),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: LifeOSTokens.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Heading(strings.plannedHeading),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final day in week)
                    Expanded(
                      child: _WeekPlannedColumn(
                        day: day,
                        weekday: strings.weekdayShort(day.date.weekday),
                        dateLabel: strings.shortDate(day.date),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeekActualColumn extends StatelessWidget {
  const _WeekActualColumn({
    required this.day,
    required this.weekday,
    required this.dateLabel,
  });

  final WarRoomDay day;
  final String weekday;
  final String dateLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = WarRoomStrings.of(context);
    final total = day.trackedSec;
    final driftShare = total > 0 ? day.driftSec / total : 0.0;
    final focusShare = total > 0 ? day.focusedSec / total : 0.0;
    final muted = LifeOsTheme.mutedText(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          weekday,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(color: muted),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs / 2),
        LifeOsTabularText(
          dateLabel,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(color: muted),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        SizedBox(
          height: WarRoomLayout.weekBarHeight,
          child: day.hasActual
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (driftShare > 0)
                      SizedBox(
                        height: WarRoomLayout.weekBarHeight * driftShare,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: LifeOSTokens.statusWarning.withValues(
                              alpha: LifeOSTokens.pillarTintAlpha,
                            ),
                            borderRadius: BorderRadius.circular(
                              LifeOSTokens.spaceXs / 2,
                            ),
                          ),
                        ),
                      ),
                    SizedBox(
                      height: WarRoomLayout.weekBarHeight * focusShare,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: LifeOSTokens.pillarHighlight,
                          borderRadius: BorderRadius.circular(
                            LifeOSTokens.spaceXs / 2,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : Center(
                  child: ExcludeSemantics(
                    child: LifeOsTabularText(
                      '–',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: muted,
                      ),
                    ),
                  ),
                ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs / 2),
        LifeOsTabularText(
          strings.minutesLabel(day.focusedSec ~/ 60),
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
      ],
    );
  }
}

class _WeekPlannedColumn extends StatelessWidget {
  const _WeekPlannedColumn({
    required this.day,
    required this.weekday,
    required this.dateLabel,
  });

  final WarRoomDay day;
  final String weekday;
  final String dateLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          weekday,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(color: muted),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs / 2),
        LifeOsTabularText(
          dateLabel,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(color: muted),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        SizedBox(
          height: WarRoomLayout.weekBarHeight,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (day.highlight != null)
                const Icon(
                  Icons.flag_outlined,
                  size: LifeOSTokens.spaceSm,
                  color: LifeOSTokens.pillarHighlight,
                ),
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              Wrap(
                spacing: LifeOSTokens.spaceXs / 2,
                runSpacing: LifeOSTokens.spaceXs / 2,
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < day.prayers.length; i++)
                    Container(
                      width: LifeOSTokens.spaceXs,
                      height: LifeOSTokens.spaceXs,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: LifeOSTokens.pillarSpiritual,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs / 2),
        LifeOsTabularText(
          '${day.anchorCount}',
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: day.anchorCount > 0
                ? LifeOsTheme.secondaryText(theme.brightness)
                : muted,
          ),
        ),
      ],
    );
  }
}

class _MemoryTimeline extends StatelessWidget {
  const _MemoryTimeline({required this.notes, required this.onRetry});

  final List<WarRoomLinkedNote> notes;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    if (notes.isEmpty) {
      return EmptyStateView(
        title: strings.memoryEmptyTitle,
        message: strings.memoryEmptyMessage,
        actionLabel: strings.retry,
        onAction: onRetry,
        primary: false,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Heading(strings.memoryTimeline),
        const SizedBox(height: LifeOSTokens.spaceSm),
        for (final note in notes)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceXs,
            ),
            child: LifeOsSurface(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(note.title, style: theme.textTheme.bodyMedium),
                  if (note.subtitle.isNotEmpty) ...[
                    const SizedBox(height: LifeOSTokens.spaceXs / 2),
                    Text(
                      note.subtitle,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: LifeOsTheme.mutedText(theme.brightness),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ClickUpWorkspaces extends StatelessWidget {
  const _ClickUpWorkspaces({required this.tasks, required this.onRetry});

  final List<WarRoomClickUpTask> tasks;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    if (tasks.isEmpty) {
      return EmptyStateView(
        title: strings.clickupEmptyTitle,
        message: strings.clickupEmptyMessage,
        actionLabel: strings.retry,
        onAction: onRetry,
        primary: false,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Heading(strings.clickupWorkspaces),
        const SizedBox(height: LifeOSTokens.spaceSm),
        for (final task in tasks)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceXs,
            ),
            child: LifeOsSurface(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.checklist_outlined,
                    size: LifeOSTokens.spaceSm,
                    color: LifeOSTokens.pillarFinance,
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(task.title, style: theme.textTheme.bodyMedium),
                        const SizedBox(height: LifeOSTokens.spaceXs / 2),
                        Text(
                          '${task.workspaceTag} · ${task.status}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: LifeOsTheme.mutedText(theme.brightness),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.titleSmall?.copyWith(
        color: LifeOsTheme.secondaryText(theme.brightness),
      ),
    );
  }
}

class _MutedNote extends StatelessWidget {
  const _MutedNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: LifeOsTheme.mutedText(theme.brightness),
      ),
    );
  }
}

class _MetricBar extends StatelessWidget {
  const _MetricBar({
    required this.label,
    required this.valueLabel,
    required this.share,
    required this.color,
  });

  final String label;
  final String valueLabel;
  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
            LifeOsTabularText(
              valueLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs / 2),
        RepaintBoundary(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(
              WarRoomLayout.metricBarHeight,
            ),
            child: LinearProgressIndicator(
              value: share.clamp(0.0, 1.0),
              minHeight: WarRoomLayout.metricBarHeight,
              color: color,
              backgroundColor: color.withValues(
                alpha: LifeOSTokens.pillarTintAlpha,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HighlightAnchor extends StatelessWidget {
  const _HighlightAnchor({required this.highlight, required this.label});

  final WarRoomHighlight highlight;
  final String label;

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
              const Icon(
                Icons.flag_outlined,
                size: LifeOSTokens.spaceSm,
                color: LifeOSTokens.pillarHighlight,
              ),
              const SizedBox(width: LifeOSTokens.spaceXs / 2),
              Text(label, style: theme.textTheme.labelMedium),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(highlight.title, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _PrayerChip extends StatelessWidget {
  const _PrayerChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LifeOSTokens.pillarSpiritual.withValues(
          alpha: LifeOSTokens.pillarTintAlpha,
        ),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs / 2,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: LifeOSTokens.pillarSpiritual,
          ),
        ),
      ),
    );
  }
}

/// Proposed-slot chips fed by the shared Supervisor controller (TASK-502;
/// Doc 01 §6B-24-3). Pending proposals read as muted bordered chips;
/// proposals approved this session read as Dawn-Gold-tinted chips — the
/// `[LifeOS]` events now on the calendar.
class _ProposedSlotChips extends ConsumerWidget {
  const _ProposedSlotChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = SupervisorStrings.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(supervisorProposalsProvider);
    final populated = switch (async) {
      AsyncData(value: final SupervisorProposalsPopulated value) => value,
      _ => null,
    };
    if (populated == null) return const SizedBox.shrink();
    final items = <({SupervisorProposalView proposal, bool approved})>[
      for (final proposal in populated.proposals)
        (proposal: proposal, approved: false),
      for (final proposal in populated.scheduled)
        (proposal: proposal, approved: true),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.canvasProposedLabel,
            style: theme.textTheme.labelMedium,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            children: [
              for (final item in items)
                _ProposalChip(
                  proposal: item.proposal,
                  approved: item.approved,
                  strings: strings,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProposalChip extends StatelessWidget {
  const _ProposalChip({
    required this.proposal,
    required this.approved,
    required this.strings,
  });

  final SupervisorProposalView proposal;
  final bool approved;
  final SupervisorStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final label = approved
        ? strings.canvasApprovedSemantics
        : strings.canvasPendingSemantics;
    return Semantics(
      container: true,
      label: label,
      child: Container(
        decoration: BoxDecoration(
          color: approved
              ? LifeOSTokens.pillarHighlight.withValues(
                  alpha: LifeOSTokens.pillarTintAlpha,
                )
              : null,
          border: approved ? null : Border.all(color: borderColor(context)),
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
        ),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs / 2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              approved
                  ? Icons.check_circle_outline
                  : Icons.event_available_outlined,
              size: LifeOSTokens.spaceSm,
              color: approved ? LifeOSTokens.pillarHighlight : secondary,
            ),
            const SizedBox(width: LifeOSTokens.spaceXs / 2),
            Flexible(
              child: Text(
                proposal.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium,
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs / 2),
            LifeOsTabularText(
              strings.slotLabel(proposal.proposedStart, proposal.proposedEnd),
              style: theme.textTheme.labelSmall?.copyWith(color: secondary),
            ),
          ],
        ),
      ),
    );
  }
}
