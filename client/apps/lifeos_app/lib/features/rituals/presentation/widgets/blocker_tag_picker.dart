/// The Evening Shutdown outcome + blocker pickers (TASK-103B, D11;
/// Doc 01 §5-20.1).
library;

import 'package:lifeos_app/features/rituals/application/evening_ritual_controller.dart';
import 'package:lifeos_app/features/today/domain/highlight.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Yes / Partly / No selector.
class OutcomePicker extends StatelessWidget {
  /// Creates the selector.
  const OutcomePicker({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// The current answer.
  final HighlightOutcome? selected;

  /// Called when an answer is tapped.
  final ValueChanged<HighlightOutcome> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: LifeOSTokens.spaceXs,
      runSpacing: LifeOSTokens.spaceXs,
      children: [
        _pill(
          context,
          l10n.eveningOutcomeYes,
          HighlightOutcome.yes,
        ),
        _pill(
          context,
          l10n.eveningOutcomePartial,
          HighlightOutcome.partial,
        ),
        _pill(
          context,
          l10n.eveningOutcomeNo,
          HighlightOutcome.no,
        ),
      ],
    );
  }

  Widget _pill(
    BuildContext context,
    String label,
    HighlightOutcome outcome,
  ) {
    final isSelected = selected == outcome;
    return InkWell(
      borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
      onTap: () => onSelected(outcome),
      child: Container(
        constraints: const BoxConstraints(
          minHeight: LifeOSTokens.spaceTouchTarget,
          minWidth: LifeOSTokens.spaceTouchTarget * 2,
        ),
        decoration: BoxDecoration(
          color: elevatedColor(context),
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
          border: Border.all(
            color: isSelected
                ? LifeOSTokens.pillarHighlight
                : borderColor(context),
          ),
        ),
        alignment: AlignmentDirectional.center,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceSm,
        ),
        child: Text(label, style: Theme.of(context).textTheme.labelLarge),
      ),
    );
  }
}

/// The one-tap blocker tags.
class BlockerTagPicker extends StatelessWidget {
  /// Creates the picker.
  const BlockerTagPicker({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// The current tag.
  final BlockerTag? selected;

  /// Called when a tag is tapped.
  final ValueChanged<BlockerTag> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String label(BlockerTag tag) => switch (tag) {
      BlockerTag.lowEnergy => l10n.blockerLowEnergy,
      BlockerTag.unplannedWork => l10n.blockerUnplannedWork,
      BlockerTag.distraction => l10n.blockerDistraction,
    };
    return Wrap(
      spacing: LifeOSTokens.spaceXs,
      runSpacing: LifeOSTokens.spaceXs,
      children: [
        for (final tag in BlockerTag.values)
          InkWell(
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            onTap: () => onSelected(tag),
            child: Container(
              constraints: const BoxConstraints(
                minHeight: LifeOSTokens.spaceTouchTarget,
              ),
              decoration: BoxDecoration(
                color: elevatedColor(context),
                borderRadius: BorderRadius.circular(
                  LifeOSTokens.radiusCardIos,
                ),
                border: Border.all(
                  color: tag == selected
                      ? LifeOSTokens.pillarHighlight
                      : borderColor(context),
                ),
              ),
              alignment: AlignmentDirectional.center,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceSm,
              ),
              child: Text(
                label(tag),
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ),
      ],
    );
  }
}
