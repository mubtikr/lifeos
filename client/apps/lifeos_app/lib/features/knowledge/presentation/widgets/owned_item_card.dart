/// Owned resource card (TASK-402B; Doc 07 §6.3-44): title, kind, progress,
/// Goal Relevance Score and the 1-tap Convert to action entry.
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_decimal.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One owned book, course, playlist, article or skill on the shelf.
class OwnedItemCard extends StatelessWidget {
  /// Creates an owned item card.
  const OwnedItemCard({
    required this.item,
    required this.experiment,
    required this.strings,
    required this.onConvert,
    super.key,
  });

  /// Owned resource.
  final KnowledgeItemView item;

  /// Experiment already extracted from this resource, when one exists.
  final KnowledgeExperimentView? experiment;

  /// Localized copy.
  final KnowledgeStrings strings;

  /// Opens the 1-tap convert sheet.
  final VoidCallback onConvert;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final relevance = _relevancePercent(item.goalRelevanceScore);
    final progress = _wholePercent(item.progressPct);
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: theme.textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              _KindTag(label: strings.itemTypeLabel(item.itemType)),
            ],
          ),
          if (item.topics.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              item.topics.join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          Wrap(
            spacing: LifeOSTokens.spaceSm,
            runSpacing: LifeOSTokens.spaceXs,
            children: [
              Text(
                strings.progressLabel(progress),
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
              Text(
                relevance == null
                    ? strings.relevanceUnscored
                    : strings.relevanceLabel(relevance),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: relevance == null
                      ? muted
                      : LifeOSTokens.pillarKnowledge,
                ),
              ),
            ],
          ),
          if (experiment != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.experimentLabel(experiment!),
              style: theme.textTheme.bodySmall?.copyWith(
                color: LifeOSTokens.statusPositive,
              ),
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTextButton(label: strings.convertAction, onPressed: onConvert),
        ],
      ),
    );
  }

  static String _wholePercent(String raw) {
    final amount = KnowledgeAmount.tryParse(raw);
    if (amount == null) return '0';
    return amount.formatWhole();
  }

  static String? _relevancePercent(String? raw) {
    final score = KnowledgeAmount.tryParse(raw);
    if (score == null) return null;
    return score.multiplyInt(100).formatWhole();
  }
}

class _KindTag extends StatelessWidget {
  const _KindTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LifeOSTokens.pillarKnowledge.withValues(
          alpha: LifeOSTokens.pillarTintAlpha,
        ),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        border: Border.all(color: LifeOSTokens.pillarKnowledge),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: LifeOSTokens.pillarKnowledge,
          ),
        ),
      ),
    );
  }
}
