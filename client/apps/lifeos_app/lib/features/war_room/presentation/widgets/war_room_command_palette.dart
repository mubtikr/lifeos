/// Command Palette for the Strategy War Room (T-W6-02, Doc 01 §8-10).
///
/// Grouped commands (Recent, Sections, Actions, Settings) with search over
/// labels/keywords, keyboard navigation (↑ ↓ Enter Esc), a highlighted-action
/// preview footer, shortcut keycaps, hover rows and 48dp targets. Opened and
/// closed by the screen's `⌘K` / `Ctrl+K` shortcut.
library;

import 'package:flutter/services.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_layout.dart';
import 'package:lifeos_app/features/war_room/l10n/war_room_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic group a palette action belongs to.
enum WarRoomPaletteGroup {
  /// Navigation destinations inside the Strategy Desk.
  sections,

  /// Real commands (views, refresh, review, layout toggles).
  actions,

  /// Module/settings destinations.
  settings,

  /// Recently chosen commands (rendered first when unfiltered).
  recent,
}

/// One palette entry (a section, command or module action).
class WarRoomPaletteAction {
  /// Creates a palette action.
  const WarRoomPaletteAction({
    required this.id,
    required this.label,
    required this.icon,
    this.group = WarRoomPaletteGroup.sections,
    this.keywords = const [],
    this.detail,
    this.shortcut,
  });

  /// Stable action id (`today`, `weekly`, `finance`, ...).
  final String id;

  /// Localized action label.
  final String label;

  /// Leading icon.
  final IconData icon;

  /// Group this action renders under.
  final WarRoomPaletteGroup group;

  /// Extra searchable terms (kept language-independent for discovery).
  final List<String> keywords;

  /// Optional preview detail rendered for the highlighted action.
  final String? detail;

  /// Optional shortcut keycap rendered on the row.
  final String? shortcut;
}

/// The Cmd+K / Ctrl+K command palette dialog.
class WarRoomCommandPalette extends StatefulWidget {
  /// Creates the palette.
  const WarRoomCommandPalette({
    required this.actions,
    required this.onSelected,
    required this.onDismiss,
    this.recentIds = const [],
    this.isMac = true,
    super.key,
  });

  /// All available actions.
  final List<WarRoomPaletteAction> actions;

  /// Called when an action is chosen.
  final ValueChanged<WarRoomPaletteAction> onSelected;

  /// Called on Esc or scrim tap.
  final VoidCallback onDismiss;

  /// Recently chosen action ids (most recent first).
  final List<String> recentIds;

  /// Whether keyboard hints render the Mac `⌘` glyph.
  final bool isMac;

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

  List<WarRoomPaletteAction> get _matching {
    final needle = _filter.trim().toLowerCase();
    if (needle.isEmpty) return widget.actions;
    return widget.actions.where((action) {
      if (action.label.toLowerCase().contains(needle)) return true;
      final detail = action.detail?.toLowerCase();
      if (detail != null && detail.contains(needle)) return true;
      return action.keywords.any((term) => term.toLowerCase().contains(needle));
    }).toList();
  }

  List<({WarRoomPaletteGroup group, List<WarRoomPaletteAction> actions})>
  get _groups {
    final needle = _filter.trim().toLowerCase();
    final recent = <WarRoomPaletteAction>[];
    if (needle.isEmpty && widget.recentIds.isNotEmpty) {
      for (final id in widget.recentIds) {
        for (final action in widget.actions) {
          if (action.id == id && !recent.any((entry) => entry.id == id)) {
            recent.add(action);
          }
        }
      }
    }
    final recentIds = {for (final action in recent) action.id};
    final matching = _matching;
    final groups =
        <({WarRoomPaletteGroup group, List<WarRoomPaletteAction> actions})>[];
    if (recent.isNotEmpty) {
      groups.add((
        group: WarRoomPaletteGroup.recent,
        actions: recent,
      ));
    }
    for (final group in const [
      WarRoomPaletteGroup.sections,
      WarRoomPaletteGroup.actions,
      WarRoomPaletteGroup.settings,
    ]) {
      final items = [
        for (final action in matching)
          if (action.group == group && !recentIds.contains(action.id)) action,
      ];
      if (items.isNotEmpty) {
        groups.add((group: group, actions: items));
      }
    }
    return groups;
  }

