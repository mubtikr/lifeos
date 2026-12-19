/// Strategy War Room center canvas (T-W6-02, Doc 01 §6B-24-2).
///
/// The Strategy Desk: a real Day timeline grid (hours 05:00–24:00 with
/// Actual telemetry blocks, Planned Highlight/prayer anchors and the
/// Calendar/Proposals lane) and an absolute-minute Week chart with y-axis,
/// legend, minute labels and per-day tooltips. Also hosts the Memory Timeline
/// and ClickUp Workspaces sections. All five mandatory faces are explicit
/// (Doc 01 §8-9); every colour/space/radius comes from `LifeOSTokens`.
library;

import 'dart:math' as math;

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
    required this.onSelectViewMode,
    required this.onOpenDay,
    required this.onOpenLibrary,
    required this.onConnectClickUp,
    required this.onToggleCollapsed,
    this.isMac = true,
    super.key,
  });

  /// The controller state.
  final AsyncValue<WarRoomState> async;

  /// Retry handler for the Error face.
  final VoidCallback onRetry;

  /// Opens the Today Highlight flow from the Empty CTA.
  final VoidCallback onLockHighlight;

  /// Switches the Strategy Desk between Day and Week views.
  final ValueChanged<WarRoomViewMode> onSelectViewMode;

  /// Opens the single-day grid for a day clicked in the week chart.
  final ValueChanged<DateTime> onOpenDay;

  /// Opens the Knowledge Library from the Memory Timeline empty CTA.
  final VoidCallback onOpenLibrary;

  /// Opens Connectors & Settings from the ClickUp empty CTA.
  final VoidCallback onConnectClickUp;

  /// Collapses the center canvas to a slim strip.
  final VoidCallback onToggleCollapsed;

  /// Whether keyboard hints render the Mac `⌘` glyph.
  final bool isMac;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context, isMac: isMac);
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
        isMac: isMac,
        onSelectViewMode: onSelectViewMode,
        onOpenDay: onOpenDay,
        onOpenLibrary: onOpenLibrary,
        onConnectClickUp: onConnectClickUp,
        onToggleCollapsed: onToggleCollapsed,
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
  const _PopulatedCanvas({
    required this.data,
    required this.isMac,
    required this.onSelectViewMode,
    required this.onOpenDay,
    required this.onOpenLibrary,
    required this.onConnectClickUp,
    required this.onToggleCollapsed,
  });

  final WarRoomPopulated data;
  final bool isMac;
  final ValueChanged<WarRoomViewMode> onSelectViewMode;
  final ValueChanged<DateTime> onOpenDay;
  final VoidCallback onOpenLibrary;
  final VoidCallback onConnectClickUp;
  final VoidCallback onToggleCollapsed;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context, isMac: isMac);
    final offlineMessage = data.offline
        ? data.lastSyncedAt != null
              ? strings.offlineBannerWithSync(
                  strings.syncTime(data.lastSyncedAt!),
                )
              : strings.offlineBanner
        : null;
    final Widget body;
    switch (data.section) {
      case WarRoomSection.memoryTimeline:
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CanvasSectionHeader(
              title: strings.memoryTimelineTitle,
              strings: strings,
              onToggleCollapsed: onToggleCollapsed,
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            _MemoryTimeline(
              notes: data.inspector.linkedNotes,
              onOpenLibrary: onOpenLibrary,
            ),
          ],
        );
      case WarRoomSection.clickupWorkspaces:
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CanvasSectionHeader(
              title: strings.clickupWorkspaces,
              strings: strings,
              onToggleCollapsed: onToggleCollapsed,
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            _ClickUpWorkspaces(
              tasks: data.inspector.clickupTasks,
              onConnectClickUp: onConnectClickUp,
            ),
          ],
        );
      case WarRoomSection.today:
      case WarRoomSection.weeklyWarRoom:
      case WarRoomSection.financeLedger:
      case WarRoomSection.healthHabits:
      case WarRoomSection.knowledgeLibrary:
      case WarRoomSection.connectorsSettings:
        body = _StrategyDesk(
          data: data,
          isMac: isMac,
          onSelectViewMode: onSelectViewMode,
          onOpenDay: onOpenDay,
          onToggleCollapsed: onToggleCollapsed,
        );
    }
    if (offlineMessage == null) return body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OfflineBanner(message: offlineMessage),
        const SizedBox(height: LifeOSTokens.spaceSm),
        body,
      ],
    );
  }
}

class _CanvasSectionHeader extends StatelessWidget {
  const _CanvasSectionHeader({
    required this.title,
    required this.strings,
    required this.onToggleCollapsed,
  });

  final String title;
  final WarRoomStrings strings;
  final VoidCallback onToggleCollapsed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _Heading(title)),
        _CollapseCanvasButton(strings: strings, onPressed: onToggleCollapsed),
      ],
    );
  }
}

class _CollapseCanvasButton extends StatelessWidget {
  const _CollapseCanvasButton({
    required this.strings,
    required this.onPressed,
  });

