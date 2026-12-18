/// Card 4's compact micro-habit / spiritual-anchor pill row (TASK-103B, D3;
/// Doc 01 §5-17.4; T-W1-01).
///
/// The cached pill labels carry no stable ids yet, so they render as calm
/// status chips (never fake one-tap handlers or haptics). Real regimen doses
/// render through `RegimenSlotSection` inside the same Card 4.
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A compact wrap of pill labels.
class MicroHabitPills extends StatelessWidget {
  /// Creates the pill row.
  const MicroHabitPills({
    required this.pills,
    this.prayerPills = const {},
    this.onChecked,
    super.key,
  });

  /// The pill labels (spiritual anchor first, then cached habits).
  final List<String> pills;

  /// Labels that represent a prayer anchor status chip (tinted distinctly).
  final Set<String> prayerPills;

  /// Called when a pill is tapped; null renders non-interactive status chips
  /// (no fake handlers or haptics).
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
    final interactive = onChecked != null;
    final isPrayer = prayerPills.contains(label);
    final chip = Container(
      constraints: const BoxConstraints(
        minHeight: LifeOSTokens.spaceTouchTarget,
      ),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          (isPrayer
                  ? LifeOSTokens.pillarHighlight
                  : LifeOSTokens.pillarSpiritual)
              .withValues(alpha: LifeOSTokens.pillarTintAlpha),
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
    );
    if (!interactive) {
      return Semantics(
        label: label,
        excludeSemantics: true,
        child: chip,
      );
    }
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        onTap: () => onChecked!(label),
        child: chip,
      ),
    );
  }
}
