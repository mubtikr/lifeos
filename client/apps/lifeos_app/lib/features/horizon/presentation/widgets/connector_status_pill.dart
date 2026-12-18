/// Tappable connector status pill for the Horizon header (TASK-205B; T-P4-02).
///
/// Visible in every Horizon face (loading, empty, populated, offline, error)
/// and opens the calendar management sheet on tap (H-P0-1/H-P0-4). The touch
/// target is at least 48×48 logical pixels (Doc 01 §8-7) and every color,
/// radius and spacing value comes from [LifeOSTokens].
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Visual state of the connector pill.
enum ConnectorPillStatus {
  /// First load is still resolving the connector status.
  checking,

  /// At least one calendar provider is connected and healthy.
  connected,

  /// Google Calendar is connected but the stored token expired.
  reconnect,

  /// No calendar provider is connected.
  disconnected,
}

/// A calm, tappable chip showing whether a calendar provider is connected.
class ConnectorStatusPill extends StatelessWidget {
  /// Creates the pill.
  const ConnectorStatusPill({
    required this.status,
    required this.label,
    required this.hint,
    this.onTap,
    super.key,
  });

  /// Visual state driving the icon accent.
  final ConnectorPillStatus status;

  /// Localized status label.
  final String label;

  /// Localized hint (also the tooltip) describing the tap action.
  final String hint;

  /// Opens the calendar management sheet; disabled when null.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final accent = switch (status) {
      ConnectorPillStatus.connected => LifeOSTokens.statusPositive,
      ConnectorPillStatus.reconnect => LifeOSTokens.statusWarning,
      ConnectorPillStatus.checking || ConnectorPillStatus.disconnected => muted,
    };
    final icon = switch (status) {
      ConnectorPillStatus.checking => Icons.hourglass_empty,
      ConnectorPillStatus.connected => Icons.check_circle_outline,
      ConnectorPillStatus.reconnect => Icons.error_outline,
      ConnectorPillStatus.disconnected => Icons.link_off,
    };
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      hint: hint,
      excludeSemantics: true,
      child: Tooltip(
        message: hint,
        child: Material(
          color: dark
              ? LifeOSTokens.surfacesElevatedDark
              : LifeOSTokens.surfacesElevatedLight,
          shape: StadiumBorder(side: BorderSide(color: border)),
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
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: LifeOSTokens.spaceSm, color: accent),
                    const SizedBox(width: LifeOSTokens.spaceXs / 2),
                    Flexible(
                      child: Text(
                        label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: secondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: LifeOSTokens.spaceXs / 4),
                    Icon(
                      Icons.expand_more,
                      size: LifeOSTokens.spaceSm,
                      color: muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