  final WarRoomStrings strings;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return IconButton(
      key: const ValueKey('war_room_canvas_toggle'),
      tooltip: strings.collapseCanvas,
      onPressed: onPressed,
      icon: const Icon(
        Icons.unfold_less_outlined,
        size: LifeOSTokens.spaceSm,
      ),
      color: LifeOsTheme.secondaryText(theme.brightness),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(
        minWidth: LifeOSTokens.spaceTouchTarget,
        minHeight: LifeOSTokens.spaceTouchTarget,
      ),
    );
  }
}

class _StrategyDesk extends StatelessWidget {
  const _StrategyDesk({
    required this.data,
    required this.isMac,
    required this.onSelectViewMode,
    required this.onOpenDay,
    required this.onToggleCollapsed,
  });

  final WarRoomPopulated data;
  final bool isMac;
  final ValueChanged<WarRoomViewMode> onSelectViewMode;
  final ValueChanged<DateTime> onOpenDay;
  final VoidCallback onToggleCollapsed;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context, isMac: isMac);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final week = data.week;
    final selectedDay = data.selectedDay;
    final showsDay = data.showsDay;
    final title = showsDay
        ? strings.longDate(selectedDay.date)
        : week.isEmpty
        ? strings.longDate(data.day.date)
        : strings.weekRange(week.first.date, week.last.date);
    final totalTrackedSec = week.fold<int>(
      0,
      (sum, day) => sum + day.trackedSec,
    );
    final totalFocusedSec = week.fold<int>(
      0,
      (sum, day) => sum + day.focusedSec,
    );
    final actualMinutes = showsDay
        ? selectedDay.trackedSec ~/ 60
        : totalTrackedSec ~/ 60;
    final focusedMinutes = showsDay
        ? selectedDay.focusedSec ~/ 60
        : totalFocusedSec ~/ 60;
    final mode = showsDay ? WarRoomViewMode.day : WarRoomViewMode.week;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: LifeOSTokens.spaceXs / 2),
                  Text(
                    strings.actualHeading(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            _SegmentedControl(
              mode: mode,
              strings: strings,
              onChanged: onSelectViewMode,
            ),
            _CollapseCanvasButton(
              strings: strings,
              onPressed: onToggleCollapsed,
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Wrap(
          spacing: LifeOSTokens.spaceSm,
          runSpacing: LifeOSTokens.spaceXs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            LifeOsTabularText(
              strings.totalActualLabel(actualMinutes),
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
            LifeOsTabularText(
              strings.totalFocusedLabel(focusedMinutes),
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
            if (showsDay && selectedDay.laserActive)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.bolt_outlined,
                    size: LifeOSTokens.spaceSm,
                    color: LifeOSTokens.pillarHighlight,
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs / 2),
                  Text(
                    strings.laserActive,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: LifeOSTokens.pillarHighlight,
                    ),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        if (showsDay)
          _Legend(
            items: [
              (
                label: strings.legendActual,
                color: LifeOSTokens.pillarHighlight,
                icon: null,
              ),
              (
                label: strings.legendPlanned,
                color: LifeOSTokens.pillarKnowledge,
                icon: null,
              ),
              (
                label: strings.legendHighlight,
                color: LifeOSTokens.pillarHighlight,
                icon: Icons.flag_outlined,
              ),
              (
                label: strings.legendPrayers,
                color: LifeOSTokens.pillarSpiritual,
                icon: Icons.mosque_outlined,
              ),
              (
                label: strings.legendProposals,
                color: LifeOSTokens.pillarFinance,
                icon: Icons.event_available_outlined,
              ),
              (
                label: strings.legendNow,
                color: LifeOSTokens.statusUrgent,
                icon: null,
              ),
            ],
          )
        else
          _Legend(
            items: [
              (
                label: strings.deepWorkLabel,
                color: LifeOSTokens.pillarHighlight,
                icon: null,
              ),
              (
                label: strings.workMaintenanceLabel,
                color: LifeOSTokens.pillarKnowledge,
                icon: null,
              ),
              (
                label: strings.driftLabel,
                color: LifeOSTokens.statusWarning,
                icon: null,
              ),
              (
                label: strings.otherLabel,
                color: secondary,
                icon: null,
              ),
            ],
          ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (showsDay)
          RepaintBoundary(
            child: _DayGrid(
              data: data,
              day: selectedDay,
              strings: strings,
            ),
          )
        else
          RepaintBoundary(
            child: _WeekChart(
              week: week,
              strings: strings,
              onOpenDay: onOpenDay,
            ),
          ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const _ProposedSlotChips(),
      ],
    );
  }
}

class _SegmentedControl extends StatelessWidget {
  const _SegmentedControl({
    required this.mode,
    required this.strings,
    required this.onChanged,
  });

  final WarRoomViewMode mode;
  final WarRoomStrings strings;
  final ValueChanged<WarRoomViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: elevatedColor(context),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
        border: Border.all(color: borderColor(context)),
      ),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs / 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SegmentButton(
            key: const ValueKey('war_room_view_day'),
            label: strings.dayView,
            selected: mode == WarRoomViewMode.day,
            onTap: () => onChanged(WarRoomViewMode.day),
          ),
          _SegmentButton(
            key: const ValueKey('war_room_view_week'),
            label: strings.weekView,
            selected: mode == WarRoomViewMode.week,
            onTap: () => onChanged(WarRoomViewMode.week),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatefulWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SegmentButton> createState() => _SegmentButtonState();
}

class _SegmentButtonState extends State<_SegmentButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = widget.selected;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: Semantics(
        button: true,
        selected: selected,
        label: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: LifeOSTokens.motionStandard,
            constraints: const BoxConstraints(
              minHeight: LifeOSTokens.spaceTouchTarget,
              minWidth: LifeOSTokens.spaceTouchTarget,
            ),
            alignment: Alignment.center,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: LifeOSTokens.spaceSm,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? LifeOSTokens.pillarHighlight.withValues(
                      alpha: LifeOSTokens.pillarTintAlpha,
                    )
                  : _hovered
                  ? elevatedColor(context).withValues(alpha: 0.6)
                  : elevatedColor(context).withValues(alpha: 0),
              borderRadius: BorderRadius.circular(
                LifeOSTokens.radiusCardMacos - 2,
              ),
            ),
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: selected
                    ? primaryTextColor(context)
                    : LifeOsTheme.secondaryText(theme.brightness),
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.items});

  final List<({String label, Color color, IconData? icon})> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Wrap(
      spacing: LifeOSTokens.spaceSm,
      runSpacing: LifeOSTokens.spaceXs,
      children: [
        for (final item in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (item.icon != null)
                Icon(item.icon, size: 14, color: item.color)
              else
                Container(
                  width: LifeOSTokens.spaceXs,
                  height: LifeOSTokens.spaceXs,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: item.color,
                  ),
                ),
              const SizedBox(width: LifeOSTokens.spaceXs / 2),
              Text(
                item.label,
                style: theme.textTheme.labelSmall?.copyWith(color: secondary),
              ),
            ],
          ),
      ],
    );
  }
}

