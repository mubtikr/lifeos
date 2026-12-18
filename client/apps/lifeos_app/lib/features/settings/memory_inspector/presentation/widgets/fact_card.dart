/// One memory fact card for the Memory Inspector (Doc 07 §6.5-53, T-W7-02).
///
/// Shows provenance pill, importance, the full fact text (never truncated),
/// validity / superseded state and the 1-tap Pin / Edit / Delete controls
/// (48×48dp targets, keyed rows). In bulk mode a leading checkbox toggles
/// selection; tapping the body opens the detail view.
library;

import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:lifeos_app/features/settings/memory_inspector/l10n/memory_inspector_strings.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/widgets/provenance_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One fact card.
class FactCard extends StatelessWidget {
  /// Creates the fact card.
  const FactCard({
    required this.fact,
    required this.showHistorical,
    required this.onPin,
    required this.onEdit,
    required this.onDelete,
    this.successorText,
    this.selected = false,
    this.onTap,
    this.bulkMode = false,
    this.bulkSelected = false,
    this.onToggleBulk,
    super.key,
  });

  /// The fact to render.
  final MemoryFactView fact;

  /// True on the Historical scope (valid window + successor line).
  final bool showHistorical;

  /// 1-tap pin / unpin.
  final VoidCallback onPin;

  /// 1-tap edit.
  final VoidCallback onEdit;

  /// 1-tap delete.
  final VoidCallback onDelete;

  /// Readable text of the successor fact, when known (never a raw UUID).
  final String? successorText;

  /// True when this card is the selected detail row.
  final bool selected;

  /// Opens the detail view (desktop pane / mobile sheet).
  final VoidCallback? onTap;

  /// True while bulk selection mode is active.
  final bool bulkMode;

  /// Whether this card is checked in bulk selection.
  final bool bulkSelected;

  /// Toggles bulk selection for this card.
  final VoidCallback? onToggleBulk;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final strings = MemoryInspectorStrings.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final tagBackground = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final pillar = fact.pillarKey;
    final successor = fact.supersededBy;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius + 2),
        border: Border.all(
          color: selected ? LifeOSTokens.pillarHighlight : Colors.transparent,
          width: 2,
        ),
      ),
      child: LifeOsSurface(
        key: ValueKey<String>('memory-fact-${fact.id}'),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: ValueKey<String>('memory-card-body-${fact.id}'),
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
            onTap: bulkMode ? onToggleBulk : onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (bulkMode)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: LifeOSTokens.spaceXs,
                        ),
                        child: Semantics(
                          label: strings.selectedCount(1),
                          checked: bulkSelected,
                          child: Checkbox(
                            key: ValueKey<String>(
                              'memory-bulk-check-${fact.id}',
                            ),
                            value: bulkSelected,
                            onChanged: (_) => onToggleBulk?.call(),
                          ),
                        ),
                      ),
                    Expanded(
                      child: Wrap(
                        spacing: LifeOSTokens.spaceXs,
                        runSpacing: LifeOSTokens.spaceXs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ProvenancePill(
                            modality: fact.sourceModality,
                            label: strings.modality(fact.sourceModality),
                          ),
                          _MetaTag(
                            label: strings.importance(fact.importance),
                            background: tagBackground,
                            border: border,
                            foreground: secondary,
                          ),
                          if (pillar != null)
                            _MetaTag(
                              label: strings.pillar(pillar),
                              background: tagBackground,
                              border: border,
                              foreground: secondary,
                            ),
                          if ((showHistorical || fact.isHistorical) &&
                              fact.isHistorical)
                            _MetaTag(
                              label: strings.superseded,
                              background: LifeOSTokens.statusWarning.withValues(
                                alpha: LifeOSTokens.pillarTintAlpha,
                              ),
                              border: LifeOSTokens.statusWarning,
                              foreground: dark
                                  ? LifeOSTokens.statusWarning
                                  : LifeOSTokens.textPrimaryLight,
                            ),
                          if (fact.pinnedInCore)
                            _MetaTag(
                              label: strings.pinned,
                              background: LifeOSTokens.pillarHighlight
                                  .withValues(
                                    alpha: LifeOSTokens.pillarTintAlpha,
                                  ),
                              border: LifeOSTokens.pillarHighlight,
                              foreground: dark
                                  ? LifeOSTokens.textPrimaryDark
                                  : LifeOSTokens.textPrimaryLight,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                Text(
                  fact.factText,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: dark
                        ? LifeOSTokens.textPrimaryDark
                        : LifeOSTokens.textPrimaryLight,
                  ),
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  strings.validity(fact.validFrom, fact.validUntil),
                  style: theme.textTheme.labelSmall?.copyWith(color: muted),
                ),
                if (successor != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      top: LifeOSTokens.spaceXs,
                    ),
                    child: Text(
                      strings.supersededBy(
                        successorText ?? strings.supersededByUnknown,
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(color: muted),
                    ),
                  ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                Row(
                  children: [
                    _ActionIcon(
                      key: ValueKey<String>('memory-pin-${fact.id}'),
                      icon: fact.pinnedInCore
                          ? Icons.push_pin
                          : Icons.push_pin_outlined,
                      tooltip: fact.pinnedInCore ? strings.unpin : strings.pin,
                      // Dawn Gold is reserved for Obsidian contrast; Warm Paper
                      // keeps the primary ink token (state is also labelled by
                      // the filled pin icon and the Pinned tag, never colour
                      // alone).
                      color: fact.pinnedInCore
                          ? (dark
                                ? LifeOSTokens.pillarHighlight
                                : LifeOSTokens.textPrimaryLight)
                          : secondary,
                      onPressed: onPin,
                    ),
                    _ActionIcon(
                      key: ValueKey<String>('memory-edit-${fact.id}'),
                      icon: Icons.edit_outlined,
                      tooltip: strings.edit,
                      color: secondary,
                      onPressed: onEdit,
                    ),
                    _ActionIcon(
                      key: ValueKey<String>('memory-delete-${fact.id}'),
                      icon: Icons.delete_outline,
                      tooltip: strings.delete,
                      color: secondary,
                      onPressed: onDelete,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({
    required this.label,
    required this.background,
    required this.border,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color border;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
        border: Border.all(color: border),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: foreground),
        ),
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, color: color, size: LifeOSTokens.spaceMd),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(
        minWidth: LifeOSTokens.spaceTouchTarget,
        minHeight: LifeOSTokens.spaceTouchTarget,
      ),
    );
  }
}
