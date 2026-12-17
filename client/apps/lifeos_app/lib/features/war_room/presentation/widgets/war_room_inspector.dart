/// 320px Strategy War Room right inspector (TASK-405, Doc 01 §6B-24-3).
///
/// System 2 Context Assistant: priority breakdown, latest briefing, linked
/// books/notes and the Weekly Strategy Review Studio. All five mandatory
/// faces are explicit; every value comes from `LifeOSTokens` (Doc 01 §8).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    return LifeOsCard(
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
    return LifeOsCard(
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
    return LifeOsCard(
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
    return LifeOsCard(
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
