/// Filter chip primitives for the AI Memory Inspector (TASK-406).
///
/// Chips expose explicit button + selected semantics and a 48×48dp minimum
/// touch target (Doc 01 §8-6; ui-ux-pro-max compact-control semantics).
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One selectable filter chip (scope row or pillar row).
class MemoryFilterChip extends StatelessWidget {
  /// Creates the filter chip.
  const MemoryFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.chipKey,
    super.key,
  });

  /// Visible label.
  final String label;

  /// Whether this chip is the active filter value.
  final bool selected;

  /// Tap handler.
  final VoidCallback onTap;

  /// Optional key attached to the tappable surface.
  final Key? chipKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final background = selected
        ? LifeOSTokens.pillarHighlight.withValues(
            alpha: LifeOSTokens.pillarTintAlpha,
          )
        : (dark
              ? LifeOSTokens.surfacesElevatedDark
              : LifeOSTokens.surfacesElevatedLight);
    final foreground = selected
        ? (dark ? LifeOSTokens.textPrimaryDark : LifeOSTokens.textPrimaryLight)
        : LifeOsTheme.secondaryText(theme.brightness);
    final radius = BorderRadius.circular(LifeOSTokens.radiusCardMacos);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: LifeOSTokens.spaceTouchTarget,
          minHeight: LifeOSTokens.spaceTouchTarget,
        ),
        child: Material(
          color: background,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: selected ? LifeOSTokens.pillarHighlight : border,
            ),
          ),
          child: InkWell(
            key: chipKey,
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceSm,
              ),
              child: Align(
                widthFactor: 1,
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: foreground,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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
