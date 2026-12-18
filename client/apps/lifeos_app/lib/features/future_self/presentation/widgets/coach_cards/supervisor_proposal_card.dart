/// Supervisor schedule proposal inline card — the Phase 5 interactive slot
/// (TASK-404 wired the slot; TASK-502 makes it act; Doc 07 §6.4-48,
/// Doc 02 §2.4.14).
///
/// The coach card wire payload carries no proposal id, so the card binds to
/// the shared Supervisor queue by exact pending-title match
/// ([bindSupervisorProposal]). Exactly one match → the card renders the slot
/// and the three approval-gated actions `[Approve & Add to Calendar]`,
/// `[Shift Time]`, `[Dismiss]`; zero or ambiguous matches → the calm phase
/// note plus a quiet `Review in Today` row that opens the triage sheet.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/domain/supervisor_models.dart';
import 'package:lifeos_app/features/today/l10n/supervisor_strings.dart';
import 'package:lifeos_app/features/today/presentation/widgets/supervisor_triage_sheet.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the schedule proposal card and wires its approval-gated actions.
class SupervisorProposalCard extends ConsumerWidget {
  /// Creates the card.
  const SupervisorProposalCard({required this.card, super.key});

  /// Card payload.
  final SupervisorProposalCardView card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = FutureSelfStrings.of(context);
    final supervisorStrings = SupervisorStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final urgentColor = theme.brightness == Brightness.dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;

    final async = ref.watch(supervisorProposalsProvider);
    final populated = switch (async) {
      AsyncData(value: final SupervisorProposalsPopulated value) => value,
      _ => null,
    };
    final pending = populated?.proposals ?? const <SupervisorProposalView>[];
    final boundId = bindSupervisorProposal(pending, card.title);
    SupervisorProposalView? bound;
    if (boundId != null) {
      for (final proposal in pending) {
        if (proposal.id == boundId) {
          bound = proposal;
          break;
        }
      }
    }
    final title = card.title.trim().isEmpty
        ? strings.supervisorProposalTitle
        : card.title;

    if (bound == null || populated == null) {
      return LifeOsSurface(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleSmall),
            if (card.summary.trim().isNotEmpty) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(card.summary, style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.supervisorPhaseNote,
              style: theme.textTheme.labelSmall?.copyWith(color: secondary),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            LifeOsTextButton(
              label: supervisorStrings.reviewInToday,
              onPressed: () => unawaited(showSupervisorTriageSheet(context)),
            ),
          ],
        ),
      );
    }

    final proposal = bound;
    final notifier = ref.read(supervisorProposalsProvider.notifier);
    final busy = populated.actionInFlight != null || populated.rebalanceRunning;
    final rationale = (proposal.rationale?.trim().isNotEmpty ?? false)
        ? proposal.rationale
        : (card.summary.trim().isNotEmpty ? card.summary : null);
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall),
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTabularText(
            supervisorStrings.slotLabel(
              proposal.proposedStart,
              proposal.proposedEnd,
            ),
            style: theme.textTheme.labelLarge?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            supervisorStrings.rationaleCopy(
              rationale: rationale,
              cognitiveProfile: proposal.cognitiveProfile,
            ),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.supervisorPhaseNote,
            style: theme.textTheme.labelSmall?.copyWith(color: secondary),
          ),
          if (populated.actionFailed) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              supervisorStrings.actionFailed,
              style: theme.textTheme.bodySmall?.copyWith(color: urgentColor),
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceSm),
          LifeOsButton(
            label: supervisorStrings.approveAndAdd,
            onPressed: busy
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    unawaited(notifier.approve(proposal.id));
                  },
          ),
          LifeOsTextButton(
            label: supervisorStrings.shiftTime,
            onPressed: busy
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    unawaited(notifier.shift(proposal.id));
                  },
          ),
          LifeOsTextButton(
            label: supervisorStrings.dismiss,
            onPressed: busy
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    unawaited(notifier.dismiss(proposal.id));
                  },
          ),
        ],
      ),
    );
  }
}