class _DayGrid extends ConsumerWidget {
  const _DayGrid({
    required this.data,
    required this.day,
    required this.strings,
  });

  final WarRoomPopulated data;
  final WarRoomDay day;
  final WarRoomStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final border = borderColor(context);
    final dayStart = DateTime(
      day.date.year,
      day.date.month,
      day.date.day,
      WarRoomLayout.dayStartHour,
    );
    const totalMinutes =
        (WarRoomLayout.dayEndHour - WarRoomLayout.dayStartHour) * 60;
    const hourHeight = WarRoomLayout.hourHeight;
    const gridHeight =
        (WarRoomLayout.dayEndHour - WarRoomLayout.dayStartHour) * hourHeight;
    // Doc 01 §8-15: short slots must still fit one line of label at 1.3x
    // Dynamic Type, so the minimum chip height grows with the text scaler.
    final scaleExtra = math.max(
      0,
      MediaQuery.textScalerOf(context).scale(12) - 12,
    );
    final minBlockHeight = 22 + scaleExtra * 1.5;

    ({double top, double height})? slot(DateTime start, DateTime end) {
      final startMinutes = start.toLocal().difference(dayStart).inMinutes;
      final endMinutes = end.toLocal().difference(dayStart).inMinutes;
      final from = startMinutes.clamp(0, totalMinutes);
      final to = endMinutes.clamp(0, totalMinutes);
      if (to <= from) return null;
      final top = from / 60 * hourHeight;
      final rawHeight = (to - from) / 60 * hourHeight;
      final maxHeight = gridHeight - top;
      return (
        top: top,
        height: math.min(math.max(rawHeight, minBlockHeight), maxHeight),
      );
    }

