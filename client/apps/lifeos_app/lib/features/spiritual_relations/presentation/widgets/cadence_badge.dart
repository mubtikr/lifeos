/// Relatives cadence badge: Green = contacted recently, Amber = due soon,
/// Rose = overdue (Doc 01 §5-21.3, §3-C token mapping, TASK-401).
library;

import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Token-only pill carrying one [CadenceStatus].
class CadenceBadge extends StatelessWidget {
  /// Creates a cadence badge.
  const CadenceBadge({required this.status, required this.label, super.key});

  /// Status the badge represents.
  final CadenceStatus status;

  /// Localized label.
  final String label;

  /// Token color for [status]: green / amber / rose.
  static Color colorFor(CadenceStatus status) => switch (status) {
    CadenceStatus.ok => LifeOSTokens.statusPositive,
    CadenceStatus.dueSoon => LifeOSTokens.statusWarning,
    CadenceStatus.breached => LifeOSTokens.pillarFamily,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final color = colorFor(status);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: LifeOSTokens.pillarTintAlpha),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs / 2,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: dark ? color : LifeOSTokens.textPrimaryLight,
            fontWeight: FontWeight.w600,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
