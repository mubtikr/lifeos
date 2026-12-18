/// Calm sub-1024px and mobile gating for the Strategy War Room (T-API-05 /
/// T-W6-02 / Doc 01 §8-10).
///
/// The OS-level minimum window size lives in the macOS and Windows runners.
/// The screen still enforces the 1024px contract in layout and shows these
/// purposeful surfaces below it and on mobile/compact platforms instead of a
/// dead notice.
library;

import 'package:lifeos_app/features/war_room/domain/war_room_layout.dart';
import 'package:lifeos_app/features/war_room/l10n/war_room_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Informational notice shown on desktop windows narrower than 1024px.
class WarRoomMinWidthNotice extends StatelessWidget {
  /// Creates the notice.
  const WarRoomMinWidthNotice({this.onBackToPulse, super.key});

  /// Navigates back to Pulse when provided.
  final VoidCallback? onBackToPulse;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    return _GateSurface(
      icon: Icons.open_in_full,
      title: strings.minWidthTitle,
      message: strings.minWidthSubcopy,
      actionLabel: strings.backToPulse,
      onAction: onBackToPulse,
      rtl: strings.isArabic,
    );
  }
}

/// Mobile/compact desktop-required screen with a clear way back to Pulse.
class WarRoomDesktopGate extends StatelessWidget {
  /// Creates the desktop-required gate.
  const WarRoomDesktopGate({this.onBackToPulse, super.key});

  /// Navigates back to Pulse when provided.
  final VoidCallback? onBackToPulse;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    return _GateSurface(
      icon: Icons.desktop_mac_outlined,
      title: strings.desktopRequiredTitle,
      message: strings.desktopRequiredMessage,
      actionLabel: strings.backToPulse,
      onAction: onBackToPulse,
      rtl: strings.isArabic,
    );
  }
}

class _GateSurface extends StatelessWidget {
  const _GateSurface({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    required this.rtl,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback? onAction;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: WarRoomLayout.noticeMaxWidth,
          ),
          child: LifeOsSurface(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: LifeOSTokens.pillarHighlight,
                  size: LifeOSTokens.spaceMd,
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
                if (onAction != null) ...[
                  const SizedBox(height: LifeOSTokens.spaceSm),
                  LifeOsButton(
                    label: actionLabel,
                    onPressed: onAction,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