  List<WarRoomPaletteAction> get _visible => [
    for (final group in _groups) ...group.actions,
  ];

  void _choose(List<WarRoomPaletteAction> results) {
    if (results.isEmpty) return;
    final index = _highlighted.clamp(0, results.length - 1);
    widget.onSelected(results[index]);
  }

  String _groupLabel(WarRoomStrings strings, WarRoomPaletteGroup group) =>
      switch (group) {
        WarRoomPaletteGroup.sections => strings.paletteSections,
        WarRoomPaletteGroup.actions => strings.paletteActions,
        WarRoomPaletteGroup.settings => strings.paletteSettings,
        WarRoomPaletteGroup.recent => strings.paletteRecent,
      };

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final results = _visible;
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
    final strings = WarRoomStrings.of(context, isMac: widget.isMac);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final groups = _groups;
    final visible = _visible;
    final highlighted = visible.isEmpty
        ? null
        : visible[_highlighted.clamp(0, visible.length - 1)];
    final rows = <Widget>[];
    var rowIndex = 0;
    for (final group in groups) {
      rows.add(
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: LifeOSTokens.spaceXs,
            top: rowIndex == 0 ? 0 : LifeOSTokens.spaceXs / 2,
            bottom: LifeOSTokens.spaceXs / 2,
          ),
          child: Text(
            _groupLabel(strings, group.group),
            style: theme.textTheme.labelSmall?.copyWith(
              color: muted,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
            ),
          ),
        ),
      );
      for (final action in group.actions) {
        final index = rowIndex;
        rows.add(
          _PaletteRow(
            action: action,
            highlighted: index == _highlighted,
            onHover: () => setState(() => _highlighted = index),
            onTap: () => widget.onSelected(action),
          ),
        );
        rowIndex += 1;
      }
    }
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
                  _Keycap(label: strings.shortcutOpenPalette),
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
                onSubmitted: (_) => _choose(visible),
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
                child: rows.isEmpty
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
                    : ListView(
                        primary: false,
                        shrinkWrap: true,
                        children: rows,
                      ),
              ),
              if (highlighted != null) ...[
                const SizedBox(height: LifeOSTokens.spaceXs),
                _PalettePreview(
                  action: highlighted,
                  groupLabel: _groupLabel(strings, highlighted.group),
                ),
              ],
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

class _Keycap extends StatelessWidget {
  const _Keycap({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: elevatedColor(context),
        borderRadius: BorderRadius.circular(LifeOSTokens.spaceXs / 2),
        border: Border.all(color: borderColor(context)),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: 2,
        ),
        child: LifeOsTabularText(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
      ),
    );
  }
}

class _PalettePreview extends StatelessWidget {
  const _PalettePreview({required this.action, required this.groupLabel});

  final WarRoomPaletteAction action;
  final String groupLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final detail = action.detail;
    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
      decoration: BoxDecoration(
        color: elevatedColor(context),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
      ),
      child: Row(
        children: [
          Icon(
            action.icon,
            size: LifeOSTokens.spaceSm,
            color: LifeOSTokens.pillarHighlight,
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  groupLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (detail != null && detail.isNotEmpty)
                  Text(
                    detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: LifeOsTheme.secondaryText(theme.brightness),
                    ),
                  ),
              ],
            ),
          ),
          if (action.shortcut != null) _Keycap(label: action.shortcut!),
        ],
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
                if (widget.action.shortcut != null) ...[
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  _Keycap(label: widget.action.shortcut!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
