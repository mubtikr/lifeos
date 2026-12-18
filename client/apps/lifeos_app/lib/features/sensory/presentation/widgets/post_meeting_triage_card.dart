/// Post-Meeting Promises Triage Card (TASK-505B; Doc 02 §6.3).
///
/// Splits detected meeting promises into "Owed by Me" and "Waiting For" with
/// 1-tap Approve → ClickUp task + AI Calendar suggestion.
library;

import 'dart:async';

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_app/features/sensory/application/sensory_controller.dart';
import 'package:lifeos_app/features/sensory/l10n/sensory_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Presentational triage card with both promise buckets and 1-tap approval.
class PostMeetingTriageCard extends StatelessWidget {
  /// Creates the triage card.
  const PostMeetingTriageCard({
    required this.owedByMe,
    required this.waitingFor,
    required this.busyIds,
    required this.onApprove,
    super.key,
  });

  /// Pending proposals owed by the user.
  final List<SensoryProposalDto> owedByMe;

  /// Pending proposals waiting on someone else.
  final List<SensoryProposalDto> waitingFor;

  /// Proposal ids with an in-flight approval.
  final Set<String> busyIds;

  /// Approves one proposal.
  final ValueChanged<SensoryProposalDto> onApprove;

  @override
  Widget build(BuildContext context) {
    final strings = SensoryStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final dark = theme.brightness == Brightness.dark;
    final accent = dark
        ? LifeOSTokens.pillarInkHighlightDark
        : LifeOSTokens.pillarInkHighlightLight;
    final empty = owedByMe.isEmpty && waitingFor.isEmpty;
    return LifeOsSurface(
      key: const ValueKey<String>('post-meeting-triage'),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: LifeOSTokens.spaceLg,
                height: LifeOSTokens.spaceLg,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: LifeOSTokens.pillarTintAlpha),
                  borderRadius: BorderRadius.circular(
                    LifeOSTokens.radiusControl,
                  ),
                ),
                child: Icon(Icons.handshake_outlined, size: 20, color: accent),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.triageTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: LifeOSTokens.space2xs),
                    Text(
                      strings.triageSubtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          if (empty)
            _TriageEmpty(strings: strings)
          else ...[
            if (owedByMe.isNotEmpty)
              _TriageBucket(
                label: strings.owedByMe,
                countLabel: strings.promiseCount(owedByMe.length),
                proposals: owedByMe,
                strings: strings,
                busyIds: busyIds,
                onApprove: onApprove,
              ),
            if (owedByMe.isNotEmpty && waitingFor.isNotEmpty)
              const SizedBox(height: LifeOSTokens.spaceSm),
            if (waitingFor.isNotEmpty)
              _TriageBucket(
                label: strings.waitingFor,
                countLabel: strings.promiseCount(waitingFor.length),
                proposals: waitingFor,
                strings: strings,
                busyIds: busyIds,
                onApprove: onApprove,
              ),
          ],
        ],
      ),
    );
  }
}

class _TriageEmpty extends StatelessWidget {
  const _TriageEmpty({required this.strings});

  final SensoryStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final sunken = dark
        ? LifeOSTokens.surfacesSunkenDark
        : LifeOSTokens.surfacesSunkenLight;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Container(
      key: const ValueKey<String>('sensory-triage-empty'),
      width: double.infinity,
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      decoration: BoxDecoration(
        color: sunken,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusDense),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.inbox_outlined,
                size: 18,
                color: secondary,
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: Text(
                  strings.triageEmptyTitle,
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.space2xs),
          Text(
            strings.triageEmptyMessage,
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          ),
        ],
      ),
    );
  }
}

class _TriageBucket extends StatelessWidget {
  const _TriageBucket({
    required this.label,
    required this.countLabel,
    required this.proposals,
    required this.strings,
    required this.busyIds,
    required this.onApprove,
  });

  final String label;
  final String countLabel;
  final List<SensoryProposalDto> proposals;
  final SensoryStrings strings;
  final Set<String> busyIds;
  final ValueChanged<SensoryProposalDto> onApprove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: theme.textTheme.titleSmall),
            ),
            Text(
              countLabel,
              style: theme.textTheme.labelSmall?.copyWith(color: secondary),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        for (var index = 0; index < proposals.length; index++) ...[
          if (index > 0) const SizedBox(height: LifeOSTokens.spaceXs),
          _ProposalRow(
            proposal: proposals[index],
            strings: strings,
            busy: busyIds.contains(proposals[index].id),
            onApprove: () => onApprove(proposals[index]),
          ),
        ],
      ],
    );
  }
}

