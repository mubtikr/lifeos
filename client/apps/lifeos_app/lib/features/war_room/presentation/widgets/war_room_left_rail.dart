/// 220px Strategy War Room left rail (TASK-405, Doc 01 §6B-24).
///
/// Eight sections in the Doc 01 order: Today, Weekly War Room, Memory
/// Timeline, ClickUp Workspaces (in-canvas) and Finance Ledger, Health &
/// Habits, Knowledge Library, Connectors & Settings (module links). Every row
/// has a hover state and a 48dp minimum target; selection uses the Dawn Gold
/// pillar tint (tokens only — no hex, no magic numbers).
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

/// Left rail of the Strategy War Room.
class WarRoomLeftRail extends StatelessWidget {
  /// Creates the rail for the active [section].
  const WarRoomLeftRail({
    required this.section,
    required this.onSelectSection,
    required this.onOpenModule,
    super.key,
  });

  /// The active in-canvas section.
  final WarRoomSection section;

  /// Called when an in-canvas section is selected.
  final ValueChanged<WarRoomSection> onSelectSection;

  /// Called when a module link is activated.
  final ValueChanged<WarRoomModule> onOpenModule;

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    final destinations = <_RailDestination>[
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
      _RailDestination(
        icon: Icons.settings_outlined,
        label: strings.connectorsSettings,
        section: WarRoomSection.connectorsSettings,
        module: WarRoomModule.settings,
      ),
    ];
    final settingsSubRows = <_RailDestination>[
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
        icon: Icons.cloud_download_outlined,
        label: strings.exportDeleteAccount,
        module: WarRoomModule.settings,
      ),
    ];
    return Container(
      width: WarRoomLayout.leftRailWidth,
      decoration: BoxDecoration(
        color: surfaceColor(context),
        border: BorderDirectional(
          end: BorderSide(color: borderColor(context)),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: LifeOSTokens.spaceXs,
                bottom: LifeOSTokens.spaceSm,
              ),
              child: Text(
                strings.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
            ),
            for (final destination in destinations)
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
            for (final subRow in settingsSubRows)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: LifeOSTokens.spaceXs / 2,
                ),
                child: _RailRow(
                  icon: subRow.icon,
                  label: subRow.label,
                  selected: false,
                  indented: true,
                  onTap: () => onOpenModule(subRow.module!),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RailRow extends StatefulWidget {
  const _RailRow({
    required this.icon,
    required this.label,
    required this.selected,
    required this.indented,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool indented;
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
    final surface = widget.selected
        ? LifeOSTokens.pillarHighlight.withValues(
            alpha: LifeOSTokens.pillarTintAlpha,
          )
        : _hovered
        ? elevatedColor(context)
        : elevatedColor(context).withValues(alpha: 0);
    final foreground = widget.selected
        ? primaryTextColor(context)
        : LifeOsTheme.secondaryText(brightness);
    return MouseRegion(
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
              start: widget.indented
                  ? LifeOSTokens.spaceMd
                  : LifeOSTokens.spaceXs,
              end: LifeOSTokens.spaceXs,
              top: LifeOSTokens.spaceXs / 2,
              bottom: LifeOSTokens.spaceXs / 2,
            ),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(
                LifeOSTokens.radiusCardMacos,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  widget.icon,
                  size: LifeOSTokens.spaceSm,
                  color: widget.selected
                      ? LifeOSTokens.pillarHighlight
                      : foreground,
                ),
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
  }
}
