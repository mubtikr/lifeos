import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Primary Dawn Gold CTA — at most one per viewport (Doc 01 §8-7).
class LifeOsButton extends StatelessWidget {
  /// Creates the primary CTA.
  const LifeOsButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  /// Localized CTA label.
  final String label;

  /// Tap handler; `null` disables the button.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: LifeOSTokens.pillarHighlight,
        foregroundColor: LifeOSTokens.textOnAccentDark,
        minimumSize: const Size.fromHeight(LifeOSTokens.spaceTouchTarget),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        ),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

/// Quiet secondary action (retry, dismiss) in muted tones.
class LifeOsTextButton extends StatelessWidget {
  /// Creates the secondary action button.
  const LifeOsTextButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  /// Localized action label.
  final String label;

  /// Tap handler; `null` disables the button.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        minimumSize: const Size.fromHeight(LifeOSTokens.spaceTouchTarget),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}
