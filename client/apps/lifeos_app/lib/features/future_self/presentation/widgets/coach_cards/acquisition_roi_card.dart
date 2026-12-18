/// Acquisition ROI inline card: Free vs Best-Value Paid + budget check
/// (TASK-404; Doc 07 §6.4-49).
library;

import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the Free / Paid comparison and budget check.
class AcquisitionRoiCard extends StatelessWidget {
  /// Creates the card.
  const AcquisitionRoiCard({required this.card, super.key});

  /// Card payload.
  final AcquisitionRoiCardView card;

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.acquisitionRoiTitle,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          _Row(label: strings.freeOption, value: card.freeOption),
          _Row(label: strings.paidOption, value: card.paidOption),
          _Row(label: strings.budgetCheck, value: card.budgetCheck),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Row(
            children: [
              Container(
                width: LifeOSTokens.spaceXs,
                height: LifeOSTokens.spaceXs,
                decoration: const BoxDecoration(
                  color: LifeOSTokens.statusPositive,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: Text(
                  card.budgetCheck,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: secondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: LifeOSTokens.spaceXs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(color: muted),
          ),
          Text(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
