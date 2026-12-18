import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Sheet chrome: token surface, optional grab handle, drag-owned corners,
/// desktop max width and safe-area padding.
class LifeOsSheet extends StatelessWidget {
  /// Creates sheet content.
  const LifeOsSheet({
    required this.child,
    this.title,
    this.showHandle = true,
    this.padding = const EdgeInsetsDirectional.fromSTEB(
      LifeOSTokens.spaceMd,
      LifeOSTokens.spaceSm,
      LifeOSTokens.spaceMd,
      LifeOSTokens.spaceMd,
    ),
    this.surfaceColor,
    super.key,
  });

  /// Sheet content.
  final Widget child;

  /// Optional sheet heading.
  final String? title;

  /// Shows the grab handle at the top.
  final bool showHandle;

  /// Inner padding.
  final EdgeInsetsGeometry padding;

  /// Optional surface colour override (e.g. translucent popover material).
  final Color? surfaceColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final surface =
        surfaceColor ??
        (dark
            ? LifeOSTokens.surfacesSurfaceDark
            : LifeOSTokens.surfacesSurfaceLight);
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: LifeOSTokens.geometrySheetMaxWidthDesktop,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: const BorderRadiusDirectional.vertical(
              top: Radius.circular(LifeOSTokens.radiusSheet),
            ),
            border: Border.all(color: border),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: padding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showHandle)
                    Center(
                      child: Container(
                        width: LifeOSTokens.spaceXl,
                        height: LifeOSTokens.space2xs,
                        margin: const EdgeInsetsDirectional.only(
                          bottom: LifeOSTokens.spaceXs,
                        ),
                        decoration: BoxDecoration(
                          color: dark
                              ? LifeOSTokens.surfacesBorderSubtleDark
                              : LifeOSTokens.surfacesBorderSubtleLight,
                          borderRadius: BorderRadius.circular(
                            LifeOSTokens.radiusPill,
                          ),
                        ),
                      ),
                    ),
                  if (title != null) ...[
                    Semantics(
                      header: true,
                      child: Text(title!, style: theme.textTheme.titleLg),
                    ),
                    const SizedBox(height: LifeOSTokens.spaceSm),
                  ],
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Adaptive dialog body: bounded width, token surface, title/content/actions.
class LifeOsAdaptiveDialog extends StatelessWidget {
  /// Creates a dialog body.
  const LifeOsAdaptiveDialog({
    required this.title,
    required this.content,
    this.actions = const [],
    this.icon,
    super.key,
  });

  /// Localized title.
  final String title;

  /// Dialog content.
  final Widget content;

  /// Action buttons (last is the primary/confirm action).
  final List<Widget> actions;

  /// Optional leading icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: LifeOSTokens.geometryDialogMaxWidth,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark
              ? LifeOSTokens.surfacesSurfaceDark
              : LifeOSTokens.surfacesSurfaceLight,
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
          border: Border.all(
            color: dark
                ? LifeOSTokens.surfacesBorderSubtleDark
                : LifeOSTokens.surfacesBorderSubtleLight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      color: LifeOsTheme.secondaryText(theme.brightness),
                    ),
                    const SizedBox(width: LifeOSTokens.spaceXs),
                  ],
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: theme.textTheme.titleLg),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Flexible(
                child: SingleChildScrollView(child: content),
              ),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: LifeOSTokens.spaceMd),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: LifeOSTokens.spaceXs,
                  runSpacing: LifeOSTokens.spaceXs,
                  children: actions,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows [builder] as a centered dialog on tablet/desktop (≥600 dp) or a
/// bottom sheet on compact phones (Doc 01 §4 adaptive chrome).
Future<T?> showLifeOsAdaptiveDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final width = MediaQuery.sizeOf(context).width;
  if (width > LifeOSTokens.breakpointCompactMax) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (dialogContext) => Dialog(
        backgroundColor: surfaceColorWithOpacity(dialogContext),
        surfaceTintColor: surfaceColorWithOpacity(dialogContext),
        elevation: 0,
        insetPadding: const EdgeInsets.all(LifeOSTokens.spaceMd),
        child: builder(dialogContext),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: surfaceColorWithOpacity(context),
    barrierColor: LifeOSTokens.elevationShadow.withValues(
      alpha: LifeOSTokens.opacityScrim,
    ),
    builder: (sheetContext) => LifeOsSheet(
      child: Builder(builder: builder),
    ),
  );
}

/// Transparent dialog scaffolding colour (the dialog body paints its surface).
Color surfaceColorWithOpacity(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? LifeOSTokens.surfacesSurfaceDark.withValues(alpha: 0)
    : LifeOSTokens.surfacesSurfaceLight.withValues(alpha: 0);

/// Snack bar / toast with optional single action (e.g. Undo) and tone icon.
class LifeOsSnackBar extends SnackBar {
  /// Creates a token-styled snack bar.
  LifeOsSnackBar({
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    IconData? icon,
    Duration? duration,
    super.key,
  }) : super(
         duration:
             duration ??
             (actionLabel != null
                 ? const Duration(seconds: 6)
                 : const Duration(seconds: 4)),
         content: _LifeOsSnackBarContent(message: message, icon: icon),
         action: actionLabel == null
             ? null
             : SnackBarAction(
                 label: actionLabel,
                 onPressed: onAction ?? () {},
               ),
       );
}

class _LifeOsSnackBarContent extends StatelessWidget {
  const _LifeOsSnackBarContent({required this.message, this.icon});

  final String message;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = theme.brightness == Brightness.dark
        ? LifeOSTokens.textPrimaryDark
        : LifeOSTokens.surfacesSurfaceLight;
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: LifeOSTokens.spaceMd, color: foreground),
          const SizedBox(width: LifeOSTokens.spaceXs),
        ],
        Expanded(child: Text(message)),
      ],
    );
  }
}

/// Shows a token [LifeOsSnackBar] in the ambient [ScaffoldMessenger].
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showLifeOsSnackBar(
  BuildContext context, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
  IconData? icon,
}) {
  return ScaffoldMessenger.of(context).showSnackBar(
    LifeOsSnackBar(
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      icon: icon,
    ),
  );
}
