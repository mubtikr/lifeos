/// Muted connector status pill for the Horizon header (TASK-205B).
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A calm pill showing whether a calendar provider is connected.
class ConnectorStatusPill extends StatelessWidget {
  /// Creates the pill.
  const ConnectorStatusPill({
    required this.connected,
    required this.label,
    super.key,
  });

  /// Whether at least one calendar provider is connected.
  final bool connected;

  /// Localized status label.
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final accent = connected
        ? LifeOSTokens.statusPositive
        : LifeOsTheme.mutedText(theme.brightness);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        border: Border.all(
          color: dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs / 2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
              ),
              child: const SizedBox.square(dimension: LifeOSTokens.spaceUnit),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs / 2),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
