/// Cmd+K Command Palette for the Strategy War Room (TASK-405, Doc 01 §8-10).
///
/// The first command palette in the client: a token-styled modal card with
/// search, keyboard navigation (↑ ↓ Enter Esc), hover rows and 48dp targets.
/// Opened/closed by the screen's `SingleActivator(meta + K)` shortcut.
library;

import 'package:flutter/services.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_layout.dart';
import 'package:lifeos_app/features/war_room/l10n/war_room_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One palette entry (a rail section or a module action).
class WarRoomPaletteAction {
  /// Creates a palette action.
  const WarRoomPaletteAction({
    required this.id,
    required this.label,
    required this.icon,
  });

  /// Stable action id (`today`, `weekly`, `finance`, ...).
  final String id;

  /// Localized action label.
  final String label;

  /// Leading icon.
  final IconData icon;
}

/// The Cmd+K command palette dialog.
class WarRoomCommandPalette extends StatefulWidget {
  /// Creates the palette.
  const WarRoomCommandPalette({
    required this.actions,
    required this.onSelected,
    required this.onDismiss,
    super.key,
  });

  /// All available actions.
  final List<WarRoomPaletteAction> actions;

  /// Called when an action is chosen.
  final ValueChanged<WarRoomPaletteAction> onSelected;

  /// Called on Esc or scrim tap.
  final VoidCallback onDismiss;

  @override
  State<WarRoomCommandPalette> createState() => _WarRoomCommandPaletteState();
}

class _WarRoomCommandPaletteState extends State<WarRoomCommandPalette> {
  final TextEditingController _query = TextEditingController();
  final FocusNode _fieldFocus = FocusNode(debugLabel: 'WarRoomPaletteField');
  String _filter = '';
  int _highlighted = 0;

  @override
  void initState() {
    super.initState();
    // The screen's Focus(autofocus) already owns focus, so the TextField's
    // own autofocus is not honored; request it explicitly once mounted.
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

  List<WarRoomPaletteAction> get _filtered {
    final needle = _filter.trim().toLowerCase();
    if (needle.isEmpty) return widget.actions;
    return widget.actions
        .where(
          (action) => action.label.toLowerCase().contains(needle),
        )
        .toList();
  }

  void _choose(List<WarRoomPaletteAction> results) {
    if (results.isEmpty) return;
    final index = _highlighted.clamp(0, results.length - 1);
    widget.onSelected(results[index]);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final results = _filtered;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      widget.onDismiss();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown && results.isNotEmpty) {
      setState(() {
        _highlighted = (_highlighted + 1) % results.length;
      });
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp && results.isNotEmpty) {
      setState(() {
        _highlighted = (_highlighted - 1 + results.length) % results.length;
      });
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
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final results = _filtered;
    return Focus(
      onKeyEvent: _onKey,
      child: SizedBox(
        width: WarRoomLayout.paletteWidth,
        child: LifeOsSurface(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.keyboard_command_key_outlined,
                    size: LifeOSTokens.spaceSm,
                    color: LifeOSTokens.pillarHighlight,
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: Text(
                      strings.paletteTitle,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              TextField(
                controller: _query,
                focusNode: _fieldFocus,
                autofocus: true,
                onChanged: (value) => setState(() {
                  _filter = value;
                  _highlighted = 0;
                }),
                onSubmitted: (_) => _choose(results),
                style: theme.textTheme.bodyMedium,
                decoration: InputDecoration(
                  hintText: strings.paletteSearchHint,
                  hintStyle: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  prefixIcon: const Icon(
                    Icons.search,
                    size: LifeOSTokens.spaceSm,
                    color: LifeOSTokens.pillarHighlight,
                  ),
                  isDense: true,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      LifeOSTokens.radiusCardMacos,
                    ),
                    borderSide: BorderSide(color: borderColor(context)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      LifeOSTokens.radiusCardMacos,
                    ),
                    borderSide: const BorderSide(
                      color: LifeOSTokens.pillarHighlight,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxHeight: WarRoomLayout.paletteListHeight,
                ),
                child: results.isEmpty
                    ? Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          vertical: LifeOSTokens.spaceSm,
                        ),
                        child: Text(
                          strings.paletteEmpty,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: muted,
                          ),
                        ),
                      )
                    : ListView.builder(
                        primary: false,
                        shrinkWrap: true,
                        itemCount: results.length,
                        itemBuilder: (context, index) => _PaletteRow(
                          action: results[index],
                          highlighted: index == _highlighted,
                          onHover: () => setState(() => _highlighted = index),
                          onTap: () => widget.onSelected(results[index]),
                        ),
                      ),
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                strings.paletteDismissHint,
                style: theme.textTheme.labelSmall?.copyWith(color: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaletteRow extends StatefulWidget {
  const _PaletteRow({
    required this.action,
    required this.highlighted,
    required this.onHover,
    required this.onTap,
  });

  final WarRoomPaletteAction action;
  final bool highlighted;
  final VoidCallback onHover;
  final VoidCallback onTap;

  @override
  State<_PaletteRow> createState() => _PaletteRowState();
}

class _PaletteRowState extends State<_PaletteRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = widget.highlighted || _hovered;
    return MouseRegion(
      onEnter: (_) {
        setState(() => _hovered = true);
        widget.onHover();
      },
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Semantics(
          button: true,
          selected: widget.highlighted,
          label: widget.action.label,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: LifeOSTokens.spaceTouchTarget,
            ),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: LifeOSTokens.spaceXs,
              vertical: LifeOSTokens.spaceXs / 2,
            ),
            decoration: BoxDecoration(
              color: active
                  ? elevatedColor(context)
                  : elevatedColor(context).withValues(alpha: 0),
              borderRadius: BorderRadius.circular(
                LifeOSTokens.radiusCardMacos,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  widget.action.icon,
                  size: LifeOSTokens.spaceSm,
                  color: LifeOSTokens.pillarHighlight,
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: Text(
                    widget.action.label,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
