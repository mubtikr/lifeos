/// Adaptive Finance sheet/dialog presentation helpers (Chapter 2 §4.2).
///
/// Compact/medium widths present bottom sheets; expanded desktop widths
/// present centred dialogs instead of full-width bottom sheets (Doc 09 UI
/// routing, Chapter 2 desktop master-detail guidance).
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Width at which sheets become dialogs (matches the expanded window class).
const double financeExpandedBreakpoint = 1000;

/// Compact breakpoint.
const double financeCompactBreakpoint = 600;

/// Presents [builder] as a bottom sheet on compact/medium and a centred
/// dialog on expanded desktop widths.
Future<T?> showFinanceSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= financeExpandedBreakpoint) {
    return showDialog<T>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        ),
        insetPadding: const EdgeInsets.all(LifeOSTokens.spaceMd),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 540,
            maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.88,
          ),
          child: builder(dialogContext),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: builder,
  );
}

/// Presents a calm destructive confirmation dialog (adaptive-safe on all
/// widths; `AlertDialog` already bounds itself on desktop).
Future<bool> showFinanceConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = true,
}) async {
  final theme = Theme.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: theme.brightness == Brightness.dark
          ? LifeOSTokens.surfacesSurfaceDark
          : LifeOSTokens.surfacesSurfaceLight,
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(cancelLabel),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(
            foregroundColor: destructive
                ? LifeOSTokens.statusUrgent
                : LifeOSTokens.pillarFinance,
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Shows a compact feedback snackbar (with an optional Undo action).
void showFinanceSnack(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  showFinanceMessengerSnack(
    ScaffoldMessenger.maybeOf(context),
    message,
    actionLabel: actionLabel,
    onAction: onAction,
  );
}

/// Shows a snackbar on a captured [ScaffoldMessengerState]; useful when a
/// sheet pops before reporting its outcome.
void showFinanceMessengerSnack(
  ScaffoldMessengerState? messenger,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        action: actionLabel == null || onAction == null
            ? null
            : SnackBarAction(label: actionLabel, onPressed: onAction),
      ),
    );
}

/// Shared sheet surface wrapper (token surface, rounded, scroll-safe).
class FinanceSheetFrame extends StatelessWidget {
  /// Creates the sheet frame.
  const FinanceSheetFrame({
    required this.title,
    required this.children,
    this.onClose,
    this.closeTooltip,
    this.trailing,
    this.showGrabber = true,
    super.key,
  });

  /// Sheet heading.
  final String title;

  /// Body widgets.
  final List<Widget> children;

  /// Close button handler; omitted on persistent forms without close.
  final VoidCallback? onClose;

  /// Close button tooltip.
  final String? closeTooltip;

  /// Optional trailing header widget (e.g. progress counter).
  final Widget? trailing;

  /// Whether to render the drag-handle pill (bottom sheet affordance).
  final bool showGrabber;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final surface = dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final showHandle =
        showGrabber &&
        MediaQuery.sizeOf(context).width < financeExpandedBreakpoint;
    return Material(
      color: surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsetsDirectional.fromSTEB(
              LifeOSTokens.spaceSm,
              LifeOSTokens.spaceXs,
              LifeOSTokens.spaceSm,
              LifeOSTokens.spaceMd + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showHandle)
                  Center(
                    child: Container(
                      width: LifeOSTokens.spaceXl,
                      height: LifeOSTokens.spaceXs / 2,
                      decoration: BoxDecoration(
                        color: border,
                        borderRadius: BorderRadius.circular(
                          LifeOSTokens.radiusSheet,
                        ),
                      ),
                    ),
                  ),
                if (showHandle) const SizedBox(height: LifeOSTokens.spaceXs),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: LifeOSTokens.spaceXs),
                      trailing!,
                    ],
                    if (onClose != null) ...[
                      const SizedBox(width: LifeOSTokens.spaceXs),
                      IconButton(
                        tooltip: closeTooltip,
                        onPressed: onClose,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