class _ProposalRow extends StatelessWidget {
  const _ProposalRow({
    required this.proposal,
    required this.strings,
    required this.busy,
    required this.onApprove,
  });

  final SensoryProposalDto proposal;
  final SensoryStrings strings;
  final bool busy;
  final VoidCallback onApprove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final sunken = dark
        ? LifeOSTokens.surfacesSunkenDark
        : LifeOSTokens.surfacesSunkenLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final person = proposal.personName?.trim();
    final approved = proposal.status == 'approved';
    return Container(
      key: ValueKey<String>('sensory-proposal-${proposal.id}'),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      decoration: BoxDecoration(
        color: sunken,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusDense),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            proposal.title,
            style: theme.textTheme.titleSmall,
          ),
          if (person != null && person.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.space2xs),
            Row(
              children: [
                Icon(Icons.person_outline_rounded, size: 14, color: secondary),
                const SizedBox(width: LifeOSTokens.space2xs),
                Expanded(
                  child: Text(
                    person,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: secondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (approved)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: LifeOsTag(
                label: strings.approvedTag,
                tone: LifeOsTagTone.positive,
                icon: Icons.check_circle_outline_rounded,
              ),
            )
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: LifeOsSecondaryButton(
                key: ValueKey<String>(
                  'sensory-triage-approve-${proposal.id}',
                ),
                label: strings.approveAction,
                leadingIcon: Icons.check_rounded,
                expanded: false,
                isLoading: busy,
                onPressed: busy ? null : onApprove,
              ),
            ),
        ],
      ),
    );
  }
}

/// Provider-connected triage section embedded in Connectors and tested for
/// loading, empty, populated, offline and error states.
class PostMeetingTriageSection extends ConsumerStatefulWidget {
  /// Creates the triage section.
  const PostMeetingTriageSection({this.showOfflineBanner = true, super.key});

  /// Whether to render the offline/cached banner above the card.
  final bool showOfflineBanner;

  @override
  ConsumerState<PostMeetingTriageSection> createState() =>
      _PostMeetingTriageSectionState();
}

class _PostMeetingTriageSectionState
    extends ConsumerState<PostMeetingTriageSection> {
  final Set<String> _busy = {};

  Future<void> _approve(SensoryProposalDto proposal) async {
    if (_busy.contains(proposal.id)) return;
    final strings = SensoryStrings.of(context);
    setState(() => _busy.add(proposal.id));
    try {
      await ref
          .read(sensoryControllerProvider.notifier)
          .approveProposal(proposal.id);
      if (!mounted) return;
      showFinanceSnack(context, strings.approvedSnack);
    } on Object {
      if (!mounted) return;
      showFinanceSnack(context, strings.actionFailed);
    } finally {
      if (mounted) setState(() => _busy.remove(proposal.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = SensoryStrings.of(context);
    final async = ref.watch(sensoryControllerProvider);
    final hub = async.value;
    if (hub == null) {
      if (async.isLoading) {
        return const LifeOsSurface(
          key: ValueKey<String>('sensory-triage-loading'),
          padding: EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LoadingShimmer(height: LifeOSTokens.spaceLg),
              SizedBox(height: LifeOSTokens.spaceSm),
              LoadingShimmer(height: LifeOSTokens.spaceXl),
            ],
          ),
        );
      }
      return LifeOsSurface(
        key: const ValueKey<String>('sensory-triage-error'),
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: ErrorStateView(
          title: strings.triageErrorTitle,
          message: strings.triageErrorMessage,
          retryLabel: strings.retry,
          onRetry: () => ref.invalidate(sensoryControllerProvider),
          icon: Icons.cloud_off_outlined,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showOfflineBanner && hub.offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        PostMeetingTriageCard(
          owedByMe: hub.owedByMe,
          waitingFor: hub.waitingFor,
          busyIds: _busy,
          onApprove: (proposal) => unawaited(_approve(proposal)),
        ),
      ],
    );
  }
}
