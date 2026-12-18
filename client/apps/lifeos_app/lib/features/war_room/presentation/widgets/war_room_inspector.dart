/// Right inspector of the Strategy War Room (TASK-405, T-W6-02, Doc 01
/// §6B-24-3).
///
/// System 2 Context Assistant with three segments — Assistant (priority
/// breakdown, cached AI briefing with refresh, linked books/notes),
/// Proposals (the preserved TASK-502 AI Supervisor Schedule Queue and Day
/// Rebalance plan) and Review (Weekly Strategy Review Studio with inline
/// insight cards and calm deferred/retry handling). Collapsible to a slim
/// strip; every value comes from `LifeOSTokens`.
library;

import 'dart:async';

import 'package:flutter/services.dart';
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

/// Right inspector of the Strategy War Room.
class WarRoomInspector extends StatelessWidget {
  /// Creates the inspector.
  const WarRoomInspector({
    required this.async,
    required this.onRetry,
    required this.onRunReview,
    required this.onRefreshBriefing,
    required this.onSelectTab,
    required this.onToggleCollapsed,
    required this.onOpenLibrary,
    required this.onOpenSettings,
    super.key,
  });

  /// The controller state.
  final AsyncValue<WarRoomState> async;

  /// Retry handler for the Error face.
  final VoidCallback onRetry;

  /// Runs the Manual Weekly Strategy Review.
  final VoidCallback onRunReview;

  /// Regenerates today's cached AI briefing.
  final VoidCallback onRefreshBriefing;

  /// Selects one of the three inspector segments.
  final ValueChanged<WarRoomInspectorTab> onSelectTab;

  /// Collapses or expands the inspector panel.
  final VoidCallback onToggleCollapsed;

  /// Opens the Knowledge Library from the linked notes card.
  final VoidCallback onOpenLibrary;

  /// Opens Connectors & Settings (for calendar connection hints).
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final populated = switch (async) {
      AsyncData(value: final WarRoomPopulated value) => value,
      _ => null,
    };
    final collapsed = populated?.inspectorCollapsed ?? false;
    final Widget content;
    if (collapsed) {
      content = _CollapsedInspector(
        strings: strings,
        onExpand: onToggleCollapsed,
      );
    } else {
      final body = switch (async) {
        AsyncLoading() ||
        AsyncData(value: WarRoomLoading()) => const _InspectorLoading(),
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
          title: strings.inspectorEmptyTitle,
          message: strings.inspectorEmptyMessage,
          actionLabel: strings.retry,
          onAction: onRetry,
          primary: false,
        ),
        AsyncData(value: final WarRoomPopulated value) => _PopulatedInspector(
          data: value,
          onRunReview: onRunReview,
          onRefreshBriefing: onRefreshBriefing,
          onSelectTab: onSelectTab,
          onToggleCollapsed: onToggleCollapsed,
          onOpenLibrary: onOpenLibrary,
          onOpenSettings: onOpenSettings,
        ),
      };
      content = SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: body,
      );
    }
    return Container(
      width: collapsed
          ? WarRoomLayout.collapsedInspectorWidth
          : WarRoomLayout.inspectorWidth,
      decoration: BoxDecoration(
        color: surfaceColor(context),
        border: BorderDirectional(
          start: BorderSide(color: borderColor(context)),
        ),
      ),
      child: content,
    );
  }
}

class _CollapsedInspector extends StatelessWidget {
  const _CollapsedInspector({
    required this.strings,
    required this.onExpand,
  });

  final WarRoomStrings strings;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        const SizedBox(height: LifeOSTokens.spaceSm),
        IconButton(
          key: const ValueKey('war_room_inspector_toggle'),
          tooltip: strings.expandInspector,
          onPressed: onExpand,
          icon: const Icon(
            Icons.unfold_more_outlined,
            size: LifeOSTokens.spaceSm,
          ),
          color: LifeOsTheme.secondaryText(theme.brightness),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(
            minWidth: LifeOSTokens.spaceTouchTarget,
            minHeight: LifeOSTokens.spaceTouchTarget,
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        const Icon(
          Icons.auto_awesome_outlined,
          size: LifeOSTokens.spaceSm,
          color: LifeOSTokens.pillarKnowledge,
        ),
      ],
    );
  }
}

