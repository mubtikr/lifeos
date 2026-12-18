/// Adaptive modal chrome shared by every Knowledge sheet (Chapter 5 §2.1/§8):
/// a bottom sheet with a drag handle on phones and a centered dialog on
/// desktop widths, with shared surface, safe-area, keyboard insets and a
/// scrollable body.
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Width at which sheets become centered dialogs.
const double knowledgeDialogBreakpoint = 720;

/// Opens an adaptive Knowledge modal using [builder].
Future<T?> showKnowledgeSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= knowledgeDialogBreakpoint) {
    return showDialog<T>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(LifeOSTokens.spaceLg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: KnowledgeSheetSurface(
            roundedAll: true,
            child: Builder(builder: builder),
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => KnowledgeSheetSurface(
      child: Builder(builder: builder),
    ),
  );
}

/// Shared surface for Knowledge sheet bodies.
class KnowledgeSheetSurface extends StatelessWidget {
  /// Creates a sheet surface around [child].
  const KnowledgeSheetSurface({
    required this.child,
    this.roundedAll = false,
    super.key,
  });

  /// Scrollable body content.
  final Widget child;

  /// Rounds all corners (dialog variant) instead of only the top corners.
  final bool roundedAll;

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
    final borderRadius = roundedAll
        ? BorderRadius.circular(LifeOsTheme.cardRadius)
        : const BorderRadiusDirectional.vertical(
            top: Radius.circular(LifeOSTokens.radiusSheet),
          );
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    return Material(
      color: surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: BorderSide(color: border),
      ),
      child: SafeArea(
        top: roundedAll,
        bottom: !roundedAll,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceSm,
            roundedAll ? LifeOSTokens.spaceSm : LifeOSTokens.spaceXs,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm + viewInsets,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!roundedAll) ...[
                  Center(
                    child: ExcludeSemantics(
                      child: Container(
                        width: LifeOSTokens.spaceXl,
                        height: 4,
                        decoration: BoxDecoration(
                          color: border,
                          borderRadius: BorderRadius.circular(
                            LifeOSTokens.spaceXs,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: LifeOSTokens.spaceSm),
                ],
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
