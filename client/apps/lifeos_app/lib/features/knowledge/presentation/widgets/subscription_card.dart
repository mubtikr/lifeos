/// Active subscription card (TASK-402B; Doc 07 §6.3-45): provider, indexed
/// included-courses badge, 30-day usage meter and renewal date.
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_decimal.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_choice_chip.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One active subscription synced from Finance or registered manually.
class SubscriptionCard extends StatelessWidget {
  /// Creates a subscription card.
  const SubscriptionCard({
    required this.subscription,
    required this.strings,
    super.key,
  });

  /// Subscription view.
  final KnowledgeSubscriptionView subscription;

  /// Localized copy.
  final KnowledgeStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final cost =
        KnowledgeAmount.tryParse(subscription.cost)?.format() ??
        subscription.cost;
    final usagePercent = usageMeterPercent(subscription.last30dUsageMin);
    final usagePercentLabel = '${usagePercent.round()}';
    final usageMinutes =
        KnowledgeAmount.tryParse(subscription.last30dUsageMin)?.formatWhole() ??
        '0';
    final renewal = subscription.nextRenewalDate;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  subscription.providerName,
                  style: theme.textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              if (subscription.catalogItemCount > 0)
                Flexible(
                  child: KnowledgeChoiceChip(
                    label: strings.includedCoursesBadge(
                      subscription.catalogItemCount,
                    ),
                    selected: true,
                  ),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.costLine(
              cost,
              subscription.currency,
              subscription.billingCycle,
            ),
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          ),
          if (subscription.catalogItemCount == 0) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.noIncludedCourses,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceSm),
          Row(
            children: [
              MomentumRing(
                value: usagePercent,
                pillarColor: LifeOSTokens.pillarKnowledge,
                size: LifeOSTokens.spaceTouchTarget + LifeOSTokens.spaceMd,
                semanticLabel: strings.usageMeterSemantics(usagePercentLabel),
              ),
              const SizedBox(width: LifeOSTokens.spaceSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.usageMinutes(usageMinutes),
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: LifeOSTokens.spaceXs),
                    if (renewal != null)
                      LifeOsTabularText(
                        strings.renewsOn(renewal),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                        ),
                        maxLines: 1,
                      )
                    else
                      Text(
                        strings.renewalUnknown,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
