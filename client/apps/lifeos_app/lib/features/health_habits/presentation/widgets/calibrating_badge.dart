/// Calm "Calibrating Baseline (Day X/7)" badge (Doc 03 §3.2-6, task spec).
library;

import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Pill badge shown while biometric baselines calibrate Days 1–6.
class CalibratingBadge extends StatelessWidget {
  /// Creates the calibrating badge for [day] (1–7).
  const CalibratingBadge({required this.day, super.key});

  /// Calibration day 1–7.
  final int day;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final clamped = day < 1 ? 1 : (day > 7 ? 7 : day);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LifeOSTokens.pillarHealth.withValues(
          alpha: LifeOSTokens.pillarTintAlpha,
        ),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        border: Border.all(color: LifeOSTokens.pillarHealth),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceSm,
          vertical: LifeOSTokens.spaceXs,
        ),
        child: Text(
          strings.calibratingBadge(clamped),
          style: theme.textTheme.labelMedium?.copyWith(
            color: LifeOSTokens.pillarHealth,
          ),
        ),
      ),
    );
  }
}
