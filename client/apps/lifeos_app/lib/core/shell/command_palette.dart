/// Global `⌘K` / `Ctrl+K` command palette (T-P7-04).
///
/// Lifts the War Room palette into the shell: a token-styled modal with search,
/// keyboard navigation (↑ ↓ Enter Esc), focus-trapped text field, 48dp rows,
/// hover/selected states and semantics labels. Every entry maps to a real
/// destination or action — no placeholder rows.
library;

import 'package:flutter/services.dart';
import 'package:lifeos_app/core/shell/shell_strings.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Which palette section a command renders under.
enum ShellCommandKind {
  /// Route or tab navigation.
  navigation,

  /// Shell action (quick capture, settings, ...).
  action,
}

/// One palette entry.
class ShellCommand {
  /// Creates a command.
  const ShellCommand({
    required this.id,
    required this.label,
    required this.icon,
    required this.kind,
    required this.onSelected,
    this.keywords = const [],
  });

  /// Stable command id (`tab_today`, `nav_finance`, `action_quick_capture`).
  final String id;

  /// Localized command label.
  final String label;

  /// Leading icon.
  final IconData icon;

  /// Section the command belongs to.
  final ShellCommandKind kind;

  /// Invoked after the palette closes.
  final VoidCallback onSelected;

  /// Extra localized search terms (e.g. the route path).
  final List<String> keywords;
}

/// Opens the global command palette as a modal dialog.
Future<void> showShellCommandPalette(
  BuildContext context, {
  required List<ShellCommand> commands,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: LifeOSTokens.opacityScrim),
    builder: (_) => ShellCommandPalette(commands: commands),
  );
}

/// The global command palette dialog body.
class ShellCommandPalette extends StatefulWidget {
  /// Creates the palette.
  const ShellCommandPalette({required this.commands, super.key});

  /// All available commands.
  final List<ShellCommand> commands;

  @override
  State<ShellCommandPalette> createState() => _ShellCommandPaletteState();
}

class _ShellCommandPaletteState extends State<ShellCommandPalette> {
  final TextEditingController _query = TextEditingController();
  final FocusNode _fieldFocus = FocusNode(debugLabel: 'ShellPaletteField');
  String _filter = '';
  int _highlighted = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fieldFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _fieldFocus.dispose();
    _query.dispose();
    super.dispose();
  }

  List<ShellCommand> get _filtered {
    final needle = _filter.trim().toLowerCase();
    if (needle.isEmpty) return widget.commands;
    return widget.commands.where((command) {
      if (command.label.toLowerCase().contains(needle)) return true;
      if (command.id.toLowerCase().contains(needle)) return true;
      return command.keywords.any(
        (keyword) => keyword.toLowerCase().contains(needle),
      );
    }).toList();
  }

  void _choose(List<ShellCommand> results) {
    if (results.isEmpty) return;
    final index = _highlighted.clamp(0, results.length - 1);
    final chosen = results[index];
    Navigator.of(context).pop();
    chosen.onSelected();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final results = _filtered;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown && results.isNotEmpty) {
      setState(() => _highlighted = (_highlighted + 1) % results.length);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp && results.isNotEmpty) {
      setState(
        () =>
            _highlighted = (_highlighted - 1 + results.length) % results.length,
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter && results.isNotEmpty) {
      _choose(results);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final strings = ShellStrings.of(context);
    final theme = Theme.of(context);
    final results = _filtered;
    return Dialog(
      backgroundColor: surfaceColor(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
      ),
      insetPadding: const EdgeInsets.all(LifeOSTokens.spaceMd),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: LifeOSTokens.geometryDialogMaxWidth,
          maxHeight: LifeOSTokens.geometryContentMaxDesktop,
        ),
        child: Focus(
          onKeyEvent: _onKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  LifeOSTokens.spaceSm,
                  LifeOSTokens.spaceSm,
                  LifeOSTokens.spaceSm,
                  LifeOSTokens.spaceXs,
                ),
                child: TextField(
                  controller: _query,
                  focusNode: _fieldFocus,
                  textInputAction: TextInputAction.search,
                  style: theme.textTheme.bodyMd,
                  decoration: InputDecoration(
                    hintText: strings.paletteHint,
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (value) => setState(() {
                    _filter = value;
                    _highlighted = 0;
                  }),
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: results.isEmpty
                    ? Padding(
                        padding: const EdgeInsetsDirectional.all(
                          LifeOSTokens.spaceLg,
                        ),
                        child: Text(
                          strings.paletteEmpty,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMd?.copyWith(
                            color: LifeOsTheme.mutedText(theme.brightness),
                          ),
                        ),
                      )
                    : _results(context, strings, theme, results),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _results(
    BuildContext context,
    ShellStrings strings,
    ThemeData theme,
    List<ShellCommand> results,
  ) {
    final children = <Widget>[];
    var index = 0;
    for (final kind in ShellCommandKind.values) {
      final group = results.where((command) => command.kind == kind).toList();
      if (group.isEmpty) continue;
      children.add(
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.space2xs,
          ),
          child: Text(
            kind == ShellCommandKind.navigation
                ? strings.paletteNavigation
                : strings.paletteActions,
            style: theme.textTheme.labelSm?.copyWith(
              color: LifeOsTheme.mutedText(theme.brightness),
            ),
          ),
        ),
      );
      for (final command in group) {
        final highlighted = index == _highlighted;
        children.add(
          _PaletteRow(
            command: command,
            highlighted: highlighted,
            onTap: () => _choose([command]),
            onHover: () => setState(() => _highlighted = index),
          ),
        );
        index += 1;
      }
    }
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsetsDirectional.only(
        bottom: LifeOSTokens.spaceXs,
      ),
      children: children,
    );
  }
}

class _PaletteRow extends StatelessWidget {
  const _PaletteRow({
    required this.command,
    required this.highlighted,
    required this.onTap,
    required this.onHover,
  });

  final ShellCommand command;
  final bool highlighted;
  final VoidCallback onTap;
  final VoidCallback onHover;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final background = highlighted
        ? Color.alphaBlend(
            LifeOsTheme.primaryText(theme.brightness).withValues(
              alpha: LifeOSTokens.opacityHover,
            ),
            surfaceColor(context),
          )
        : Colors.transparent;
    final radius = BorderRadius.circular(LifeOSTokens.radiusControl);
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: LifeOSTokens.spaceXs,
        vertical: LifeOSTokens.space3xs,
      ),
      child: Semantics(
        button: true,
        selected: highlighted,
        label: command.label,
        child: Material(
          color: background,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            onHover: (value) {
              if (value) onHover();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: LifeOSTokens.spaceTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: LifeOSTokens.spaceSm,
                  vertical: LifeOSTokens.spaceXs,
                ),
                child: Row(
                  children: [
                    Icon(
                      command.icon,
                      size: LifeOSTokens.spaceMd,
                      color: dark
                          ? LifeOSTokens.textPrimaryDark
                          : LifeOSTokens.textPrimaryLight,
                    ),
                    const SizedBox(width: LifeOSTokens.spaceSm),
                    Expanded(
                      child: Text(
                        command.label,
                        style: theme.textTheme.bodyMd?.copyWith(
                          color: highlighted
                              ? LifeOsTheme.primaryText(theme.brightness)
                              : LifeOsTheme.secondaryText(theme.brightness),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
