/// Token-only selectable chip used by the regimen and lab-result sheets
/// (mirrors the `ConditionEditorSheet` pill pattern, TASK-303B; 48dp touch
/// target, selected state never color-alone through `Semantics(selected:)`).
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A selectable option pill.
class SelectablePill extends StatelessWidget {
  /// Creates a selectable pill.
  const SelectablePill({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  /// Localized option label.
  final String label;

  /// Whether this option is selected.
  final bool selected;

  /// Tap handler.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final color = selected
        ? (dark ? LifeOSTokens.pillarHealth : LifeOSTokens.textPrimaryLight)
        : LifeOsTheme.secondaryText(theme.brightness);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected
            ? LifeOSTokens.pillarHealth.withValues(
                alpha: LifeOSTokens.pillarTintAlpha,
              )
            : (dark
                  ? LifeOSTokens.surfacesElevatedDark
                  : LifeOSTokens.surfacesElevatedLight),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        child: InkWell(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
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
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(color: color),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