    final dayTimeline = [
      for (final entry in data.timeline)
        if (entry.allDay ||
            _sameCivilDay(entry.start.toLocal(), day.date) ||
            _sameCivilDay(entry.end.toLocal(), day.date))
          entry,
    ];
    SupervisorProposalsPopulated? supervisor;
    final supervisorValue = ref.watch(supervisorProposalsProvider).value;
    if (supervisorValue is SupervisorProposalsPopulated) {
      supervisor = supervisorValue;
    }
    final pendingProposals = <SupervisorProposalView>[
      for (final proposal
          in supervisor?.proposals ?? const <SupervisorProposalView>[])
        if (_sameCivilDay(proposal.proposedStart.toLocal(), day.date)) proposal,
    ];
    final approvedProposals = <SupervisorProposalView>[
      for (final proposal
          in supervisor?.scheduled ?? const <SupervisorProposalView>[])
        if (_sameCivilDay(proposal.proposedStart.toLocal(), day.date)) proposal,
    ];
    final now = DateTime.now();
    final isToday =
        now.year == day.date.year &&
        now.month == day.date.month &&
        now.day == day.date.day;
    final nowMinutes =
        now.hour * 60 + now.minute - WarRoomLayout.dayStartHour * 60;
    final showNow = isToday && nowMinutes >= 0 && nowMinutes <= totalMinutes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Lane headings aligned with the three grid columns.
        Row(
          children: [
            const SizedBox(width: WarRoomLayout.hourGutterWidth),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: _LaneHeader(
                      label: strings.actualLaneLabel,
                      color: LifeOSTokens.pillarHighlight,
                      tooltip: strings.actualHeading(),
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: _LaneHeader(
                      label: strings.plannedLaneLabel,
                      color: LifeOSTokens.pillarKnowledge,
                      tooltip: strings.plannedHeading,
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: _LaneHeader(
                      label: strings.calendarLayerLabel,
                      color: LifeOSTokens.pillarFinance,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        SizedBox(
          height: gridHeight,
          child: Stack(
            children: [
              // Hour rows with gutter labels and subtle grid lines.
              for (
                var hour = WarRoomLayout.dayStartHour;
                hour < WarRoomLayout.dayEndHour;
                hour++
              )
                Positioned(
                  top: (hour - WarRoomLayout.dayStartHour) * hourHeight,
                  left: 0,
                  right: 0,
                  height: hourHeight,
                  child: Row(
                    children: [
                      SizedBox(
                        width: WarRoomLayout.hourGutterWidth,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(
                            end: LifeOSTokens.spaceXs,
                          ),
                          child: Align(
                            alignment: AlignmentDirectional.topEnd,
                            child: LifeOsTabularText(
                              strings.hourLabel(hour),
                              maxLines: 1,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Container(height: 1, color: border),
                        ),
                      ),
                    ],
                  ),
                ),
              // The three lanes.
              Positioned.fill(
                left: WarRoomLayout.hourGutterWidth,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _ActualLane(
                        day: day,
                        strings: strings,
                        slot: slot,
                      ),
                    ),
                    const SizedBox(width: LifeOSTokens.spaceXs),
                    Expanded(
                      child: _PlannedLane(
                        day: day,
                        strings: strings,
                        slot: slot,
                      ),
                    ),
                    const SizedBox(width: LifeOSTokens.spaceXs),
                    Expanded(
                      child: _CalendarLane(
                        day: day,
                        strings: strings,
                        slot: slot,
                        entries: dayTimeline,
                        pending: pendingProposals,
                        approved: approvedProposals,
                      ),
                    ),
                  ],
                ),
              ),
              if (showNow)
                Positioned(
                  top: nowMinutes / 60 * hourHeight,
                  left: 0,
                  right: 0,
                  child: Semantics(
                    label: strings.nowLabel,
                    child: Row(
                      children: [
                        const SizedBox(
                          width: WarRoomLayout.hourGutterWidth,
                        ),
                        Expanded(
                          child: Container(
                            height: 2,
                            color: LifeOSTokens.statusUrgent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _DayMetrics(day: day, strings: strings),
        if (data.inspector.clickupTasks.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          _DayTasks(
            tasks: data.inspector.clickupTasks,
            strings: strings,
          ),
        ],
      ],
    );
  }

  static bool _sameCivilDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _LaneHeader extends StatelessWidget {
  const _LaneHeader({
    required this.label,
    required this.color,
    this.tooltip,
  });

  final String label;
  final Color color;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final row = Row(
      children: [
        Container(
          width: LifeOSTokens.spaceXs,
          height: LifeOSTokens.spaceXs,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: LifeOSTokens.spaceXs / 2),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
    return tooltip == null ? row : Tooltip(message: tooltip, child: row);
  }
}

typedef _SlotResolver = ({double top, double height})? Function(
  DateTime start,
  DateTime end,
);

class _ActualLane extends StatelessWidget {
  const _ActualLane({
    required this.day,
    required this.strings,
    required this.slot,
  });

  final WarRoomDay day;
  final WarRoomStrings strings;
  final _SlotResolver slot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final children = <Widget>[];
    for (final block in day.blocks) {
      final placed = slot(block.start, block.end);
      if (placed == null) continue;
      final color = _focusColor(block.focusClass, theme);
      final fallback = strings.focusClassLabel(block.focusClass);
      final label = block.title.trim().isEmpty ? fallback : block.title.trim();
      final window = strings.clockRange(
        block.start.toLocal(),
        block.end.toLocal(),
      );
      final minutes = block.seconds ~/ 60;
      final semantics = strings.actualBlockSemantics(label, window, minutes);
      children.add(
        Positioned(
          top: placed.top,
          left: 0,
          right: 0,
          height: placed.height,
          child: _TimelineBlock(
            color: color,
            semantics: semantics,
            label: label,
            window: placed.height >= 46 ? window : null,
            icon: null,
          ),
        ),
      );
    }
    if (children.isEmpty) {
      return Align(
        alignment: AlignmentDirectional.topStart,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            top: LifeOSTokens.spaceXs,
          ),
          child: _LaneNote(
            day.hasActual
                ? strings.noActualBlocksForDay
                : strings.noTelemetryForDay,
          ),
        ),
      );
    }
    return Stack(children: children);
  }

  static Color _focusColor(String focusClass, ThemeData theme) =>
      switch (focusClass) {
        'deep_work' ||
        'deep_creative' ||
        'deep' ||
        'focused' => LifeOSTokens.pillarHighlight,
        'work_maintenance' ||
        'operational_work' ||
        'maintenance' => LifeOSTokens.pillarKnowledge,
        'drift' || 'distraction' => LifeOSTokens.statusWarning,
        _ => LifeOsTheme.mutedText(theme.brightness),
      };
}

class _PlannedLane extends StatelessWidget {
  const _PlannedLane({
    required this.day,
    required this.strings,
    required this.slot,
  });

  final WarRoomDay day;
  final WarRoomStrings strings;
  final _SlotResolver slot;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    final unpositioned = <Widget>[];
    final highlight = day.highlight;
    if (highlight != null) {
      final title = highlight.title.trim().isEmpty
          ? strings.highlightLabel
          : highlight.title.trim();
      final start = highlight.start;
      final end = highlight.end;
      final placed = start != null && end != null ? slot(start, end) : null;
      if (placed != null) {
        final window = strings.clockRange(start!.toLocal(), end!.toLocal());
        children.add(
          Positioned(
            top: placed.top,
            left: 0,
            right: 0,
            height: placed.height,
            child: _TimelineBlock(
              color: LifeOSTokens.pillarHighlight,
              semantics: strings.highlightWindowSemantics(title, window),
              label: title,
              window: placed.height >= 46 ? window : null,
              icon: Icons.flag_outlined,
            ),
          ),
        );
      } else {
        final window = start != null && end != null
            ? strings.clockRange(start.toLocal(), end.toLocal())
            : strings.highlightLabel;
        unpositioned.add(
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceXs / 2,
            ),
            child: _AnchorChip(
              color: LifeOSTokens.pillarHighlight,
              semantics: strings.highlightWindowSemantics(title, window),
              icon: Icons.flag_outlined,
              label: title,
            ),
          ),
        );
      }
    }
    for (final prayer in day.prayers) {
      final name = strings.prayerName(prayer.name);
      final status = strings.prayerStatus(prayer.status);
      final at = prayer.at;
      if (at != null) {
        final placed = slot(at, at.add(const Duration(minutes: 30)));
        if (placed != null) {
          final window = strings.clockRange(
            at.toLocal(),
            at.add(const Duration(minutes: 30)).toLocal(),
          );
          children.add(
            Positioned(
              top: placed.top,
              left: 0,
              right: 0,
              height: placed.height,
              child: _TimelineBlock(
                color: LifeOSTokens.pillarSpiritual,
                semantics: strings.prayerAnchorSemantics(name, status, window),
                label: name,
                window: placed.height >= 46 ? window : null,
                icon: Icons.mosque_outlined,
              ),
            ),
          );
        }
      } else {
        final window = strings.prayerStatus(prayer.status);
        unpositioned.add(
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceXs / 2,
            ),
            child: _AnchorChip(
              color: LifeOSTokens.pillarSpiritual,
              semantics: strings.prayerAnchorSemantics(name, status, window),
              icon: Icons.mosque_outlined,
              label: '$name · $status',
            ),
          ),
        );
      }
    }
    if (unpositioned.isNotEmpty) {
      children.add(
        Positioned(
          top: LifeOSTokens.spaceXs,
          left: 0,
          right: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: unpositioned,
          ),
        ),
      );
    }
    if (children.isEmpty) {
      return Align(
        alignment: AlignmentDirectional.topStart,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            top: LifeOSTokens.spaceXs,
          ),
          child: _LaneNote(strings.noPlannedAnchorsForDay),
        ),
      );
    }
    return Stack(children: children);
  }
}

