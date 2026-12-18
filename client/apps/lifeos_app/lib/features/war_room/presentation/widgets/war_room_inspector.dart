/// 320px Strategy War Room right inspector (TASK-405, Doc 01 §6B-24-3).
///
/// System 2 Context Assistant: priority breakdown, latest briefing, linked
/// books/notes and the Weekly Strategy Review Studio. All five mandatory
/// faces are explicit; every value comes from `LifeOSTokens` (Doc 01 §8).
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
    super.key,
  });

  /// The controller state.
  final AsyncValue<WarRoomState> async;

  /// Retry handler for the Error face.
  final VoidCallback onRetry;

  /// Runs the Manual Weekly Strategy Review.
  final VoidCallback onRunReview;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final content = switch (async) {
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
        message: strings.noReview,
        actionLabel: strings.retry,
        onAction: onRetry,
        primary: false,
      ),
      AsyncData(value: final WarRoomPopulated populated) => _PopulatedInspector(
        data: populated,
        onRunReview: onRunReview,
      ),
    };
    return Container(
      width: WarRoomLayout.inspectorWidth,
      decoration: BoxDecoration(
        color: surfaceColor(context),
        border: BorderDirectional(
          start: BorderSide(color: borderColor(context)),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: content,
      ),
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
  });

  final WarRoomPopulated data;
  final VoidCallback onRunReview;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (data.offline) ...[
          OfflineBanner(message: strings.offlineBanner),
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
                style: theme.textTheme.titleSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _PriorityBreakdown(day: data.day),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _BriefingCard(message: data.inspector.briefingMessage),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _LinkedNotesCard(notes: data.inspector.linkedNotes),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const _SupervisorQueueCard(),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _ReviewStudioCard(
          review: data.inspector.latestReview,
          running: data.reviewRunning,
          failed: data.reviewFailed,
          onRunReview: onRunReview,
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
    final lines = [
      (
        strings.deepWorkLabel,
        strings.minutesLabel(day.deepWorkSec ~/ 60),
        LifeOSTokens.pillarHighlight,
      ),
      (
        strings.workMaintenanceLabel,
        strings.minutesLabel(day.workMaintenanceSec ~/ 60),
        LifeOSTokens.pillarKnowledge,
      ),
      (
        strings.driftLabel,
        strings.minutesLabel(day.driftSec ~/ 60),
        LifeOSTokens.statusWarning,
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
                      color: line.$3,
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: Text(
                      line.$1,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  LifeOsTabularText(
                    line.$2,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: LifeOsTheme.secondaryText(theme.brightness),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BriefingCard extends StatelessWidget {
  const _BriefingCard({required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.briefingLabel, style: theme.textTheme.labelMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            message ?? strings.noBriefing,
            style: theme.textTheme.bodySmall?.copyWith(
              color: message == null
                  ? LifeOsTheme.mutedText(theme.brightness)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkedNotesCard extends StatelessWidget {
  const _LinkedNotesCard({required this.notes});

  final List<WarRoomLinkedNote> notes;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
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
            for (final note in notes.take(6))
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
                            Text(
                              note.subtitle,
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
    required this.onRunReview,
  });

  final WarRoomStrategyReview? review;
  final bool running;
  final bool failed;
  final VoidCallback onRunReview;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.reviewStudioTitle, style: theme.textTheme.labelMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (running) ...[
            const LoadingShimmer(height: 16),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.runningReview,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ] else if (review != null) ...[
            Text(
              strings.reviewWeek(review!.weekStart),
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            Text(review!.message, style: theme.textTheme.bodySmall),
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            Text(
              strings.reviewCards(review!.cardCount),
              style: theme.textTheme.labelSmall?.copyWith(color: muted),
            ),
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
  const _SupervisorQueueCard();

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
  const _QueueBody({required this.populated, required this.strings});

  final SupervisorProposalsPopulated populated;
  final SupervisorStrings strings;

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

    if (plan != null) {
      final reason = plan.reason?.trim();
      final busy =
          populated.actionInFlight != null || populated.rebalanceRunning;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (populated.offline) ...[
            OfflineBanner(message: strings.offlineBanner),
            const SizedBox(height: LifeOSTokens.spaceXs),
          ],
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
      return Text(
        strings.queueEmpty,
        style: theme.textTheme.bodySmall?.copyWith(color: muted),
      );
    }

    final busy = populated.actionInFlight != null || populated.rebalanceRunning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (populated.offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        if (populated.actionFailed) ...[
          Text(
            strings.actionFailed,
            style: theme.textTheme.bodySmall?.copyWith(color: urgentColor),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        for (final proposal in populated.proposals)
          _SupervisorQueueRow(
            key: ValueKey('supervisor-queue-${proposal.id}'),
            proposal: proposal,
            strings: strings,
            busy: busy,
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
    required this.onApprove,
    required this.onShift,
    required this.onDismiss,
    super.key,
  });

  final SupervisorProposalView proposal;
  final SupervisorStrings strings;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onShift;
  final VoidCallback onDismiss;

  @override
  State<_SupervisorQueueRow> createState() => _SupervisorQueueRowState();
}

class _SupervisorQueueRowState extends State<_SupervisorQueueRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final proposal = widget.proposal;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: LifeOSTokens.motionStandard,
        curve: Curves.easeOutCubic,
        margin: const EdgeInsetsDirectional.only(bottom: LifeOSTokens.spaceXs),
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
  const _QueueActionButton({required this.label, required this.onPressed});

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
