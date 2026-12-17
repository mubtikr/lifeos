/// Swipeable Supervisor Schedule Proposal & Day Rebalance bottom sheet
/// (TASK-502; Doc 01 §5-17.3, Doc 02 §2.4.14/16).
///
/// Opens through [showSupervisorTriageSheet] from the Today Home collapsible
/// triage banner. Follows the Finance Triage Sheet pattern: one card at a
/// time with a swipeable stack, so the viewport shows exactly one Dawn Gold
/// CTA (Doc 01 §8-13.2), and all five mandatory states render inside the
/// sheet (Doc 01 §8-9).
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/domain/supervisor_models.dart';
import 'package:lifeos_app/features/today/l10n/supervisor_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Supervisor proposal / rebalance sheet as a calm modal sheet.
Future<void> showSupervisorTriageSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const SupervisorTriageSheet(),
    );

/// The Supervisor triage sheet body.
class SupervisorTriageSheet extends ConsumerWidget {
  /// Creates the sheet.
  const SupervisorTriageSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = SupervisorStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final surface = dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final async = ref.watch(supervisorProposalsProvider);
    final notifier = ref.read(supervisorProposalsProvider.notifier);

    final populated = switch (async) {
      AsyncData(value: final SupervisorProposalsPopulated value) => value,
      _ => null,
    };
    final showPosition =
        populated != null &&
        populated.rebalancePlan == null &&
        populated.proposals.isNotEmpty;

    final content = switch (async) {
      AsyncLoading<SupervisorProposalsState>() ||
      AsyncData(value: SupervisorProposalsLoading()) => _SheetLoading(
        strings: strings,
      ),
      AsyncError<SupervisorProposalsState>() => _SheetError(
        strings: strings,
        onRetry: () => unawaited(notifier.refresh()),
      ),
      AsyncData(value: SupervisorProposalsError()) => _SheetError(
        strings: strings,
        onRetry: () => unawaited(notifier.refresh()),
      ),
      AsyncData(value: SupervisorProposalsEmpty()) => _SheetEmpty(
        strings: strings,
        onRebalance: () => unawaited(notifier.rebalance()),
      ),
      AsyncData(value: final SupervisorProposalsPopulated value) => _SheetBody(
        populated: value,
        strings: strings,
      ),
    };

    // The empty state owns the sole rebalance CTA once the queue drains.
    final showRebalanceButton =
        populated != null &&
        populated.rebalancePlan == null &&
        populated.proposals.isNotEmpty;

    return Material(
      color: surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadiusDirectional.vertical(
        top: Radius.circular(LifeOSTokens.radiusSheet),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.92,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              LifeOSTokens.spaceSm,
              LifeOSTokens.spaceXs,
              LifeOSTokens.spaceSm,
              LifeOSTokens.spaceMd,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: LifeOSTokens.spaceXl,
                    height: LifeOSTokens.spaceXs / 2,
                    decoration: BoxDecoration(
                      color: border,
                      borderRadius: BorderRadius.circular(
                        LifeOSTokens.radiusSheet,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.sheetTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (showPosition)
                      LifeOsTabularText(
                        strings.proposalPosition(
                          1,
                          populated.proposals.length,
                        ),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: LifeOsTheme.secondaryText(theme.brightness),
                        ),
                      ),
                  ],
                ),
                if (showRebalanceButton) ...[
                  const SizedBox(height: LifeOSTokens.spaceXs),
                  if (populated.rebalanceRunning)
                    const Padding(
                      padding: EdgeInsetsDirectional.symmetric(
                        vertical: LifeOSTokens.spaceXs,
                      ),
                      child: LoadingShimmer(height: LifeOSTokens.spaceMd),
                    )
                  else
                    LifeOsTextButton(
                      label: strings.rebalanceQuick,
                      onPressed: populated.actionInFlight != null
                          ? null
                          : () => unawaited(notifier.rebalance()),
                    ),
                  if (populated.rebalanceFailed)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: LifeOSTokens.spaceXs / 2,
                      ),
                      child: Text(
                        strings.rebalanceFailed,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: LifeOsTheme.mutedText(theme.brightness),
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: LifeOSTokens.spaceXs),
                content,
                const SizedBox(height: LifeOSTokens.spaceXs),
                LifeOsTextButton(
                  label: strings.close,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetBody extends ConsumerWidget {
  const _SheetBody({required this.populated, required this.strings});

  final SupervisorProposalsPopulated populated;
  final SupervisorStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (populated.rebalancePlan != null) {
      return _RebalancePlanView(populated: populated, strings: strings);
    }
    if (populated.proposals.isEmpty) {
      return _SheetEmpty(
        strings: strings,
        onRebalance: () => unawaited(
          ref.read(supervisorProposalsProvider.notifier).rebalance(),
        ),
      );
    }
    return _ProposalStack(populated: populated, strings: strings);
  }
}

class _ProposalStack extends ConsumerWidget {
  const _ProposalStack({required this.populated, required this.strings});

  final SupervisorProposalsPopulated populated;
  final SupervisorStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notifier = ref.read(supervisorProposalsProvider.notifier);
    final proposal = populated.proposals.first;
    final busy = populated.actionInFlight != null || populated.rebalanceRunning;
    final urgentColor = theme.brightness == Brightness.dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (populated.offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        if (populated.actionFailed) ...[
          Text(
            strings.actionFailed,
            style: theme.textTheme.bodySmall?.copyWith(color: urgentColor),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        Dismissible(
          key: ValueKey('supervisor-dismiss-${proposal.id}'),
          direction: busy
              ? DismissDirection.none
              : DismissDirection.horizontal,
          confirmDismiss: (_) async => !busy,
          onDismissed: (_) {
            HapticFeedback.lightImpact();
            unawaited(notifier.dismiss(proposal.id));
          },
          background: Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceXs,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(strings.dismiss, style: theme.textTheme.labelLarge),
            ),
          ),
          child: _ProposalCard(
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
        ),
      ],
    );
  }
}

class _ProposalCard extends StatelessWidget {
  const _ProposalCard({
    required this.proposal,
    required this.strings,
    required this.busy,
    required this.onApprove,
    required this.onShift,
    required this.onDismiss,
  });