class _InspectorLoading extends StatelessWidget {
  const _InspectorLoading();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LoadingShimmer(height: 16),
        SizedBox(height: LifeOSTokens.spaceSm),
        LoadingShimmer(height: 96),
        SizedBox(height: LifeOSTokens.spaceSm),
        LoadingShimmer(height: 96),
      ],
    );
  }
}

class _PopulatedInspector extends StatelessWidget {
  const _PopulatedInspector({
    required this.data,
    required this.onRunReview,
    required this.onRefreshBriefing,
    required this.onSelectTab,
    required this.onToggleCollapsed,
    required this.onOpenLibrary,
    required this.onOpenSettings,
  });

  final WarRoomPopulated data;
  final VoidCallback onRunReview;
  final VoidCallback onRefreshBriefing;
  final ValueChanged<WarRoomInspectorTab> onSelectTab;
  final VoidCallback onToggleCollapsed;
  final VoidCallback onOpenLibrary;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    final offlineMessage = data.offline
        ? data.lastSyncedAt != null
              ? strings.offlineBannerWithSync(
                  strings.syncTime(data.lastSyncedAt!),
                )
              : strings.offlineBanner
        : null;
    final Widget body;
    switch (data.inspectorTab) {
      case WarRoomInspectorTab.assistant:
        body = _AssistantTab(
          data: data,
          onRefreshBriefing: onRefreshBriefing,
          onOpenLibrary: onOpenLibrary,
        );
      case WarRoomInspectorTab.proposals:
        body = _SupervisorQueueCard(onOpenSettings: onOpenSettings);
      case WarRoomInspectorTab.review:
        body = _ReviewStudioCard(
          review: data.inspector.latestReview,
          running: data.reviewRunning,
          failed: data.reviewFailed,
          deferred: data.reviewDeferred,
          retryAfterSeconds: data.reviewRetryAfterSeconds,
          quotaUsedPct: data.reviewQuotaUsedPct,
          onRunReview: onRunReview,
        );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (offlineMessage != null) ...[
          OfflineBanner(message: offlineMessage),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        Row(
          children: [
            const Icon(
              Icons.auto_awesome_outlined,
              size: LifeOSTokens.spaceSm,
              color: LifeOSTokens.pillarKnowledge,
            ),
            const SizedBox(width: LifeOSTokens.spaceXs / 2),
            Expanded(
              child: Text(
                strings.inspectorTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall,
              ),
            ),
            IconButton(
              key: const ValueKey('war_room_inspector_toggle'),
              tooltip: strings.collapseInspector,
              onPressed: onToggleCollapsed,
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
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        _InspectorTabs(
          current: data.inspectorTab,
          strings: strings,
          onSelect: onSelectTab,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        body,
      ],
    );
  }
}

class _InspectorTabs extends StatelessWidget {
  const _InspectorTabs({
    required this.current,
    required this.strings,
    required this.onSelect,
  });

  final WarRoomInspectorTab current;
  final WarRoomStrings strings;
  final ValueChanged<WarRoomInspectorTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final tabs = <({WarRoomInspectorTab tab, String label})>[
      (
        tab: WarRoomInspectorTab.assistant,
        label: strings.inspectorTabAssistant,
      ),
      (
        tab: WarRoomInspectorTab.proposals,
        label: strings.inspectorTabProposals,
      ),
      (tab: WarRoomInspectorTab.review, label: strings.inspectorTabReview),
    ];
    return Row(
      children: [
        for (var i = 0; i < tabs.length; i++) ...[
          if (i > 0) const SizedBox(width: LifeOSTokens.spaceXs / 2),
          Expanded(
            child: _InspectorTabButton(
              key: ValueKey('war_room_inspector_tab_${tabs[i].tab.name}'),
              label: tabs[i].label,
              selected: current == tabs[i].tab,
              onTap: () => onSelect(tabs[i].tab),
            ),
          ),
        ],
      ],
    );
  }
}

class _InspectorTabButton extends StatefulWidget {
  const _InspectorTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_InspectorTabButton> createState() => _InspectorTabButtonState();
}

class _InspectorTabButtonState extends State<_InspectorTabButton> {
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
            ),
            alignment: Alignment.center,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: LifeOSTokens.spaceXs / 2,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? LifeOSTokens.pillarHighlight.withValues(
                      alpha: LifeOSTokens.pillarTintAlpha,
                    )
                  : _hovered
                  ? elevatedColor(context)
                  : elevatedColor(context).withValues(alpha: 0),
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
              border: Border.all(
                color: selected
                    ? LifeOSTokens.pillarHighlight.withValues(alpha: 0.5)
                    : borderColor(context),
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

class _AssistantTab extends StatelessWidget {
  const _AssistantTab({
    required this.data,
    required this.onRefreshBriefing,
    required this.onOpenLibrary,
  });

  final WarRoomPopulated data;
  final VoidCallback onRefreshBriefing;
  final VoidCallback onOpenLibrary;

  @override
  Widget build(BuildContext context) {
    final inspector = data.inspector;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PriorityBreakdown(day: data.selectedDay),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _BriefingCard(
          message: inspector.briefingMessage,
          generatedAt: inspector.briefingGeneratedAt,
          cached: inspector.briefingCached,
          cards: inspector.briefingCards,
          refreshing: data.briefingRefreshing,
          failed: data.briefingRefreshFailed,
          onRefresh: onRefreshBriefing,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _LinkedNotesCard(
          notes: inspector.linkedNotes,
          onOpenLibrary: onOpenLibrary,
        ),
      ],
    );
  }
}

class _PriorityBreakdown extends StatelessWidget {
  const _PriorityBreakdown({required this.day});

  final WarRoomDay day;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    final lines = <({String label, String value, Color color})>[
      (
        label: strings.deepWorkLabel,
        value: strings.minutesLabel(day.deepWorkSec ~/ 60),
        color: LifeOSTokens.pillarHighlight,
      ),
      (
        label: strings.workMaintenanceLabel,
        value: strings.minutesLabel(day.workMaintenanceSec ~/ 60),
        color: LifeOSTokens.pillarKnowledge,
      ),
      (
        label: strings.driftLabel,
        value: strings.minutesLabel(day.driftSec ~/ 60),
        color: LifeOSTokens.statusWarning,
      ),
      if (day.otherSec > 0)
        (
          label: strings.otherLabel,
          value: strings.minutesLabel(day.otherSec ~/ 60),
          color: LifeOsTheme.mutedText(theme.brightness),
        ),
    ];
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.priorityTitle, style: theme.textTheme.labelMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          for (final line in lines)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs / 2,
              ),
              child: Row(
                children: [
                  Container(
                    width: LifeOSTokens.spaceXs,
                    height: LifeOSTokens.spaceXs,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: line.color,
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: Text(
                      line.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs / 2),
                  LifeOsTabularText(
                    line.value,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: LifeOsTheme.secondaryText(theme.brightness),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          Wrap(
            spacing: LifeOSTokens.spaceSm,
            runSpacing: LifeOSTokens.spaceXs / 2,
            children: [
              LifeOsTabularText(
                strings.totalActualLabel(day.trackedSec ~/ 60),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: LifeOsTheme.mutedText(theme.brightness),
                ),
              ),
              LifeOsTabularText(
                strings.totalFocusedLabel(day.focusedSec ~/ 60),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: LifeOsTheme.mutedText(theme.brightness),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BriefingCard extends StatelessWidget {
  const _BriefingCard({
    required this.message,
    required this.generatedAt,
    required this.cached,
    required this.cards,
    required this.refreshing,
    required this.failed,
    required this.onRefresh,
  });

  final String? message;
  final DateTime? generatedAt;
  final bool cached;
  final List<WarRoomReviewCard> cards;
  final bool refreshing;
  final bool failed;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final trimmed = message?.trim();
    final hasMessage = trimmed != null && trimmed.isNotEmpty;
    final generated = generatedAt;
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.briefingLabel,
                  style: theme.textTheme.labelMedium,
                ),
              ),
              if (cached)
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: LifeOSTokens.spaceXs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: LifeOSTokens.pillarKnowledge.withValues(
                      alpha: LifeOSTokens.pillarTintAlpha,
                    ),
                    borderRadius: BorderRadius.circular(
                      LifeOSTokens.radiusSheet,
                    ),
                  ),
                  child: Text(
                    strings.briefingCached,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                ),
            ],
          ),
          if (generated != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            LifeOsTabularText(
              strings.generatedAt(
                '${strings.shortDate(generated.toLocal())} '
                '${strings.syncTime(generated)}',
              ),
              style: theme.textTheme.labelSmall?.copyWith(color: muted),
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (refreshing) ...[
            const LoadingShimmer(height: LifeOSTokens.spaceSm),
            const SizedBox(height: LifeOSTokens.spaceXs),
          ],
          if (hasMessage)
            Text(trimmed, style: theme.textTheme.bodySmall)
          else
            Text(
              strings.noBriefing,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          for (final card in cards) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            _InsightCard(card: card, strings: strings),
          ],
          if (failed) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.briefingRefreshFailed,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.brightness == Brightness.dark
                    ? LifeOSTokens.statusUrgent
                    : LifeOSTokens.textPrimaryLight,
              ),
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _QueueActionButton(
              key: const ValueKey('war_room_briefing_refresh'),
              label: strings.refreshBriefing,
              onPressed: refreshing ? null : onRefresh,
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkedNotesCard extends StatefulWidget {
  const _LinkedNotesCard({required this.notes, required this.onOpenLibrary});

  final List<WarRoomLinkedNote> notes;
  final VoidCallback onOpenLibrary;

  @override
  State<_LinkedNotesCard> createState() => _LinkedNotesCardState();
}

class _LinkedNotesCardState extends State<_LinkedNotesCard> {
  bool _expanded = false;

  static const _collapsedLimit = 6;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final notes = widget.notes;
    final visible = _expanded ? notes : notes.take(_collapsedLimit).toList();
    final hidden = notes.length - _collapsedLimit;
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.linkedNotesTitle, style: theme.textTheme.labelMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (notes.isEmpty)
            Text(
              strings.noLinkedNotes,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            )
          else
            for (final note in visible)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: LifeOSTokens.spaceXs,
                ),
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
                          Text(
                            note.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                          if (note.subtitle.isNotEmpty)
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    strings.linkedNoteType(note.subtitle),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: muted,
                                    ),
                                  ),
                                ),
                                if (note.at != null) ...[
                                  const SizedBox(
                                    width: LifeOSTokens.spaceXs / 2,
                                  ),
                                  LifeOsTabularText(
                                    strings.shortDate(note.at!),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: muted,
                                    ),
                                  ),
                                ],
                              ],
                            )
                          else if (note.at != null)
                            LifeOsTabularText(
                              strings.shortDate(note.at!),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          if (hidden > 0 && !_expanded)
            _QueueActionButton(
              label: strings.moreNotes(hidden),
              onPressed: () => setState(() => _expanded = true),
            ),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          _QueueActionButton(
            label: strings.openLibrary,
            onPressed: widget.onOpenLibrary,
          ),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.card, required this.strings});

  final WarRoomReviewCard card;
  final WarRoomStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final heading = strings.reviewCardKind(
      card.kind,
      fallbackTitle: card.title,
    );
    final backendTitle = card.title.trim();
    final showBackendTitle = backendTitle.isNotEmpty && backendTitle != heading;
    final body = card.body.trim();
    return Container(
      decoration: BoxDecoration(
        color: elevatedColor(context),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
        border: Border.all(color: borderColor(context)),
      ),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (showBackendTitle) ...[
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            Text(
              backendTitle,
              style: theme.textTheme.labelSmall?.copyWith(color: muted),
            ),
          ],
          if (body.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(body, style: theme.textTheme.bodySmall),
          ],
          for (final row in card.rows) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    row.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                const SizedBox(width: LifeOSTokens.spaceXs / 2),
                LifeOsTabularText(
                  row.value,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: secondary,
                  ),
                ),
              ],
            ),
            if (row.fraction != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              ClipRRect(
                borderRadius: BorderRadius.circular(
                  WarRoomLayout.metricBarHeight,
                ),
                child: Container(
                  height: WarRoomLayout.metricBarHeight,
                  color: borderColor(context),
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: row.fraction!.clamp(0.0, 1.0),
                    child: Container(color: LifeOSTokens.pillarHighlight),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ReviewStudioCard extends StatelessWidget {
  const _ReviewStudioCard({
    required this.review,
    required this.running,
    required this.failed,
    required this.deferred,
    required this.retryAfterSeconds,
    required this.quotaUsedPct,
    required this.onRunReview,
  });

  final WarRoomStrategyReview? review;
  final bool running;
  final bool failed;
  final bool deferred;
  final int? retryAfterSeconds;
  final int? quotaUsedPct;
  final VoidCallback onRunReview;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final review = this.review;
    final generated = review?.generatedAt;
    final parsedWeek = review == null
        ? null
        : DateTime.tryParse(review.weekStart);
    final weekLabel = review == null
        ? ''
        : parsedWeek != null
        ? strings.formatReviewWeek(parsedWeek)
        : strings.reviewWeek(review.weekStart);
    final quota = quotaUsedPct;
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.reviewStudioTitle, style: theme.textTheme.labelMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (running) ...[
            const LoadingShimmer(height: LifeOSTokens.spaceSm),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.runningReview,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ] else if (deferred) ...[
            Row(
              children: [
                const Icon(
                  Icons.schedule_outlined,
                  size: LifeOSTokens.spaceSm,
                  color: LifeOSTokens.pillarFinance,
                ),
                const SizedBox(width: LifeOSTokens.spaceXs / 2),
                Expanded(
                  child: Text(
                    strings.reviewDeferredTitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            Text(
              strings.reviewDeferredMessage(
                retryAfterSeconds: retryAfterSeconds,
              ),
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
            if (quota != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              Text(
                strings.quotaUsed(quota),
                style: theme.textTheme.labelSmall?.copyWith(color: muted),
              ),
            ],
            const SizedBox(height: LifeOSTokens.spaceXs),
            _QueueActionButton(
              key: const ValueKey('war_room_review_retry'),
              label: strings.retryReview,
              onPressed: onRunReview,
            ),
          ] else if (review != null) ...[
            Text(
              weekLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (generated != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              LifeOsTabularText(
                strings.generatedAt(
                  '${strings.shortDate(generated.toLocal())} '
                  '${strings.syncTime(generated)}',
                ),
                style: theme.textTheme.labelSmall?.copyWith(color: muted),
              ),
            ],
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(review.message, style: theme.textTheme.bodySmall),
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            Text(
              strings.reviewCards(review.cardCount),
              style: theme.textTheme.labelSmall?.copyWith(color: muted),
            ),
            for (final card in review.cards) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              _InsightCard(card: card, strings: strings),
            ],
          ] else
            Text(
              strings.noReview,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          if (failed) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.reviewFailed,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.brightness == Brightness.dark
                    ? LifeOSTokens.statusUrgent
                    : LifeOSTokens.textPrimaryLight,
              ),
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (!deferred)
            LifeOsTextButton(
              label: strings.runReview,
              onPressed: running ? null : onRunReview,
            ),
        ],
      ),
    );
  }
}

/// AI Supervisor Schedule Queue — 1-click approve / shift / dismiss of
/// proposed calendar events directly from the Right Inspector (TASK-502;
/// Doc 01 §6B-24-3, Doc 02 §2.4.14/16).
class _SupervisorQueueCard extends ConsumerWidget {
  const _SupervisorQueueCard({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = SupervisorStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final async = ref.watch(supervisorProposalsProvider);
    final notifier = ref.read(supervisorProposalsProvider.notifier);
    final populated = switch (async) {
      AsyncData(value: final SupervisorProposalsPopulated value) => value,
      _ => null,
    };
    final showRebalance =
        (populated != null && populated.rebalancePlan == null) ||
        switch (async) {
          AsyncData(value: SupervisorProposalsEmpty()) => true,
          _ => false,
        };

    final body = switch (async) {
      AsyncLoading() ||
      AsyncData(value: SupervisorProposalsLoading()) => const _QueueLoading(),
      AsyncError() => _QueueError(
        strings: strings,
        onRetry: () => unawaited(notifier.refresh()),
      ),
      AsyncData(value: SupervisorProposalsError()) => _QueueError(
        strings: strings,
        onRetry: () => unawaited(notifier.refresh()),
      ),
      AsyncData(value: SupervisorProposalsEmpty()) => Text(
        strings.queueEmpty,
        style: theme.textTheme.bodySmall?.copyWith(color: muted),
      ),
      AsyncData(value: final SupervisorProposalsPopulated value) => _QueueBody(
        populated: value,
        strings: strings,
        onOpenSettings: onOpenSettings,
      ),
    };

    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.event_available_outlined,
                size: LifeOSTokens.spaceSm,
                color: LifeOSTokens.pillarHighlight,
              ),
              const SizedBox(width: LifeOSTokens.spaceXs / 2),
              Expanded(
                child: Text(
                  strings.queueTitle,
                  style: theme.textTheme.labelMedium,
                ),
              ),
              if (populated != null && populated.proposals.isNotEmpty)
                LifeOsTabularText(
                  '${populated.proposals.length}',
                  style: theme.textTheme.labelSmall?.copyWith(color: muted),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          body,
          if (showRebalance) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            if (populated?.rebalanceRunning ?? false)
              const LoadingShimmer(height: LifeOSTokens.spaceTouchTarget)
            else
              LifeOsButton(
                label: strings.rebalanceQuick,
                onPressed:
                    populated?.actionInFlight != null ||
                        (populated?.rebalanceRunning ?? false)
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        unawaited(notifier.rebalance());
                      },
              ),
            if (populated?.rebalanceFailed ?? false)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: LifeOSTokens.spaceXs / 2,
                ),
                child: Text(
                  strings.rebalanceFailed,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _QueueBody extends ConsumerWidget {
  const _QueueBody({
    required this.populated,
    required this.strings,
    required this.onOpenSettings,
  });

  final SupervisorProposalsPopulated populated;
  final SupervisorStrings strings;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final urgentColor = theme.brightness == Brightness.dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;
    final notifier = ref.read(supervisorProposalsProvider.notifier);
    final plan = populated.rebalancePlan;
    final busy = populated.actionInFlight != null || populated.rebalanceRunning;
    final inFlight = populated.actionInFlight;

    final progress = inFlight == null
        ? null
        : Semantics(
            liveRegion: true,
            label: strings.actionInFlight,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: LifeOSTokens.spaceSm,
                    height: LifeOSTokens.spaceSm,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: Text(
                      strings.actionInFlight,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );

    if (plan != null) {
      final reason = plan.reason?.trim();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (populated.offline) ...[
            OfflineBanner(message: strings.offlineBanner),
            const SizedBox(height: LifeOSTokens.spaceXs),
          ],
          if (progress != null) progress,
          Text(strings.rebalancePlanTitle, style: theme.textTheme.labelMedium),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          if (!plan.triggered || plan.shifts.isEmpty)
            Text(
              strings.rebalanceNone,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            )
          else ...[
            Text(
              reason == null || reason.isEmpty
                  ? strings.rebalanceTriggeredDefault
                  : reason,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            for (final shift in plan.shifts)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: LifeOSTokens.spaceXs / 2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shift.proposal.title,
                      style: theme.textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    LifeOsTabularText(
                      strings.slotLabel(
                        shift.proposal.proposedStart,
                        shift.proposal.proposedEnd,
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                    _QueueActionButton(
                      label: strings.approve,
                      onPressed: busy
                          ? null
                          : () {
                              HapticFeedback.lightImpact();
                              unawaited(notifier.approve(shift.proposal.id));
                            },
                    ),
                  ],
                ),
              ),
          ],
          if (populated.actionFailed) ...[
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            Text(
              strings.actionFailed,
              style: theme.textTheme.bodySmall?.copyWith(
                color: urgentColor,
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            Text(
              strings.changeReverted,
              style: theme.textTheme.labelSmall?.copyWith(color: secondary),
            ),
          ],
          if (populated.proposals.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            _QueueActionButton(
              label: strings.backToProposals,
              onPressed: notifier.closeRebalancePlan,
            ),
          ],
        ],
      );
    }

    if (populated.proposals.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (populated.offline) ...[
            OfflineBanner(message: strings.offlineBanner),
            const SizedBox(height: LifeOSTokens.spaceXs),
          ],
          if (progress != null) progress,
          Text(
            strings.queueEmpty,
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (populated.offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        if (progress != null) progress,
        if (populated.actionFailed) ...[
          Text(
            strings.actionFailed,
            style: theme.textTheme.bodySmall?.copyWith(color: urgentColor),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          Text(
            strings.changeReverted,
            style: theme.textTheme.labelSmall?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        for (final proposal in populated.proposals)
          _SupervisorQueueRow(
            key: ValueKey('supervisor-queue-${proposal.id}'),
            proposal: proposal,
            strings: strings,
            busy: busy,
            onOpenSettings: onOpenSettings,
            onApprove: () {
              HapticFeedback.lightImpact();
              unawaited(notifier.approve(proposal.id));
            },
            onShift: () {
              HapticFeedback.selectionClick();
              unawaited(notifier.shift(proposal.id));
            },
            onDismiss: () {
              HapticFeedback.selectionClick();
              unawaited(notifier.dismiss(proposal.id));
            },
          ),
      ],
    );
  }
}

class _SupervisorQueueRow extends StatefulWidget {
  const _SupervisorQueueRow({
    required this.proposal,
    required this.strings,
    required this.busy,
    required this.onOpenSettings,
    required this.onApprove,
    required this.onShift,
    required this.onDismiss,
    super.key,
  });

  final SupervisorProposalView proposal;
  final SupervisorStrings strings;
  final bool busy;
  final VoidCallback onOpenSettings;
  final VoidCallback onApprove;
  final VoidCallback onShift;
  final VoidCallback onDismiss;

  @override
  State<_SupervisorQueueRow> createState() => _SupervisorQueueRowState();
}

class _SupervisorQueueRowState extends State<_SupervisorQueueRow> {
  bool _hovered = false;

  Future<void> _openContextMenu(BuildContext context, Offset position) async {
    if (widget.busy) return;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        position & Size.zero,
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem<String>(
          value: 'approve',
          child: Text(widget.strings.approve),
        ),
        PopupMenuItem<String>(
          value: 'shift',
          child: Text(widget.strings.shiftShort),
        ),
        PopupMenuItem<String>(
          value: 'dismiss',
          child: Text(widget.strings.dismiss),
        ),
      ],
    );
    switch (selected) {
      case 'approve':
        widget.onApprove();
      case 'shift':
        widget.onShift();
      case 'dismiss':
        widget.onDismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final proposal = widget.proposal;
    final conflict = proposal.conflict;
    final alternatives = proposal.alternativeSlots;
    final conflictKind = conflict?.kind?.toLowerCase() ?? '';
    final needsCalendar =
        conflictKind.contains('no_calendar') ||
        conflictKind.contains('not_connected') ||
        conflictKind.contains('read_only');
    final conflictLabel = needsCalendar
        ? widget.strings.noCalendarNotice
        : widget.strings.conflictNotice;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onSecondaryTapDown: (details) =>
            _openContextMenu(context, details.globalPosition),
        child: AnimatedContainer(
          duration: LifeOSTokens.motionStandard,
          curve: Curves.easeOutCubic,
          margin: const EdgeInsetsDirectional.only(
            bottom: LifeOSTokens.spaceXs,
          ),
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
          decoration: BoxDecoration(
            color: _hovered
                ? elevatedColor(context)
                : elevatedColor(context).withValues(alpha: 0),
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                proposal.title,
                style: theme.textTheme.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              LifeOsTabularText(
                widget.strings.slotLabel(
                  proposal.proposedStart,
                  proposal.proposedEnd,
                ),
                style: theme.textTheme.labelSmall?.copyWith(color: secondary),
              ),
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              Text(
                widget.strings.rationaleCopy(
                  rationale: proposal.rationale,
                  cognitiveProfile: proposal.cognitiveProfile,
                ),
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (conflict != null) ...[
                const SizedBox(height: LifeOSTokens.spaceXs / 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 14,
                      color: LifeOSTokens.statusWarning,
                    ),
                    const SizedBox(width: LifeOSTokens.spaceXs / 2),
                    Expanded(
                      child: Text(
                        conflictLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: secondary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (needsCalendar) ...[
                  const SizedBox(height: LifeOSTokens.spaceXs / 2),
                  _QueueActionButton(
                    label: widget.strings.connectCalendar,
                    onPressed: widget.onOpenSettings,
                  ),
                ],
              ],
              if (alternatives.isNotEmpty) ...[
                const SizedBox(height: LifeOSTokens.spaceXs / 2),
                Text(
                  widget.strings.alternativeSlots,
                  style: theme.textTheme.labelSmall?.copyWith(color: muted),
                ),
                const SizedBox(height: LifeOSTokens.spaceXs / 2),
                Wrap(
                  spacing: LifeOSTokens.spaceXs / 2,
                  runSpacing: LifeOSTokens.spaceXs / 2,
                  children: [
                    for (final alternative in alternatives)
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: LifeOSTokens.spaceXs,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: borderColor(context)),
                          borderRadius: BorderRadius.circular(
                            LifeOSTokens.radiusSheet,
                          ),
                        ),
                        child: LifeOsTabularText(
                          widget.strings.slotLabel(
                            alternative.start,
                            alternative.end,
                          ),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: secondary,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              Wrap(
                spacing: LifeOSTokens.spaceXs / 2,
                runSpacing: LifeOSTokens.spaceXs / 2,
                children: [
                  _QueueActionButton(
                    label: widget.strings.approve,
                    onPressed: widget.busy ? null : widget.onApprove,
                  ),
                  _QueueActionButton(
                    label: widget.strings.shiftShort,
                    onPressed: widget.busy ? null : widget.onShift,
                  ),
                  _QueueActionButton(
                    label: widget.strings.dismiss,
                    onPressed: widget.busy ? null : widget.onDismiss,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact quiet action for the 320px inspector queue rows.
///
/// `LifeOsTextButton` stretches to the full row width; the inspector row
/// needs three side-by-side 48dp targets that survive Arabic RTL at 1.3×
/// text, so this keeps the same quiet `TextButton` styling with token-only
/// metrics (Doc 01 §8-7, §8-12).
class _QueueActionButton extends StatelessWidget {
  const _QueueActionButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        minimumSize: const Size(
          LifeOSTokens.spaceTouchTarget,
          LifeOSTokens.spaceTouchTarget,
        ),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
        ),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

class _QueueLoading extends StatelessWidget {
  const _QueueLoading();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LoadingShimmer(height: LifeOSTokens.spaceSm),
        SizedBox(height: LifeOSTokens.spaceXs),
        LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
      ],
    );
  }
}

class _QueueError extends StatelessWidget {
  const _QueueError({required this.strings, required this.onRetry});

  final SupervisorStrings strings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.errorMessage,
          style: theme.textTheme.bodySmall?.copyWith(
            color: LifeOsTheme.mutedText(theme.brightness),
          ),
        ),
        _QueueActionButton(label: strings.retry, onPressed: onRetry),
      ],
    );
  }
}
