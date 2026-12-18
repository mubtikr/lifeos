/// Owned resource row/card (TASK-402B; T-P3-02; Doc 07 §6.3-44).
///
/// Shows kind, title, topics, a token progress bar with −/+ steppers,
/// Goal Relevance Score, experiment status, the 1-tap Convert entry and an
/// overflow menu (Edit · Notes · Delete). Tapping the title opens details.
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_decimal.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

enum _OwnedMenuAction { edit, notes, delete }

/// One owned book, course, playlist, article or skill on the shelf.
class OwnedItemCard extends StatelessWidget {
  /// Creates an owned item card.
  const OwnedItemCard({
    required this.item,
    required this.experiment,
    required this.strings,
    required this.onConvert,
    this.onOpen,
    this.onEdit,
    this.onDelete,
    this.onProgressChanged,
    this.selected = false,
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

  /// Opens the item detail panel/sheet.
  final VoidCallback? onOpen;

  /// Opens the edit sheet.
  final VoidCallback? onEdit;

  /// Requests deletion (confirm + undo handled by the screen).
  final VoidCallback? onDelete;

  /// Reports a new whole progress percentage (0–100).
  final ValueChanged<int>? onProgressChanged;

  /// Highlights the row as the selected desktop detail target.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final relevance = _relevancePercent(item.goalRelevanceScore);
    final progress = item.progressWhole;
    final track = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final hasMenu = onEdit != null || onOpen != null || onDelete != null;
    final card = LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _title(context, theme)),
              const SizedBox(width: LifeOSTokens.spaceXs),
              _KindTag(label: strings.itemTypeLabel(item.itemType)),
              if (hasMenu)
                PopupMenuButton<_OwnedMenuAction>(
                  key: ValueKey<String>('item-menu-${item.id}'),
                  tooltip: strings.itemMenuTooltip,
                  icon: const Icon(Icons.more_horiz),
                  onSelected: (action) {
                    switch (action) {
                      case _OwnedMenuAction.edit:
                        onEdit?.call();
                      case _OwnedMenuAction.notes:
                        onOpen?.call();
                      case _OwnedMenuAction.delete:
                        onDelete?.call();
                    }
                  },
                  itemBuilder: (context) => [
                    if (onEdit != null)
                      PopupMenuItem(
                        key: ValueKey<String>('item-menu-edit-${item.id}'),
                        value: _OwnedMenuAction.edit,
                        child: Text(strings.editAction),
                      ),
                    if (onOpen != null)
                      PopupMenuItem(
                        key: ValueKey<String>('item-menu-notes-${item.id}'),
                        value: _OwnedMenuAction.notes,
                        child: Text(strings.notesLabel),
                      ),
                    if (onDelete != null)
                      PopupMenuItem(
                        key: ValueKey<String>('item-menu-delete-${item.id}'),
                        value: _OwnedMenuAction.delete,
                        child: Text(strings.deleteAction),
                      ),
                  ],
                ),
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
          Row(
            children: [
              IconButton(
                key: ValueKey<String>('item-progress-down-${item.id}'),
                tooltip: strings.decreaseProgress,
                icon: const Icon(Icons.remove),
                onPressed: onProgressChanged == null || progress <= 0
                    ? null
                    : () => onProgressChanged!(_stepped(progress, -10)),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      strings.progressLabel('$progress'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                    const SizedBox(height: LifeOSTokens.spaceXs),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(LifeOSTokens.spaceXs),
                      child: LinearProgressIndicator(
                        value: progress / 100,
                        minHeight: 6,
                        color: LifeOSTokens.pillarKnowledge,
                        backgroundColor: track,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey<String>('item-progress-up-${item.id}'),
                tooltip: strings.increaseProgress,
                icon: const Icon(Icons.add),
                onPressed: onProgressChanged == null || progress >= 100
                    ? null
                    : () => onProgressChanged!(_stepped(progress, 10)),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Wrap(
            spacing: LifeOSTokens.spaceSm,
            runSpacing: LifeOSTokens.spaceXs,
            children: [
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
              if (experiment != null)
                Text(
                  strings.experimentLabel(experiment!),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: LifeOSTokens.statusPositive,
                  ),
                ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LifeOsTextButton(
              key: ValueKey<String>('item-convert-${item.id}'),
              label: strings.convertAction,
              onPressed: onConvert,
            ),
          ),
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
        border: Border.all(
          color: selected ? LifeOSTokens.pillarKnowledge : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: card,
    );
  }

  Widget _title(BuildContext context, ThemeData theme) {
    final text = Text(
      item.title,
      style: theme.textTheme.titleMedium,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    if (onOpen == null) return text;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey<String>('item-open-${item.id}'),
        borderRadius: BorderRadius.circular(LifeOSTokens.spaceXs),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            vertical: LifeOSTokens.spaceXs,
          ),
          child: text,
        ),
      ),
    );
  }

  static int _stepped(int current, int delta) {
    final next = current + delta;
    if (next < 0) return 0;
    if (next > 100) return 100;
    return next;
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
          vertical: 2,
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