  final SupervisorProposalView proposal;
  final SupervisorStrings strings;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onShift;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return LifeOsCard(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(proposal.title, style: theme.textTheme.titleSmall),
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTabularText(
            strings.slotLabel(proposal.proposedStart, proposal.proposedEnd),
            style: theme.textTheme.labelLarge?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.rationaleCopy(
              rationale: proposal.rationale,
              cognitiveProfile: proposal.cognitiveProfile,
            ),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          // The visible card owns the viewport's single Dawn Gold CTA.
          LifeOsButton(
            label: strings.approveAndAdd,
            onPressed: busy ? null : onApprove,
          ),
          LifeOsTextButton(
            label: strings.shiftTime,
            onPressed: busy ? null : onShift,
          ),
          LifeOsTextButton(
            label: strings.dismiss,
            onPressed: busy ? null : onDismiss,
          ),
        ],
      ),
    );
  }
}

class _RebalancePlanView extends ConsumerWidget {
  const _RebalancePlanView({required this.populated, required this.strings});

  final SupervisorProposalsPopulated populated;
  final SupervisorStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final urgentColor = theme.brightness == Brightness.dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;
    final notifier = ref.read(supervisorProposalsProvider.notifier);
    final plan = populated.rebalancePlan!;
    final busy = populated.actionInFlight != null || populated.rebalanceRunning;
    final reason = plan.reason?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (populated.offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        Text(strings.rebalancePlanTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: LifeOSTokens.spaceXs),
        if (!plan.triggered || plan.shifts.isEmpty)
          Text(
            strings.rebalanceNone,
            style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
          )
        else ...[
          Text(
            reason == null || reason.isEmpty
                ? strings.rebalanceTriggeredDefault
                : reason,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.rebalanceShiftHint,
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          for (final shift in plan.shifts)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: _PlanShiftRow(
                shift: shift,
                strings: strings,
                busy: busy,
                onApprove: () {
                  HapticFeedback.lightImpact();
                  unawaited(notifier.approve(shift.proposal.id));
                },
              ),
            ),
        ],
        if (populated.actionFailed) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.actionFailed,
            style: theme.textTheme.bodySmall?.copyWith(color: urgentColor),
          ),
        ],
        if (populated.proposals.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LifeOsTextButton(
              label: strings.backToProposals,
              onPressed: notifier.closeRebalancePlan,
            ),
          ),
        ],
      ],
    );
  }
}

class _PlanShiftRow extends StatelessWidget {
  const _PlanShiftRow({
    required this.shift,
    required this.strings,
    required this.busy,
    required this.onApprove,
  });

  final RebalanceShiftView shift;
  final SupervisorStrings strings;
  final bool busy;
  final VoidCallback onApprove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return LifeOsCard(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(shift.proposal.title, style: theme.textTheme.bodyMedium),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          LifeOsTabularText(
            strings.slotLabel(
              shift.proposal.proposedStart,
              shift.proposal.proposedEnd,
            ),
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LifeOsTextButton(
              label: strings.approve,
              onPressed: busy ? null : onApprove,
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetLoading extends StatelessWidget {
  const _SheetLoading({required this.strings});

  final SupervisorStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.loadingCaption,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: 160),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: 96),
      ],
    );
  }
}

class _SheetEmpty extends StatelessWidget {
  const _SheetEmpty({required this.strings, required this.onRebalance});

  final SupervisorStrings strings;
  final VoidCallback onRebalance;

  @override
  Widget build(BuildContext context) {
    return EmptyStateView(
      title: strings.emptyTitle,
      message: strings.emptyMessage,
      actionLabel: strings.rebalanceCta,
      onAction: onRebalance,
    );
  }
}

class _SheetError extends StatelessWidget {
  const _SheetError({required this.strings, required this.onRetry});

  final SupervisorStrings strings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ErrorStateView(
      title: strings.errorTitle,
      message: strings.errorMessage,
      retryLabel: strings.retry,
      onRetry: onRetry,
    );
  }
}
