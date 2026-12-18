/// Acquisition ROI inline card: Free vs Best-Value Paid + budget check with
/// a deep link into the Knowledge Library (TASK-404; Doc 07 §6.4-49;
/// T-W5-03).
library;

import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_deep_view_screen.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_routes.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the Free / Paid comparison and budget check.
class AcquisitionRoiCard extends StatelessWidget {
  /// Creates the card.
  const AcquisitionRoiCard({required this.card, super.key});

  /// Card payload.
  final AcquisitionRoiCardView card;

  void _openKnowledge(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(router.push<Object?>(KnowledgeRoutes.deepViewPath));
      return;
    }
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const KnowledgeDeepViewScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final dark = theme.brightness == Brightness.dark;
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
          DecoratedBox(
            decoration: BoxDecoration(
              color: dark
                  ? LifeOSTokens.surfacesElevatedDark
                  : LifeOSTokens.surfacesElevatedLight,
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsetsDirectional.only(
                      top: LifeOSTokens.spaceXs / 4,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: LifeOSTokens.statusPositive,
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox(
                        width: LifeOSTokens.spaceXs,
                        height: LifeOSTokens.spaceXs,
                      ),
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.budgetCheck,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: secondary,
                          ),
                        ),
                        Text(
                          card.budgetCheck,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          TextButton(
            key: const ValueKey<String>('future-self-roi-knowledge'),
            style: TextButton.styleFrom(
              minimumSize: const Size(
                LifeOSTokens.spaceTouchTarget,
                LifeOSTokens.spaceTouchTarget,
              ),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceXs,
              ),
              foregroundColor: theme.colorScheme.onSurface,
            ),
            onPressed: () => _openKnowledge(context),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(strings.exploreInKnowledge),
                const SizedBox(width: LifeOSTokens.spaceXs / 2),
                const Icon(
                  Icons.open_in_new_rounded,
                  size: LifeOSTokens.spaceSm,
                ),
              ],
            ),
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
