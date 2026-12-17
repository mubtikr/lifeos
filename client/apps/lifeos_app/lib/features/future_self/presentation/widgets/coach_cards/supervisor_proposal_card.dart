/// Supervisor schedule proposal inline card — the extensible Phase 5 slot
/// (TASK-404; Doc 07 §6.4-48).
library;

import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the schedule proposal summary.
class SupervisorProposalCard extends StatelessWidget {
  /// Creates the card.
  const SupervisorProposalCard({required this.card, super.key});

  /// Card payload.
  final SupervisorProposalCardView card;

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final title = card.title.trim().isEmpty
        ? strings.supervisorProposalTitle
        : card.title;
    return LifeOsCard(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(card.summary, style: theme.textTheme.bodyMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.supervisorPhaseNote,
            style: theme.textTheme.labelSmall?.copyWith(color: secondary),
          ),
        ],
      ),
    );
  }
}
