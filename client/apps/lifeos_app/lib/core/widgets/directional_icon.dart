/// Directional icon for custom or asset icons that lack automatic mirroring.
///
/// Material's built-in directional icons (`Icons.arrow_back`,
/// `Icons.chevron_right`, `Icons.send_rounded`, …) set
/// `IconData.matchTextDirection = true`; the [Icon] widget already flips them
/// in RTL. Never wrap those in manual `isRtl ? Icons.x_left : Icons.x_right`
/// branches — that double-mirrors them. Use [DirectionalIcon] only for a
/// custom [IconData] or asset glyph that does not set `matchTextDirection`.
library;

import 'package:material_ui/material_ui.dart';

/// An icon that mirrors horizontally when the ambient [Directionality] is RTL.
///
/// [build] asserts that [icon] does not already set `matchTextDirection`, so
/// callers cannot accidentally double-mirror a built-in Material icon.
class DirectionalIcon extends StatelessWidget {
  /// Creates a directional icon.
  const DirectionalIcon(
    this.icon, {
    this.size,
    this.color,
    this.semanticLabel,
    this.textDirection,
    super.key,
  });

  /// The custom/asset icon glyph to mirror in RTL.
  final IconData icon;

  /// Icon size in logical pixels.
  final double? size;

  /// Icon color.
  final Color? color;

  /// Accessibility label for the icon.
  final String? semanticLabel;

  /// Text direction used for the icon's semantics, if any.
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    assert(
      !icon.matchTextDirection,
      'IconData already sets matchTextDirection; use Icon instead.',
    );
    final iconWidget = Icon(
      icon,
      size: size,
      color: color,
      semanticLabel: semanticLabel,
      textDirection: textDirection,
    );
    if (Directionality.of(context) != TextDirection.rtl) return iconWidget;
    return Transform.flip(flipX: true, child: iconWidget);
  }
}
