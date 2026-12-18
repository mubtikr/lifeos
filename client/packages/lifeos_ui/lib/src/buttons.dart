import 'package:flutter/foundation.dart';
import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Primary Dawn Gold CTA — at most one per viewport (Doc 01 §8-7).
class LifeOsButton extends StatelessWidget {
  /// Creates the primary CTA.
  const LifeOsButton({
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.isLoading = false,
    this.expanded = true,
    super.key,
  });

  /// Localized CTA label.
  final String label;

  /// Tap handler; `null` disables the button.
  final VoidCallback? onPressed;

  /// Optional leading icon.
  final IconData? leadingIcon;

  /// Shows a calm spinner and blocks re-entry while the action runs.
  final bool isLoading;

  /// Whether the button fills the available width (default).
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final height = LifeOsTheme.controlHeightForPlatform(defaultTargetPlatform);
    final content = isLoading
        ? SizedBox.square(
            dimension: LifeOSTokens.spaceSm,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: theme.colorScheme.onPrimary,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leadingIcon != null) ...[
                Icon(leadingIcon, size: 20),
                const SizedBox(width: LifeOSTokens.spaceXs),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );
    final button = FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: expanded
            ? Size.fromHeight(height)
            : Size(LifeOSTokens.spaceTouchTarget, height),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusControl),
        ),
      ),
      onPressed: isLoading ? null : onPressed,
      child: content,
    );
    return Semantics(
      button: true,
      enabled: onPressed != null && !isLoading,
      label: isLoading ? label : null,
      child: button,
    );
  }
}

/// Quiet secondary action (retry, dismiss) in muted text tones.
class LifeOsTextButton extends StatelessWidget {
  /// Creates the secondary action button.
  const LifeOsTextButton({
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.expanded = true,
    super.key,
  });

  /// Localized action label.
  final String label;

  /// Tap handler; `null` disables the button.
  final VoidCallback? onPressed;

  /// Optional leading icon.
  final IconData? leadingIcon;

  /// Whether the button fills the available width (default).
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final height = LifeOsTheme.controlHeightForPlatform(defaultTargetPlatform);
    return TextButton(
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        minimumSize: expanded
            ? Size.fromHeight(height)
            : Size(LifeOSTokens.spaceTouchTarget, height),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusControl),
        ),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leadingIcon != null) ...[
            Icon(leadingIcon, size: 20),
            const SizedBox(width: LifeOSTokens.spaceXs),
          ],
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

/// Outlined secondary button with the same touch geometry as [LifeOsButton].
class LifeOsSecondaryButton extends StatelessWidget {
  /// Creates the outlined button.
  const LifeOsSecondaryButton({
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.isLoading = false,
    this.expanded = true,
    super.key,
  });

  /// Localized button label.
  final String label;

  /// Tap handler; `null` disables the button.
  final VoidCallback? onPressed;

  /// Optional leading icon.
  final IconData? leadingIcon;

  /// Shows a spinner while the action runs.
  final bool isLoading;

  /// Whether the button fills the available width (default).
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final height = LifeOsTheme.controlHeightForPlatform(defaultTargetPlatform);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: expanded
            ? Size.fromHeight(height)
            : Size(LifeOSTokens.spaceTouchTarget, height),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusControl),
        ),
      ),
      onPressed: isLoading ? null : onPressed,
      child: isLoading
          ? const SizedBox.square(
              dimension: LifeOSTokens.spaceSm,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leadingIcon != null) ...[
                  Icon(leadingIcon, size: 20),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                ],
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              ],
            ),
    );
  }
}

/// Inline text action for dense rows (always ≥48dp tall hit area).
class LifeOsInlineTextButton extends StatelessWidget {
  /// Creates the inline text button.
  const LifeOsInlineTextButton({
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    super.key,
  });

  /// Localized label.
  final String label;

  /// Tap handler.
  final VoidCallback? onPressed;

  /// Optional leading icon.
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(
          LifeOSTokens.spaceTouchTarget,
          LifeOSTokens.spaceTouchTarget,
        ),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusControl),
        ),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leadingIcon != null) ...[
            Icon(leadingIcon, size: 18),
            const SizedBox(width: LifeOSTokens.space2xs),
          ],
          Text(label),
        ],
      ),
    );
  }
}

/// Destructive action (delete/revoke) — never Dawn Gold.
class LifeOsDestructiveButton extends StatelessWidget {
  /// Creates a destructive button.
  const LifeOsDestructiveButton({
    required this.label,
    required this.onPressed,
    this.filled = true,
    this.isLoading = false,
    this.expanded = true,
    super.key,
  });

  /// Localized action label.
  final String label;

  /// Tap handler; `null` disables the button.
  final VoidCallback? onPressed;

  /// Filled red action or outlined quiet destructive action.
  final bool filled;

  /// Shows a spinner while the action runs.
  final bool isLoading;

  /// Whether the button fills the available width (default).
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final background = dark
        ? LifeOSTokens.destructiveTextDark
        : LifeOSTokens.destructiveTextLight;
    final foreground = dark
        ? LifeOSTokens.destructiveOnDark
        : LifeOSTokens.destructiveOnLight;
    final height = LifeOsTheme.controlHeightForPlatform(defaultTargetPlatform);
    final minimumSize = expanded
        ? Size.fromHeight(height)
        : Size(LifeOSTokens.spaceTouchTarget, height);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(LifeOSTokens.radiusControl),
    );
    final child = isLoading
        ? SizedBox.square(
            dimension: LifeOSTokens.spaceSm,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: filled ? foreground : background,
            ),
          )
        : Text(label, overflow: TextOverflow.ellipsis);
    if (filled) {
      return FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: Theme.of(context)
              .colorScheme
              .surfaceContainerHigh,
          disabledForegroundColor: Theme.of(context).disabledColor,
          minimumSize: minimumSize,
          shape: shape,
        ),
        onPressed: isLoading ? null : onPressed,
        child: child,
      );
    }
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: background,
        side: BorderSide(
          color: dark
              ? LifeOSTokens.destructiveBorderDark
              : LifeOSTokens.destructiveBorderLight,
        ),
        minimumSize: minimumSize,
        shape: shape,
      ),
      onPressed: isLoading ? null : onPressed,
      child: child,
    );
  }
}

/// Icon-only action with a 48dp hit target, tooltip and focus ring.
class LifeOsIconButton extends StatelessWidget {
  /// Creates an icon button.
  const LifeOsIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.selected = false,
    this.color,
    super.key,
  });

  /// Icon glyph.
  final IconData icon;

  /// Localized tooltip + semantic label.
  final String tooltip;

  /// Tap handler; `null` disables the button.
  final VoidCallback? onPressed;

  /// Whether the action is toggled/selected.
  final bool selected;

  /// Optional icon colour override.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selectedBg = dark
        ? LifeOSTokens.surfacesSelectedDark
        : LifeOSTokens.surfacesSelectedLight;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      isSelected: selected,
      style: IconButton.styleFrom(
        minimumSize: const Size.square(LifeOSTokens.spaceTouchTarget),
        backgroundColor: selected ? selectedBg : null,
        foregroundColor:
            color ??
            LifeOsTheme.secondaryText(
              Theme.of(context).brightness,
            ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusControl),
        ),
      ),
      icon: Icon(icon),
    );
  }
}
