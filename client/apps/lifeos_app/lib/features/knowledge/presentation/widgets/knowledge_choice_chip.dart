/// Token-colored selectable chip for Knowledge Library tab switches and sheet
/// choices (TASK-402B plan D1).
///
/// `lifeos_ui` has no pill primitive; this feature-local widget composes one
/// from tokens only (Doc 01 §8-1) with a 48dp touch target when tappable
/// (Doc 01 §8-12) and directional layout.
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A compact rounded label chip in the Insight Violet accent by default.
class KnowledgeChoiceChip extends StatelessWidget {
  /// Creates a knowledge chip.
  const KnowledgeChoiceChip({
    required this.label,
    required this.selected,
    this.onTap,
    this.accent = LifeOSTokens.pillarKnowledge,
    super.key,
  });

  /// Localized chip text.
  final String label;

  /// Whether the chip is currently selected in its group.
  final bool selected;

  /// Tap handler; when non-null the chip meets the 48dp touch target.
  final VoidCallback? onTap;

  /// Semantic token color for the tint and border.
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final subtleBorder = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final elevated = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final primaryText = dark
        ? LifeOSTokens.textPrimaryDark
        : LifeOSTokens.textPrimaryLight;
    final background = selected
        ? accent.withValues(alpha: LifeOSTokens.pillarTintAlpha)
        : elevated;
    final foreground = selected ? accent : primaryText;
    final content = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: onTap == null ? 0 : LifeOSTokens.spaceTouchTarget,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
          border: Border.all(color: selected ? accent : subtleBorder),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: LifeOSTokens.spaceSm,
            vertical: LifeOSTokens.spaceXs,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelLarge?.copyWith(color: foreground),
          ),
        ),
      ),
    );
    if (onTap == null) return content;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
          onTap: onTap,
          child: content,
        ),
      ),
    );
  }
}