class _CalendarLane extends StatelessWidget {
  const _CalendarLane({
    required this.day,
    required this.strings,
    required this.slot,
    required this.entries,
    required this.pending,
    required this.approved,
  });

  final WarRoomDay day;
  final WarRoomStrings strings;
  final _SlotResolver slot;
  final List<WarRoomTimelineEntry> entries;
  final List<SupervisorProposalView> pending;
  final List<SupervisorProposalView> approved;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    final allDayChips = <Widget>[];
    for (final entry in entries) {
      final kind = entry.kind.toLowerCase();
      final isProposal = kind == 'proposal';
      final isDismissed = kind == 'dismissed' || kind == 'rejected';
      final marker = isDismissed
          ? '${strings.dismissedMarkerLabel} · ${entry.title}'
          : isProposal
          ? '${strings.proposedMarkerLabel} · ${entry.title}'
          : entry.title;
      final color = isDismissed
          ? LifeOsTheme.mutedText(Theme.of(context).brightness)
          : isProposal
          ? LifeOSTokens.pillarKnowledge
          : kind == 'owned'
          ? LifeOSTokens.pillarHighlight
          : LifeOSTokens.pillarFinance;
      if (entry.allDay) {
        allDayChips.add(
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceXs / 2,
            ),
            child: _AnchorChip(
              color: color,
              semantics: strings.timelineEntrySemantics(
                marker,
                strings.allDayLabel,
              ),
              icon: Icons.event_note_outlined,
              label: '${strings.allDayLabel} · ${entry.title}',
            ),
          ),
        );
        continue;
      }
      final placed = slot(entry.start, entry.end);
      if (placed == null) continue;
      final window = strings.clockRange(
        entry.start.toLocal(),
        entry.end.toLocal(),
      );
      children.add(
        Positioned(
          top: placed.top,
          left: 0,
          right: 0,
          height: placed.height,
          child: _TimelineBlock(
            color: color,
            semantics: strings.timelineEntrySemantics(marker, window),
            label: marker,
            window: placed.height >= 46 ? window : null,
            icon: isProposal ? Icons.event_available_outlined : null,
          ),
        ),
      );
    }
    for (final proposal in pending) {
      final placed = slot(proposal.proposedStart, proposal.proposedEnd);
      if (placed == null) continue;
      final marker = '${strings.proposedMarkerLabel} · ${proposal.title}';
      final window = strings.clockRange(
        proposal.proposedStart.toLocal(),
        proposal.proposedEnd.toLocal(),
      );
      children.add(
        Positioned(
          top: placed.top,
          left: 0,
          right: 0,
          height: placed.height,
          child: _TimelineBlock(
            color: LifeOSTokens.pillarKnowledge,
            semantics: strings.timelineEntrySemantics(marker, window),
            label: marker,
            window: placed.height >= 46 ? window : null,
            icon: Icons.event_available_outlined,
          ),
        ),
      );
    }
    for (final proposal in approved) {
      final placed = slot(proposal.proposedStart, proposal.proposedEnd);
      if (placed == null) continue;
      final marker = '${strings.approvedMarkerLabel} · ${proposal.title}';
      final window = strings.clockRange(
        proposal.proposedStart.toLocal(),
        proposal.proposedEnd.toLocal(),
      );
      children.add(
        Positioned(
          top: placed.top,
          left: 0,
          right: 0,
          height: placed.height,
          child: _TimelineBlock(
            color: LifeOSTokens.pillarHighlight,
            semantics: strings.timelineEntrySemantics(marker, window),
            label: marker,
            window: placed.height >= 46 ? window : null,
            icon: Icons.check_circle_outline,
          ),
        ),
      );
    }
    if (allDayChips.isNotEmpty) {
      children.add(
        Positioned(
          top: LifeOSTokens.spaceXs,
          left: 0,
          right: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: allDayChips,
          ),
        ),
      );
    }
    if (children.isEmpty) {
      return Align(
        alignment: AlignmentDirectional.topStart,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            top: LifeOSTokens.spaceXs,
          ),
          child: ExcludeSemantics(
            child: Text(
              '—',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: LifeOsTheme.mutedText(Theme.of(context).brightness),
              ),
            ),
          ),
        ),
      );
    }
    return Stack(children: children);
  }
}

