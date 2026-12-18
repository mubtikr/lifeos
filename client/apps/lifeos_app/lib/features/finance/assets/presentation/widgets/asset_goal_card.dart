/// Asset Acquisition Goal Card (TASK-503B, Doc 01 §5 Finance Assets).
///
/// Pairs the goal title and target price with the Safety Guardrail Meter so
/// the anti-overextension verdict is always visible alongside the aspiration.
library;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/finance/assets/l10n/assets_strings.dart';
import 'package:lifeos_app/features/finance/assets/presentation/widgets/guardrail_meter.dart';
import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/amount_text.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Upgrade goal card with the embedded guardrail meter.
class AssetGoalCard extends StatelessWidget {
  /// Creates an asset goal card.
  const AssetGoalCard({
    required this.goal,
    required this.strings,
    super.key,
  });

  /// Goal row from the overview API.
  final AssetGoalDto goal;

  /// Localized copy.
  final AssetsStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final target = ExactDecimal.tryParse(goal.targetMedianPrice);
    final report = goal.guardrailReport;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: LifeOSTokens.pillarFinance.withValues(
                    alpha: LifeOSTokens.pillarTintAlpha,
                  ),
                  borderRadius: BorderRadius.circular(LifeOSTokens.radiusDense),
                ),
                child: const Icon(
                  Icons.savings_outlined,
                  size: 20,
                  color: LifeOSTokens.pillarFinance,
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.targetTitle,
                      style: theme.textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: LifeOSTokens.space2xs),
                    Wrap(
                      spacing: LifeOSTokens.spaceXs,
                      runSpacing: LifeOSTokens.space2xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          strings.targetPrice,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: secondary,
                          ),
                        ),
                        if (target != null)
                          AmountText(
                            amount: target,
                            currency: 'EGP',
                            style: theme.textTheme.titleSmall,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (report != null) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            GuardrailMeter(report: report, strings: strings),
          ],
        ],
      ),
    );
  }
}
