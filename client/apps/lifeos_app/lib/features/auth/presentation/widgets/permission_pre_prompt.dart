import 'package:lifeos_app/features/auth/l10n/auth_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

/// Calm contextual pre-prompt shown *before* an OS permission popup
/// (Doc 07 §6.1-40): explanation card with Enable / Not now, never a cold
/// system dialog.
class PermissionPrePrompt extends StatelessWidget {
  /// Creates the pre-prompt card.
  const PermissionPrePrompt({
    required this.title,
    required this.body,
    required this.onEnable,
    required this.onNotNow,
    this.icon,
    super.key,
  });

  /// What the permission unlocks, in the user's words.
  final String title;

  /// One calm sentence on why and what happens if skipped.
  final String body;

  /// Activates the feature and triggers the real OS prompt.
  final VoidCallback onEnable;

  /// Defers without prompting.
  final VoidCallback onNotNow;

  /// Optional leading icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final strings = AuthStrings.of(context);
    final theme = Theme.of(context);
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            ExcludeSemantics(
              child: Icon(icon, color: LifeOSTokens.pillarSpiritual),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
          ],
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            body,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          LifeOsButton(label: strings.permissionEnable, onPressed: onEnable),
          LifeOsTextButton(
            label: strings.permissionNotNow,
            onPressed: onNotNow,
          ),
        ],
      ),
    );
  }
}

/// Recovery banner after a denial: one-tap deep link to OS Settings plus the
/// stated fallback mode (Doc 07 §6.1-40).
class DeniedStateRecoveryBanner extends StatelessWidget {
  /// Creates the recovery banner.
  const DeniedStateRecoveryBanner({
    required this.title,
    required this.fallbackNote,
    this.onRetry,
    this.retryLabel,
    super.key,
  });

  /// What was denied.
  final String title;

  /// How the feature still works without the permission.
  final String fallbackNote;

  /// Optional "try again" action after returning from Settings.
  final VoidCallback? onRetry;

  /// Label for the optional retry action.
  final String? retryLabel;

  /// Deep-links to the OS settings page for this app.
  static Future<bool> openSettings() => openAppSettings();

  @override
  Widget build(BuildContext context) {
    final strings = AuthStrings.of(context);
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        border: Border.all(color: LifeOSTokens.statusWarning),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              // 1.92:1 as statusWarning on Warm Paper — the warning is carried
              // by the amber border and the fallback copy, not the label.
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              fallbackNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            LifeOsTextButton(
              label: strings.permissionOpenSettings,
              onPressed: openSettings,
            ),
            if (onRetry != null && retryLabel != null)
              LifeOsTextButton(label: retryLabel!, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
