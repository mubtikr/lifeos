import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';
import 'package:lifeos_app/features/focus_shield/l10n/focus_shield_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The three bypass channels offered when a Laser Mode shield blocks a
/// distraction (Doc 02 §2.3, Doc 01 §8-3 populated face).
class BypassChannelSheet extends StatelessWidget {
  /// Creates the channel sheet.
  const BypassChannelSheet({
    required this.strings,
    required this.onChoose,
    required this.onReturn,
    super.key,
  });

  /// Localized copy.
  final FocusShieldStrings strings;

  /// Called with the chosen channel.
  final ValueChanged<BypassChannel> onChoose;

  /// Returns to the Highlight screen.
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: LifeOsTheme.secondaryText(theme.brightness),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.channelTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(strings.channelMessage, style: secondary),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _BypassOptionCard(
          icon: Icons.timer_outlined,
          title: strings.channelThermalTitle,
          body: strings.channelThermalBody,
          semanticsLabel: strings.channelSemanticsLabel(
            strings.channelThermalTitle,
            strings.channelThermalBody,
          ),
          onTap: () => onChoose(BypassChannel.thermalDelay),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        _BypassOptionCard(
          icon: Icons.edit_note_outlined,
          title: strings.channelFrictionTitle,
          body: strings.channelFrictionBody,
          semanticsLabel: strings.channelSemanticsLabel(
            strings.channelFrictionTitle,
            strings.channelFrictionBody,
          ),
          onTap: () => onChoose(BypassChannel.frictionAudit),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        _BypassOptionCard(
          icon: Icons.lock_open_outlined,
          title: strings.channelEmergencyTitle,
          body: strings.channelEmergencyBody,
          semanticsLabel: strings.channelSemanticsLabel(
            strings.channelEmergencyTitle,
            strings.channelEmergencyBody,
          ),
          onTap: () => onChoose(BypassChannel.emergencyPass),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsTextButton(label: strings.returnToFocus, onPressed: onReturn),
      ],
    );
  }
}

class _BypassOptionCard extends StatelessWidget {
  const _BypassOptionCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.semanticsLabel,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Semantics(
      button: true,
      container: true,
      label: semanticsLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
          child: LifeOsSurface(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: LifeOSTokens.spaceTouchTarget,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    icon,
                    size: LifeOSTokens.spaceMd,
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceSm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.titleMedium),
                        const SizedBox(height: LifeOSTokens.spaceUnit),
                        Text(
                          body,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: dark
                                ? LifeOSTokens.textSecondaryDark
                                : LifeOSTokens.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
