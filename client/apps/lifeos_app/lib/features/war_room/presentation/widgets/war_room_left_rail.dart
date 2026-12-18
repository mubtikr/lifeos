/// Grouped Strategy War Room left rail (T-W6-02, Doc 01 §6B-24).
///
/// Four groups in the Doc 01 order: REVIEW (Today, Weekly War Room), WORK
/// (Memory Timeline, ClickUp Workspaces), MODULES (Finance Ledger, Health &
/// Habits, Knowledge Library) and SYSTEM (Connectors & Settings, Grace Mode,
/// Memory Inspector, Export data, Delete account). The rail collapses to a
/// 48dp icon strip below 1280px or on demand. Every row has a hover state and
/// a 48dp minimum target; selection uses the Dawn Gold pillar tint (tokens
/// only — no hex, no magic numbers).
library;

import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_layout.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';
import 'package:lifeos_app/features/war_room/l10n/war_room_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One rail destination: either an in-canvas section or a module screen.
class _RailDestination {
  const _RailDestination({
    required this.icon,
    required this.label,
    this.section,
    this.module,
  });

  final IconData icon;
  final String label;
  final WarRoomSection? section;
  final WarRoomModule? module;
}

/// One labeled group of rail destinations.
class _RailGroup {
  const _RailGroup({required this.label, required this.destinations});

  final String label;
  final List<_RailDestination> destinations;
}

/// Left rail of the Strategy War Room.
class WarRoomLeftRail extends StatelessWidget {
  /// Creates the rail for the active [section].
  const WarRoomLeftRail({
    required this.section,
    required this.onSelectSection,
    required this.onOpenModule,
    this.collapsed = false,
    this.onToggleCollapsed,
    super.key,
  });

  /// The active in-canvas section.
  final WarRoomSection section;

  /// Called when an in-canvas section is selected.
  final ValueChanged<WarRoomSection> onSelectSection;

  /// Called when a module link is activated.
  final ValueChanged<WarRoomModule> onOpenModule;

  /// True when the rail renders as the collapsed icon strip.
  final bool collapsed;

