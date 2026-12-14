/// Card 4's compact micro-habit / spiritual-anchor pill row (TASK-103B, D3;
/// Doc 01 §5-17.4).
///
/// One-tap check-in pills with no brittle streaks; sections hide themselves
/// while their module has nothing to show, so no placeholder pills render.
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A compact wrap of pill labels.
class MicroHabitPills extends StatelessWidget {
  /// Creates the pill row.
  const MicroHabitPills({
    required this.pills,
    this.onChecked,
    super.key,
  });

  /// The pill labels (spiritual anchor first, then cached habits).
  final List<String> pills;

  /// Called when a pill is tapped (light impact haptic by convention).
  final void Function(String label)? onChecked;

  @override
  Widget build(BuildContext context) {
    if (pills.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: LifeOSTokens.spaceXs,
      runSpacing: LifeOSTokens.spaceXs,
      children: [
        for (final pill in pills) _pill(context, pill),
      ],
    );
  }

  Widget _pill(BuildContext context, String label) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        onTap: onChecked == null ? null : () => onChecked!(label),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: LifeOSTokens.spaceTouchTarget,
          ),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              LifeOSTokens.pillarSpiritual.withValues(
                alpha: LifeOSTokens.pillarTintAlpha,
              ),
              Theme.of(context).brightness == Brightness.dark
                  ? LifeOSTokens.surfacesElevatedDark
                  : LifeOSTokens.surfacesElevatedLight,
            ),
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
          ),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: LifeOSTokens.spaceSm,
          ),
          alignment: AlignmentDirectional.center,
          child: Text(label, style: theme.textTheme.labelMedium),
        ),
      ),
    );
  }
}
