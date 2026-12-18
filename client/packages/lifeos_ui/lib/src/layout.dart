import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:lifeos_ui/src/numerals.dart';
import 'package:material_ui/material_ui.dart';

/// Responsive window classes from the token breakpoints (Doc 01 §8, P7).
enum LifeOsWindowClass {
  /// Phones (< 600 dp).
  compact,

  /// Tablets / narrow desktop windows (600–1023 dp).
  medium,

  /// Desktop (1024–1439 dp).
  expanded,

  /// Large desktop (≥ 1440 dp).
  large,
}

/// Convenience predicates for [LifeOsWindowClass].
extension LifeOsWindowClassX on LifeOsWindowClass {
  /// Phone-sized layout.
  bool get isCompact => this == LifeOsWindowClass.compact;

  /// Tablet-sized layout.
  bool get isMedium => this == LifeOsWindowClass.medium;

  /// Desktop-sized layout (expanded or large).
  bool get isDesktop =>
      this == LifeOsWindowClass.expanded || this == LifeOsWindowClass.large;

  /// Large desktop layout.
  bool get isLarge => this == LifeOsWindowClass.large;
}

/// Resolves the window class for a logical width using token breakpoints.
LifeOsWindowClass lifeOsWindowClassForWidth(double width) {
  if (width <= LifeOSTokens.breakpointCompactMax) {
    return LifeOsWindowClass.compact;
  }
  if (width <= LifeOSTokens.breakpointMediumMax) {
    return LifeOsWindowClass.medium;
  }
  if (width <= LifeOSTokens.breakpointExpandedMax) {
    return LifeOsWindowClass.expanded;
  }
  return LifeOsWindowClass.large;
}

/// Provides the active window class to the widget tree (injected at the app
/// root via `LifeOsWindowClassScope`; falls back to `MediaQuery` width).
class LifeOsWindowClassScope extends InheritedWidget {
  /// Creates a scope with an explicit [windowClass].
  const LifeOsWindowClassScope({
    required this.windowClass,
    required super.child,
    super.key,
  });

  /// The active window class.
  final LifeOsWindowClass windowClass;

  /// The nearest scope's class, or one derived from `MediaQuery.sizeOf`.
  static LifeOsWindowClass of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<LifeOsWindowClassScope>();
    if (scope != null) return scope.windowClass;
    return lifeOsWindowClassForWidth(MediaQuery.sizeOf(context).width);
  }

  @override
  bool updateShouldNotify(LifeOsWindowClassScope oldWidget) =>
      oldWidget.windowClass != windowClass;
}

/// Comfortable content max width per window class.
double lifeOsContentMaxWidthFor(LifeOsWindowClass windowClass) {
  switch (windowClass) {
    case LifeOsWindowClass.compact:
      return LifeOSTokens.geometryContentMaxPhone;
    case LifeOsWindowClass.medium:
      return LifeOSTokens.geometryContentMaxTablet;
    case LifeOsWindowClass.expanded:
    case LifeOsWindowClass.large:
      return LifeOSTokens.geometryContentMaxDesktop;
  }
}

/// Centers content in a readable column bounded by the window class.
class LifeOsContentColumn extends StatelessWidget {
  /// Creates a bounded content column.
  const LifeOsContentColumn({
    required this.child,
    this.maxWidth,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  /// Column content.
  final Widget child;

  /// Explicit max width; defaults to the window-class token value.
  final double? maxWidth;

  /// Outer padding applied inside the constraint.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final width =
        maxWidth ??
        lifeOsContentMaxWidthFor(LifeOsWindowClassScope.of(context));
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Token page scaffold with a calm app bar and bounded content column.
class LifeOsPageScaffold extends StatelessWidget {
  /// Creates a page scaffold.
  const LifeOsPageScaffold({
    required this.title,
    required this.body,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.floatingActionButton,
    this.maxWidth,
    this.padding = const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
    this.appBar,
    super.key,
  });

  /// Page title.
  final String title;

  /// Optional supporting subtitle.
  final String? subtitle;

  /// Optional leading action.
  final Widget? leading;

  /// App bar actions.
  final List<Widget> actions;

  /// Page body.
  final Widget body;

  /// Floating action button.
  final Widget? floatingActionButton;

  /// Optional max content width override.
  final double? maxWidth;

  /// Body padding.
  final EdgeInsetsGeometry padding;

  /// Optional custom app bar (overrides the default).
  final PreferredSizeWidget? appBar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final width =
        maxWidth ??
        lifeOsContentMaxWidthFor(LifeOsWindowClassScope.of(context));
    return Scaffold(
      appBar:
          appBar ??
          AppBar(
            leading: leading,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: theme.textTheme.titleLg),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySm?.copyWith(
                      color: LifeOsTheme.secondaryText(theme.brightness),
                    ),
                  ),
              ],
            ),
            actions: actions,
          ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: padding,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: width),
              child: body,
            ),
          ),
        ),
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}

/// Section heading with optional trailing action.
class LifeOsSectionHeader extends StatelessWidget {
  /// Creates a section header.
  const LifeOsSectionHeader({
    required this.title,
    this.subtitle,
    this.trailing,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  /// Section title.
  final String title;

  /// Optional supporting copy.
  final String? subtitle;

  /// Optional trailing widget.
  final Widget? trailing;

  /// Optional trailing action label.
  final String? actionLabel;

  /// Optional trailing action handler.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleLg),
              if (subtitle != null) ...[
                const SizedBox(height: LifeOSTokens.space2xs),
                Text(
                  subtitle!,
                  style: theme.textTheme.bodyMd?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
        if (actionLabel != null && onAction != null)
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(
                LifeOSTokens.spaceTouchTarget,
                LifeOSTokens.spaceTouchTarget,
              ),
            ),
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

/// Label/value pair row used by detail sections (tabular value).
class LifeOsDefinitionRow extends StatelessWidget {
  /// Creates a definition row.
  const LifeOsDefinitionRow({
    required this.label,
    required this.value,
    this.trailing,
    this.valueColor,
    super.key,
  });

  /// Localized label.
  final String label;

  /// Localized or formatted value.
  final String value;

  /// Optional trailing widget.
  final Widget? trailing;

  /// Optional value colour override.
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: LifeOSTokens.spaceXs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMd?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
          ),
          const SizedBox(width: LifeOSTokens.spaceSm),
          Flexible(
            child: LifeOsTabularText(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMd?.copyWith(
                color: valueColor ?? theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: LifeOSTokens.spaceXs),
            trailing!,
          ],
        ],
      ),
    );
  }
}
