/// Adaptive editor container: a bottom sheet on compact widths and a centered
/// dialog on desktop (T-W5-02 desktop/mobile adaptation).
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Shows [child] as a desktop dialog or a mobile bottom sheet.
Future<void> showFutureSelfEditor(BuildContext context, Widget child) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= 720) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(LifeOSTokens.spaceLg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
          child: child,
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final insets = MediaQuery.viewInsetsOf(sheetContext);
      final height = MediaQuery.sizeOf(sheetContext).height;
      return Padding(
        padding: EdgeInsetsDirectional.only(bottom: insets.bottom),
        child: Material(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(LifeOSTokens.radiusSheet),
          ),
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: height * 0.9),
              child: child,
            ),
          ),
        ),
      );
    },
  );
}

/// Shared form scaffold used by the North Star and Goal Tree editors.
class EditorSheetScaffold extends StatelessWidget {
  /// Creates the editor scaffold.
  const EditorSheetScaffold({
    required this.title,
    required this.closeLabel,
    required this.children,
    required this.footer,
    super.key,
  });

  /// Sheet title.
  final String title;

  /// Accessible close tooltip.
  final String closeLabel;

  /// Scrollable form fields.
  final List<Widget> children;

  /// Pinned action row.
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceMd,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceXs,
            LifeOSTokens.spaceXs,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(title, style: theme.textTheme.titleMedium),
              ),
              SizedBox(
                width: LifeOSTokens.spaceTouchTarget,
                height: LifeOSTokens.spaceTouchTarget,
                child: IconButton(
                  tooltip: closeLabel,
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              LifeOSTokens.spaceMd,
              LifeOSTokens.spaceXs,
              LifeOSTokens.spaceMd,
              LifeOSTokens.spaceMd,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceMd,
            LifeOSTokens.spaceXs,
            LifeOSTokens.spaceMd,
            LifeOSTokens.spaceMd,
          ),
          child: footer,
        ),
      ],
    );
  }
}

/// Token-styled text-field decoration shared by the editors.
InputDecoration editorFieldDecoration(BuildContext context, {String? hint}) {
  final theme = Theme.of(context);
  return InputDecoration(
    hintText: hint,
    isDense: true,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
      borderSide: BorderSide(
        color: theme.brightness == Brightness.dark
            ? LifeOSTokens.surfacesBorderSubtleDark
            : LifeOSTokens.surfacesBorderSubtleLight,
      ),
    ),
  );
}