  /// Collapses or expands the rail; hidden when null.
  final VoidCallback? onToggleCollapsed;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final groups = <_RailGroup>[
      _RailGroup(
        label: strings.groupReview,
        destinations: [
          _RailDestination(
            icon: Icons.wb_sunny_outlined,
            label: strings.today,
            section: WarRoomSection.today,
          ),
          _RailDestination(
            icon: Icons.calendar_view_week_outlined,
            label: strings.weeklyWarRoom,
            section: WarRoomSection.weeklyWarRoom,
          ),
        ],
      ),
      _RailGroup(
        label: strings.groupWork,
        destinations: [
          _RailDestination(
            icon: Icons.timeline_outlined,
            label: strings.memoryTimeline,
            section: WarRoomSection.memoryTimeline,
          ),
          _RailDestination(
            icon: Icons.checklist_outlined,
            label: strings.clickupWorkspaces,
            section: WarRoomSection.clickupWorkspaces,
          ),
        ],
      ),
      _RailGroup(
        label: strings.groupModules,
        destinations: [
          _RailDestination(
            icon: Icons.account_balance_wallet_outlined,
            label: strings.financeLedger,
            section: WarRoomSection.financeLedger,
            module: WarRoomModule.finance,
          ),
          _RailDestination(
            icon: Icons.favorite_border,
            label: strings.healthHabits,
            section: WarRoomSection.healthHabits,
            module: WarRoomModule.health,
          ),
          _RailDestination(
            icon: Icons.menu_book_outlined,
            label: strings.knowledgeLibrary,
            section: WarRoomSection.knowledgeLibrary,
            module: WarRoomModule.knowledge,
          ),
        ],
      ),
      _RailGroup(
        label: strings.groupSystem,
        destinations: [
          _RailDestination(
            icon: Icons.settings_outlined,
            label: strings.connectorsSettings,
            section: WarRoomSection.connectorsSettings,
            module: WarRoomModule.settings,
          ),
          _RailDestination(
            icon: Icons.favorite_outline,
            label: strings.graceMode,
            module: WarRoomModule.settings,
          ),
          _RailDestination(
            icon: Icons.manage_search_outlined,
            label: strings.memoryInspector,
            module: WarRoomModule.memoryInspector,
          ),
          _RailDestination(
            icon: Icons.file_download_outlined,
            label: strings.exportData,
            module: WarRoomModule.settings,
          ),
          _RailDestination(
            icon: Icons.delete_outline,
            label: strings.deleteAccount,
            module: WarRoomModule.settings,
          ),
        ],
      ),
    ];
    return Container(
      width: collapsed
          ? WarRoomLayout.collapsedRailWidth
          : WarRoomLayout.leftRailWidth,
      decoration: BoxDecoration(
        color: surfaceColor(context),
        border: BorderDirectional(end: BorderSide(color: borderColor(context))),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.all(
          collapsed ? LifeOSTokens.spaceXs : LifeOSTokens.spaceSm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _RailHeader(
              title: strings.title,
              collapsed: collapsed,
              toggleTooltip: collapsed
                  ? strings.expandRail
                  : strings.collapseRail,
              onToggleCollapsed: onToggleCollapsed,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            for (var g = 0; g < groups.length; g++) ...[
              if (g > 0)
                if (collapsed)
                  Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      vertical: LifeOSTokens.spaceXs / 2,
                    ),
                    child: Divider(height: 1, color: borderColor(context)),
                  )
                else
                  const SizedBox(height: LifeOSTokens.spaceXs),
              if (!collapsed)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: LifeOSTokens.spaceXs,
                    bottom: LifeOSTokens.spaceXs / 2,
                  ),
                  child: Text(
                    groups[g].label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: muted,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              for (final destination in groups[g].destinations)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    bottom: LifeOSTokens.spaceXs / 2,
                  ),
                  child: _RailRow(
                    icon: destination.icon,
                    label: destination.label,
                    selected:
                        destination.module == null &&
                        destination.section == section,
                    indented: false,
                    collapsed: collapsed,
                    onTap: () {
                      final module = destination.module;
                      if (module != null) {
                        onOpenModule(module);
                      } else {
                        onSelectSection(destination.section!);
                      }
                    },
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RailHeader extends StatelessWidget {
  const _RailHeader({
    required this.title,
    required this.collapsed,
    required this.toggleTooltip,
    required this.onToggleCollapsed,
  });

  final String title;
  final bool collapsed;
  final String toggleTooltip;
  final VoidCallback? onToggleCollapsed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final button = onToggleCollapsed == null
        ? null
        : IconButton(
            key: const ValueKey('war_room_rail_toggle'),
            tooltip: toggleTooltip,
            onPressed: onToggleCollapsed,
            icon: Icon(
              collapsed ? Icons.menu : Icons.menu_open,
              size: LifeOSTokens.spaceSm,
            ),
            color: LifeOsTheme.secondaryText(theme.brightness),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(
              minWidth: LifeOSTokens.spaceTouchTarget,
              minHeight: LifeOSTokens.spaceTouchTarget,
            ),
          );
    if (collapsed) {
      return Center(child: button);
    }
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
        ),
        if (button != null) button,
      ],
    );
  }
}

class _RailRow extends StatefulWidget {
  const _RailRow({
    required this.icon,
    required this.label,
    required this.selected,
    required this.indented,
    required this.collapsed,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool indented;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  State<_RailRow> createState() => _RailRowState();
}

class _RailRowState extends State<_RailRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final surface = _hovered
        ? elevatedColor(context)
        : widget.selected
        ? LifeOSTokens.pillarHighlight.withValues(
            alpha: LifeOSTokens.pillarTintAlpha,
          )
        : elevatedColor(context).withValues(alpha: 0);
    final foreground = widget.selected
        ? primaryTextColor(context)
        : LifeOsTheme.secondaryText(brightness);
    final icon = Icon(
      widget.icon,
      size: LifeOSTokens.spaceSm,
      color: widget.selected ? LifeOSTokens.pillarHighlight : foreground,
    );
    final row = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: Semantics(
        button: true,
        selected: widget.selected,
        label: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: LifeOSTokens.motionStandard,
            constraints: const BoxConstraints(
              minHeight: LifeOSTokens.spaceTouchTarget,
            ),
            padding: EdgeInsetsDirectional.only(
              start: widget.collapsed
                  ? 0
                  : widget.indented
                  ? LifeOSTokens.spaceMd
                  : LifeOSTokens.spaceXs,
              end: widget.collapsed ? 0 : LifeOSTokens.spaceXs,
              top: LifeOSTokens.spaceXs / 2,
              bottom: LifeOSTokens.spaceXs / 2,
            ),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(
                LifeOSTokens.radiusCardMacos,
              ),
            ),
            child: widget.collapsed
                ? Center(child: icon)
                : Row(
                    children: [
                      icon,
                      const SizedBox(width: LifeOSTokens.spaceXs),
                      Expanded(
                        child: Text(
                          widget.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: foreground,
                            fontWeight: widget.selected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
    if (!widget.collapsed) return row;
    return Tooltip(message: widget.label, child: row);
  }
}
