import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Calm surface container used for every top-level card.
class LifeOsCard extends StatelessWidget {
  /// Creates a card around [child] with token padding.
  const LifeOsCard({required this.child, this.padding, super.key});

  /// Card content.
  final Widget child;

  /// Overrides the default token padding.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark
            ? LifeOSTokens.surfacesSurfaceDark
            : LifeOSTokens.surfacesSurfaceLight,
        borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
        border: Border.all(
          color: dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight,
        ),
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(LifeOSTokens.spaceMd),
        child: child,
      ),
    );
  }
}