class _TimelineBlock extends StatelessWidget {
  const _TimelineBlock({
    required this.color,
    required this.semantics,
    required this.label,
    required this.window,
    required this.icon,
  });

  final Color color;
  final String semantics;
  final String label;
  final String? window;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final window = this.window;
    // A second line only renders when scaled text still fits the slot height
    // (Doc 01 §8-15: 1.3x Dynamic Type must never clip inside a chip).
    final scaleExtra = math.max(
      0,
      MediaQuery.textScalerOf(context).scale(12) - 12,
    );
    final twoLineThreshold = 46 + scaleExtra * 3;
    return LayoutBuilder(
      builder: (context, constraints) {
        final visibleWindow =
            window != null && constraints.maxHeight >= twoLineThreshold
            ? window
            : null;
        return Tooltip(
          message: semantics,
          child: Semantics(
            container: true,
            label: semantics,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: color.withValues(alpha: LifeOSTokens.pillarTintAlpha),
                borderRadius: BorderRadius.circular(LifeOSTokens.spaceXs / 2),
                border: BorderDirectional(
                  start: BorderSide(color: color, width: 2),
                ),
              ),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceXs / 2,
                vertical: 2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 12, color: color),
                        const SizedBox(width: LifeOSTokens.spaceXs / 4),
                      ],
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: primaryTextColor(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (visibleWindow != null)
                    LifeOsTabularText(
                      visibleWindow,
                      maxLines: 1,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: LifeOsTheme.secondaryText(theme.brightness),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AnchorChip extends StatelessWidget {
  const _AnchorChip({
    required this.color,
    required this.semantics,
    required this.icon,
    required this.label,
  });

  final Color color;
  final String semantics;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      label: semantics,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs / 2,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: LifeOSTokens.pillarTintAlpha),
          borderRadius: BorderRadius.circular(LifeOSTokens.spaceXs / 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: LifeOSTokens.spaceXs / 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: primaryTextColor(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LaneNote extends StatelessWidget {
  const _LaneNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      maxLines: 4,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodySmall?.copyWith(
        color: LifeOsTheme.mutedText(theme.brightness),
      ),
    );
  }
}

class _DayMetrics extends StatelessWidget {
  const _DayMetrics({required this.day, required this.strings});

  final WarRoomDay day;
  final WarRoomStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metrics = <({String label, int seconds, Color color})>[
      (
        label: strings.deepWorkLabel,
        seconds: day.deepWorkSec,
        color: LifeOSTokens.pillarHighlight,
      ),
      (
        label: strings.workMaintenanceLabel,
        seconds: day.workMaintenanceSec,
        color: LifeOSTokens.pillarKnowledge,
      ),
      (
        label: strings.driftLabel,
        seconds: day.driftSec,
        color: LifeOSTokens.statusWarning,
      ),
      (
        label: strings.otherLabel,
        seconds: day.otherSec,
        color: LifeOsTheme.mutedText(theme.brightness),
      ),
    ];
    return Wrap(
      spacing: LifeOSTokens.spaceSm,
      runSpacing: LifeOSTokens.spaceXs,
      children: [
        for (final metric in metrics)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: LifeOSTokens.spaceXs,
                height: LifeOSTokens.spaceXs,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: metric.color,
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs / 2),
              Text(metric.label, style: theme.textTheme.bodySmall),
              const SizedBox(width: LifeOSTokens.spaceXs / 2),
              LifeOsTabularText(
                strings.minutesLabel(metric.seconds ~/ 60),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _DayTasks extends StatelessWidget {
  const _DayTasks({required this.tasks, required this.strings});

  final List<WarRoomClickUpTask> tasks;
  final WarRoomStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Heading(strings.clickupWorkspaces),
        const SizedBox(height: LifeOSTokens.spaceXs),
        for (final task in tasks.take(4))
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceXs / 2,
            ),
            child: Row(
              children: [
                Icon(
                  task.isDone
                      ? Icons.check_circle_outline
                      : Icons.radio_button_unchecked,
                  size: LifeOSTokens.spaceSm,
                  color: task.isDone ? LifeOSTokens.pillarFinance : muted,
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      decoration: task.isDone
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Flexible(
                  child: Text(
                    strings.clickupStatus(task.status),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(color: muted),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart({
    required this.week,
    required this.strings,
    required this.onOpenDay,
  });

  final List<WarRoomDay> week;
  final WarRoomStrings strings;
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final border = borderColor(context);
    final maxMinutes = week.fold<int>(
      0,
      (max, day) => math.max(max, (day.trackedSec / 60).round()),
    );
    final axisMax = maxMinutes <= 0 ? 120 : ((maxMinutes + 119) ~/ 120) * 120;
    const tickCount = 4;
    final ticks = <int>[
      for (var i = 0; i <= tickCount; i++) axisMax * i ~/ tickCount,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: WarRoomLayout.weekChartHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: WarRoomLayout.weekAxisWidth,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final tick in ticks)
                      Positioned(
                        top:
                            (1 - tick / axisMax) *
                                WarRoomLayout.weekChartHeight -
                            8,
                        left: 0,
                        right: LifeOSTokens.spaceXs,
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: LifeOsTabularText(
                            strings.minutesAxisLabel(tick),
                            maxLines: 1,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: muted,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    for (final tick in ticks)
                      Positioned(
                        top:
                            (1 - tick / axisMax) *
                            WarRoomLayout.weekChartHeight,
                        left: 0,
                        right: 0,
                        child: Container(height: 1, color: border),
                      ),
                    Positioned.fill(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final day in week)
                            Expanded(
                              child: _WeekBar(
                                day: day,
                                axisMaxMinutes: axisMax,
                                strings: strings,
                                onTap: () => onOpenDay(day.date),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(width: WarRoomLayout.weekAxisWidth),
            Expanded(
              child: Row(
                children: [
                  for (final day in week)
                    Expanded(
                      child: _WeekDayLabel(
                        day: day,
                        strings: strings,
                        onTap: () => onOpenDay(day.date),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _WeekBar extends StatefulWidget {
  const _WeekBar({
    required this.day,
    required this.axisMaxMinutes,
    required this.strings,
    required this.onTap,
  });

  final WarRoomDay day;
  final int axisMaxMinutes;
  final WarRoomStrings strings;
  final VoidCallback onTap;

  @override
  State<_WeekBar> createState() => _WeekBarState();
}

class _WeekBarState extends State<_WeekBar> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = widget.strings;
    final day = widget.day;
    final dayLabel =
        '${strings.weekdayShort(day.date.weekday)} '
        '${strings.dayNumber(day.date)}';
    final tooltip = strings.weekBarTooltip(
      dayLabel: dayLabel,
      focusedMinutes: day.focusedSec ~/ 60,
      maintenanceMinutes: day.workMaintenanceSec ~/ 60,
      driftMinutes: day.driftSec ~/ 60,
    );
    const chartHeight = WarRoomLayout.weekChartHeight;
    double heightFor(int seconds) =>
        (seconds / 60) / widget.axisMaxMinutes * chartHeight;
    final segments = <({int seconds, Color color})>[
      (
        seconds: day.otherSec,
        color: LifeOsTheme.mutedText(theme.brightness),
      ),
      (seconds: day.driftSec, color: LifeOSTokens.statusWarning),
      (seconds: day.workMaintenanceSec, color: LifeOSTokens.pillarKnowledge),
      (seconds: day.deepWorkSec, color: LifeOSTokens.pillarHighlight),
    ];
    final totalHeight = segments.fold<double>(
      0,
      (sum, segment) => sum + heightFor(segment.seconds),
    );
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          label: tooltip,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: LifeOSTokens.motionStandard,
              margin: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceXs / 2,
              ),
              decoration: BoxDecoration(
                color: _hovered
                    ? elevatedColor(context)
                    : elevatedColor(context).withValues(alpha: 0),
                borderRadius: BorderRadius.circular(
                  LifeOSTokens.radiusCardMacos,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (totalHeight <= 0)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        bottom: LifeOSTokens.spaceXs,
                      ),
                      child: ExcludeSemantics(
                        child: LifeOsTabularText(
                          '–',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: LifeOsTheme.mutedText(theme.brightness),
                          ),
                        ),
                      ),
                    )
                  else
                    for (final segment in segments)
                      if (segment.seconds > 0)
                        SizedBox(
                          height: heightFor(segment.seconds),
                          width: double.infinity,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: segment.color,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekDayLabel extends StatelessWidget {
  const _WeekDayLabel({
    required this.day,
    required this.strings,
    required this.onTap,
  });

  final WarRoomDay day;
  final WarRoomStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Semantics(
        button: true,
        label:
            '${strings.weekdayShort(day.date.weekday)} '
            '${strings.dayNumber(day.date)}',
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            vertical: LifeOSTokens.spaceXs / 2,
          ),
          child: Column(
            children: [
              Text(
                strings.weekdayShort(day.date.weekday),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(color: muted),
              ),
              const SizedBox(height: LifeOSTokens.spaceXs / 4),
              LifeOsTabularText(
                strings.dayNumber(day.date),
                maxLines: 1,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(color: secondary),
              ),
              const SizedBox(height: LifeOSTokens.spaceXs / 4),
              LifeOsTabularText(
                strings.minutesAxisLabel(day.trackedSec ~/ 60),
                maxLines: 1,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(color: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemoryTimeline extends StatelessWidget {
  const _MemoryTimeline({required this.notes, required this.onOpenLibrary});

  final List<WarRoomLinkedNote> notes;
  final VoidCallback onOpenLibrary;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    if (notes.isEmpty) {
      return EmptyStateView(
        title: strings.memoryEmptyTitle,
        message: strings.memoryEmptyMessage,
        actionLabel: strings.memoryEmptyCta,
        onAction: onOpenLibrary,
        primary: false,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final note in notes)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceXs,
            ),
            child: LifeOsSurface(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    note.source == 'memory'
                        ? Icons.psychology_outlined
                        : Icons.menu_book_outlined,
                    size: LifeOSTokens.spaceSm,
                    color: note.source == 'memory'
                        ? LifeOSTokens.pillarKnowledge
                        : LifeOSTokens.pillarFinance,
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(note.title, style: theme.textTheme.bodyMedium),
                        const SizedBox(height: LifeOSTokens.spaceXs / 2),
                        Wrap(
                          spacing: LifeOSTokens.spaceXs,
                          runSpacing: LifeOSTokens.spaceXs / 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (note.subtitle.isNotEmpty)
                              Text(
                                strings.linkedNoteType(note.subtitle),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: muted,
                                ),
                              ),
                            if (note.at != null)
                              LifeOsTabularText(
                                strings.shortDate(note.at!),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: muted,
                                ),
                              ),
                          ],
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

class _ClickUpWorkspaces extends StatelessWidget {
  const _ClickUpWorkspaces({
    required this.tasks,
    required this.onConnectClickUp,
  });

  final List<WarRoomClickUpTask> tasks;
  final VoidCallback onConnectClickUp;

  static bool _isWorkTag(String raw) {
    final normalized = raw.trim().toLowerCase();
    return normalized == 'work' ||
        normalized == 'career_income' ||
        normalized.startsWith('work_') ||
        normalized.startsWith('career_income_') ||
        normalized.startsWith('career');
  }

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    if (tasks.isEmpty) {
      return EmptyStateView(
        title: strings.clickupEmptyTitle,
        message: strings.clickupEmptyMessage,
        actionLabel: strings.clickupConnectCta,
        onAction: onConnectClickUp,
        primary: false,
      );
    }
    final work = [
      for (final task in tasks)
        if (_isWorkTag(task.workspaceTag)) task,
    ];
    final private = [
      for (final task in tasks)
        if (!_isWorkTag(task.workspaceTag)) task,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (work.isNotEmpty) ...[
          Text(
            strings.clickupGroupWork,
            style: theme.textTheme.labelMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          for (final task in work)
            _ClickUpTaskCard(task: task, strings: strings),
          if (private.isNotEmpty) const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        if (private.isNotEmpty) ...[
          Text(
            strings.clickupGroupPrivate,
            style: theme.textTheme.labelMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          for (final task in private)
            _ClickUpTaskCard(task: task, strings: strings),
        ],
      ],
    );
  }
}

class _ClickUpTaskCard extends StatelessWidget {
  const _ClickUpTaskCard({required this.task, required this.strings});

  final WarRoomClickUpTask task;
  final WarRoomStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final priority = int.tryParse(task.priority ?? '');
    final priorityLabel = priority == null
        ? ''
        : strings.clickupPriority(priority);
    final due = task.dueAt;
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        bottom: LifeOSTokens.spaceXs,
      ),
      child: LifeOsSurface(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              task.isDone
                  ? Icons.check_circle_outline
                  : Icons.checklist_outlined,
              size: LifeOSTokens.spaceSm,
              color: task.isDone
                  ? LifeOSTokens.pillarFinance
                  : LifeOSTokens.pillarFinance,
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      decoration: task.isDone
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: LifeOSTokens.spaceXs / 2),
                  Wrap(
                    spacing: LifeOSTokens.spaceXs,
                    runSpacing: LifeOSTokens.spaceXs / 2,
                    children: [
                      Text(
                        strings.clickupWorkspaceTag(task.workspaceTag),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: muted,
                        ),
                      ),
                      Text(
                        strings.clickupStatus(task.status),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: muted,
                        ),
                      ),
                      if (due != null)
                        LifeOsTabularText(
                          strings.clickupDue(due),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: muted,
                          ),
                        ),
                      if (priorityLabel.isNotEmpty)
                        Text(
                          priorityLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: LifeOSTokens.statusWarning,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.titleSmall?.copyWith(
        color: LifeOsTheme.secondaryText(theme.brightness),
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
