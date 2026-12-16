/// Token-only selectable chip with a 48dp touch target (Doc 01 §8-12,
/// TASK-401 sheets).
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A calm selectable pill.
class SpiritualChoiceChip extends StatelessWidget {
  /// Creates a choice chip.
  const SpiritualChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.accent,
    super.key,
  });

  /// Localized label.
  final String label;

  /// Whether this chip is selected.
  final bool selected;

  /// Tap handler (`null` disables).
  final VoidCallback? onTap;

  /// Semantic token color for the selected state.
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final surface = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? accent.withValues(alpha: LifeOSTokens.pillarTintAlpha)
            : surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
          side: BorderSide(color: selected ? accent : border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: LifeOSTokens.spaceTouchTarget,
              minWidth: LifeOSTokens.spaceTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceSm,
                vertical: LifeOSTokens.spaceXs,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: selected
                        ? (dark ? accent : LifeOSTokens.textPrimaryLight)
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
