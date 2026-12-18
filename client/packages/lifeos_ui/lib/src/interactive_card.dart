import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Purposeful interactive surface with full hover/focus/pressed/selected/
/// disabled states, token overlays and a visible focus ring (Doc 01 §8).
///
/// Prefer this over wrapping every block in a plain card: use it only where
/// the whole surface is an action.
class LifeOsInteractiveCard extends StatefulWidget {
  /// Creates an interactive card.
  const LifeOsInteractiveCard({
    required this.child,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.enabled = true,
    this.padding = const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
    this.semanticsLabel,
    this.semanticsButton = true,
    this.borderRadius,
    super.key,
  });

  /// Card content.
  final Widget child;

  /// Tap handler.
  final VoidCallback? onTap;

  /// Long-press handler (context menu entry).
  final VoidCallback? onLongPress;

  /// Whether the card is selected.
  final bool selected;

  /// Whether interaction is enabled.
  final bool enabled;

  /// Inner padding.
  final EdgeInsetsGeometry padding;

  /// Explicit semantic label when the child text is not descriptive enough.
  final String? semanticsLabel;

  /// Whether to expose the button role to assistive tech.
  final bool semanticsButton;

  /// Optional radius override.
  final double? borderRadius;

  @override
  State<LifeOsInteractiveCard> createState() => _LifeOsInteractiveCardState();
}

class _LifeOsInteractiveCardState extends State<LifeOsInteractiveCard> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final interactive = widget.enabled && widget.onTap != null;
    final radius = BorderRadius.circular(
      widget.borderRadius ?? LifeOsTheme.cardRadius,
    );
    final base = widget.selected
        ? (dark
              ? LifeOSTokens.surfacesSelectedDark
              : LifeOSTokens.surfacesSelectedLight)
        : (dark
              ? LifeOSTokens.surfacesSurfaceDark
              : LifeOSTokens.surfacesSurfaceLight);
    final overlay = LifeOsTheme.primaryText(theme.brightness);
    var background = base;
    if (!widget.enabled) {
      background = dark
          ? LifeOSTokens.surfacesSunkenDark
          : LifeOSTokens.surfacesSunkenLight;
    } else if (_pressed) {
      background = Color.alphaBlend(
        overlay.withValues(alpha: LifeOSTokens.opacityPressed),
        base,
      );
    } else if (_hovered) {
      background = Color.alphaBlend(
        overlay.withValues(alpha: LifeOSTokens.opacityHover),
        base,
      );
    }
    final borderColor = _focused && interactive
        ? LifeOsTheme.focusRing(theme.brightness)
        : (dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight);
    final borderWidth = _focused && interactive ? 2.0 : 1.0;
    final duration = LifeOsMotion.fastOf(context);
    return Semantics(
      button: widget.semanticsButton && interactive,
      selected: widget.selected,
      enabled: widget.enabled,
      label: widget.semanticsLabel,
      child: AnimatedContainer(
        duration: duration,
        decoration: BoxDecoration(
          color: background,
          borderRadius: radius,
          border: Border.all(color: borderColor, width: borderWidth),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: interactive ? widget.onTap : null,
            onLongPress: widget.enabled ? widget.onLongPress : null,
            onFocusChange: (value) {
              if (_focused != value) setState(() => _focused = value);
            },
            onHighlightChanged: (value) {
              if (_pressed != value) setState(() => _pressed = value);
            },
            onHover: (value) {
              if (_hovered != value) setState(() => _hovered = value);
            },
            canRequestFocus: interactive,
            mouseCursor: interactive
                ? SystemMouseCursors.click
                : MouseCursor.defer,
            borderRadius: radius,
            hoverColor: theme.colorScheme.onSurface.withValues(alpha: 0),
            splashFactory: NoSplash.splashFactory,
            focusColor: theme.colorScheme.onSurface.withValues(alpha: 0),
            highlightColor: theme.colorScheme.onSurface.withValues(alpha: 0),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: widget.onTap != null
                    ? LifeOSTokens.spaceTouchTarget
                    : 0,
              ),
              child: Padding(padding: widget.padding, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
