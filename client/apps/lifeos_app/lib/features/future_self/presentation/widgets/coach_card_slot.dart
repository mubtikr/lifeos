/// Extensible inline card slot (TASK-404): switches over the sealed
/// [CoachCardView] union; Phase 5 cards plug in as new enum cases + widgets
/// without touching the chat bubble (Doc 07 §6.4 #48–51).
library;

import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/coach_cards/acquisition_roi_card.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/coach_cards/mcp_approval_card.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/coach_cards/supervisor_proposal_card.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/coach_cards/weekly_scorecard_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders [card] with the matching inline card widget.
class CoachCardSlot extends StatelessWidget {
  /// Creates the slot for one card.
  const CoachCardSlot({required this.card, super.key});

  /// Parsed card view.
  final CoachCardView card;

  @override
  Widget build(BuildContext context) {
    final widget = switch (card) {
      final AcquisitionRoiCardView typed => AcquisitionRoiCard(card: typed),
      final WeeklyScorecardCardView typed => WeeklyScorecardCard(card: typed),
      final SupervisorProposalCardView typed => SupervisorProposalCard(
        card: typed,
      ),
      final McpApprovalCardView typed => McpApprovalCard(card: typed),
      final UnknownCoachCardView typed => _UnknownCard(kind: typed.kind),
    };
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: LifeOSTokens.spaceXs),
      child: widget,
    );
  }
}

class _UnknownCard extends StatelessWidget {
  const _UnknownCard({required this.kind});

  final String kind;

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    final theme = Theme.of(context);
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Text(
        strings.unknownCard(kind),
        style: theme.textTheme.bodyMedium?.copyWith(
          color: LifeOsTheme.secondaryText(theme.brightness),
        ),
      ),
    );
  }
}
