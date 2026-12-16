/// Currently active safety rules from
/// `GET /api/v1/health/conditions/contraindications` (plan D9).
library;

import 'package:lifeos_app/features/health_habits/domain/condition_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Evaluated contraindications strip shown below the conditions card.
class ContraindicationsCard extends StatelessWidget {
  /// Creates the contraindications card.
  const ContraindicationsCard({required this.contraindications, super.key});

  /// Active rules evaluated by the backend today.
  final List<ContraindicationCard> contraindications;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    return LifeOsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.contraindicationsTitle,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          if (contraindications.isEmpty)
            Text(
              strings.contraindicationsEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            )
          else
            for (final rule in contraindications)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: LifeOSTokens.spaceXs,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        color: LifeOSTokens.statusUrgent,
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox.square(
                        dimension: LifeOSTokens.spaceXs,
                      ),
                    ),
                    const SizedBox(width: LifeOSTokens.spaceXs),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.constraintLabel(rule.key),
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: LifeOSTokens.spaceXs / 2),
                          Text(
                            rule.conditionName,
                            style: theme.textTheme.bodySmall?.copyWith(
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
