/// macOS 3-Column Strategy War Room screen (TASK-405, T-W6-02, Doc 01 §6B-24).
///
/// Layout contract: minimum content width 1024px; collapsible left rail
/// (220px / 64px auto below 1280px), flexible center Strategy Desk and
/// collapsible right inspector (320px / 48px). Mobile platforms show a calm
/// desktop-required gate with a way back to Pulse. Global shortcuts: `⌘K`
/// (macOS) / `Ctrl+K` (Windows) toggles the Command Palette on any face, Esc
/// dismisses it (Doc 01 §8-10). Every visual value references `LifeOSTokens`.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/finance/presentation/finance_deep_view_screen.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_deep_view_screen.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_deep_view_screen.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/memory_inspector_screen.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_app/features/war_room/application/war_room_controller.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_layout.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';
import 'package:lifeos_app/features/war_room/l10n/war_room_strings.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_center_canvas.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_command_palette.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_inspector.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_left_rail.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_min_width_notice.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Callback invoked when a rail item or palette action opens a module screen.
typedef WarRoomModuleHandler = void Function(
  BuildContext context,
  WarRoomModule module,
);

/// The Strategy War Room route (`/war-room`).
class WarRoomScreen extends ConsumerStatefulWidget {
  /// Creates the screen; [onOpenModule] is a test seam for module links.
  const WarRoomScreen({this.onOpenModule, super.key});

  /// Overrides module navigation (widget tests assert the chosen module).
  final WarRoomModuleHandler? onOpenModule;

  @override
  ConsumerState<WarRoomScreen> createState() => _WarRoomScreenState();
}

class _WarRoomScreenState extends ConsumerState<WarRoomScreen> {
  final FocusNode _screenFocus = FocusNode(debugLabel: 'WarRoomScreen');
  final List<String> _recentIds = [];

  static bool _isPaletteOpen(WarRoomState? state) =>
      state?.paletteOpen ?? false;

  @override
  void dispose() {
    _screenFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final caps = ref.watch(platformCapabilitiesProvider);
    final async = ref.watch(warRoomControllerProvider);
    final controller = ref.read(warRoomControllerProvider.notifier);
    // When the palette closes, hand keyboard focus back to the screen so
    // Cmd+K / Ctrl+K keeps working.
    ref.listen<AsyncValue<WarRoomState>>(warRoomControllerProvider, (
      previous,
      next,
    ) {
      if (_isPaletteOpen(previous?.value) && !_isPaletteOpen(next.value)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _screenFocus.requestFocus();
        });
      }
    });
    if (caps.isMobile) {
      return Scaffold(
        body: SafeArea(
          child: WarRoomDesktopGate(
            onBackToPulse: () => _backToPulse(context),
          ),
        ),
      );
    }
    final isMac = !caps.isWindowsDesktop;
    final strings = WarRoomStrings.of(context, isMac: isMac);
    final state = async.value;
    final section = state?.section ?? WarRoomSection.weeklyWarRoom;
    final paletteOpen = _isPaletteOpen(state);
    final populated = state is WarRoomPopulated ? state : null;
    final actions = _paletteActions(strings);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < WarRoomLayout.minWidth) {
          return Scaffold(
            body: SafeArea(
              child: WarRoomMinWidthNotice(
                onBackToPulse: () => _backToPulse(context),
              ),
            ),
          );
        }
        final narrow =
            constraints.maxWidth < WarRoomLayout.railAutoCollapseWidth;
        final manualRailCollapsed = populated?.railCollapsed ?? false;
        final railCollapsed = narrow
            ? !manualRailCollapsed
            : manualRailCollapsed;
        final canvasCollapsed = populated?.canvasCollapsed ?? false;
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
                _togglePalette(controller),
            const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
                _togglePalette(controller),
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                _dismissPalette(controller),
          },
          child: Focus(
            focusNode: _screenFocus,
            autofocus: true,
            child: Scaffold(
              body: Stack(
                children: [
                  Column(
                    children: [
                      _CommandBar(
                        strings: strings,
                        lastSyncedAt: populated?.lastSyncedAt,
                        onOpenPalette: () => controller.setPaletteOpen(
                          open: true,
                        ),
                        onRefresh: controller.refresh,
                      ),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            WarRoomLeftRail(
                              section: section,
                              onSelectSection: controller.selectSection,
                              onOpenModule: (module) =>
                                  _openModule(context, module),
                              collapsed: railCollapsed,
                              onToggleCollapsed: populated == null
                                  ? null
                                  : controller.toggleRail,
                            ),
                            Expanded(
                              child: canvasCollapsed
                                  ? _CollapsedCanvasStrip(
                                      strings: strings,
                                      onExpand: controller.toggleCanvas,
                                    )
                                  : WarRoomCenterCanvas(
                                      async: async,
                                      onRetry: controller.refresh,
                                      onLockHighlight: () => _openModule(
                                        context,
                                        WarRoomModule.today,
                                      ),
                                      onSelectViewMode: controller.setViewMode,
                                      onOpenDay: controller.openDay,
                                      onOpenLibrary: () => _openModule(
                                        context,
                                        WarRoomModule.knowledge,
                                      ),
                                      onConnectClickUp: () => _openModule(
                                        context,
                                        WarRoomModule.settings,
                                      ),
                                      onToggleCollapsed:
                                          controller.toggleCanvas,
                                      isMac: isMac,
                                    ),
                            ),
                            WarRoomInspector(
                              async: async,
                              onRetry: controller.refresh,
                              onRunReview: () =>
                                  unawaited(controller.runWeeklyReview()),
                              onRefreshBriefing: () =>
                                  unawaited(controller.refreshBriefing()),
                              onSelectTab: controller.setInspectorTab,
                              onToggleCollapsed: controller.toggleInspector,
                              onOpenLibrary: () => _openModule(
                                context,
                                WarRoomModule.knowledge,
                              ),
                              onOpenSettings: () => _openModule(
                                context,
                                WarRoomModule.settings,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (paletteOpen) ...[
                    Positioned.fill(
                      child: GestureDetector(
                        key: const ValueKey('war_room_palette_scrim'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => controller.setPaletteOpen(open: false),
                      ),
                    ),
                    Positioned.fill(
                      child: Align(
                        alignment: AlignmentDirectional.topCenter,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(
                            top: LifeOSTokens.spaceXl,
                            start: LifeOSTokens.spaceSm,
                            end: LifeOSTokens.spaceSm,
                          ),
                          child: WarRoomCommandPalette(
                            actions: actions,
                            recentIds: _recentIds,
                            isMac: isMac,
                            onSelected: (action) => _onPaletteAction(
                              context,
                              controller,
                              action,
                            ),
                            onDismiss: () =>
                                controller.setPaletteOpen(open: false),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _togglePalette(WarRoomController controller) {
    final current = ref.read(warRoomControllerProvider).value;
    controller.setPaletteOpen(open: !(current?.paletteOpen ?? false));
  }

  void _dismissPalette(WarRoomController controller) {
    final current = ref.read(warRoomControllerProvider).value;
    if (current != null && current.paletteOpen) {
      controller.setPaletteOpen(open: false);
    }
  }

  List<WarRoomPaletteAction> _paletteActions(WarRoomStrings strings) => [
    WarRoomPaletteAction(
      id: 'today',
      label: strings.actionToday,
      icon: Icons.wb_sunny_outlined,
      detail: strings.today,
      keywords: const ['today', 'day', 'highlight', 'timeline'],
    ),
    WarRoomPaletteAction(
      id: 'weekly',
      label: strings.actionWeekly,
      icon: Icons.calendar_view_week_outlined,
      detail: strings.weeklyWarRoom,
      keywords: const ['week', 'weekly', 'overview'],
    ),
    WarRoomPaletteAction(
      id: 'memory',
      label: strings.actionMemory,
      icon: Icons.timeline_outlined,
      detail: strings.memoryTimeline,
      keywords: const ['memory', 'notes', 'timeline'],
    ),
    WarRoomPaletteAction(
      id: 'clickup',
      label: strings.actionClickup,
      icon: Icons.checklist_outlined,
      detail: strings.clickupWorkspaces,
      keywords: const ['clickup', 'tasks', 'workspaces'],
    ),
    WarRoomPaletteAction(
      id: 'day_view',
      label: strings.actionDayView,
      icon: Icons.view_day_outlined,
      group: WarRoomPaletteGroup.actions,
      detail: strings.detailDayGrid,
      keywords: const ['day', 'grid', 'today', 'timeline'],
    ),
    WarRoomPaletteAction(
      id: 'week_view',
      label: strings.actionWeekView,
      icon: Icons.calendar_view_week_outlined,
      group: WarRoomPaletteGroup.actions,
      detail: strings.detailWeekChart,
      keywords: const ['week', 'chart', 'bars', 'minutes'],
    ),
    WarRoomPaletteAction(
      id: 'refresh',
      label: strings.actionRefresh,
      icon: Icons.refresh_outlined,
      group: WarRoomPaletteGroup.actions,
      detail: strings.detailRefresh,
      keywords: const ['refresh', 'reload', 'sync'],
    ),
    WarRoomPaletteAction(
      id: 'run_review',
      label: strings.actionRunReview,
      icon: Icons.rate_review_outlined,
      group: WarRoomPaletteGroup.actions,
      detail: strings.detailRunReview,
      keywords: const ['review', 'weekly', 'strategy'],
    ),
    WarRoomPaletteAction(
      id: 'refresh_briefing',
      label: strings.actionRefreshBriefing,
      icon: Icons.auto_awesome_outlined,
      group: WarRoomPaletteGroup.actions,
      detail: strings.detailRefreshBriefing,
      keywords: const ['briefing', 'assistant', 'ai'],
    ),
    WarRoomPaletteAction(
      id: 'open_proposals',
      label: strings.actionOpenProposals,
      icon: Icons.event_available_outlined,
      group: WarRoomPaletteGroup.actions,
      detail: strings.detailOpenProposals,
      keywords: const ['proposals', 'supervisor', 'schedule'],
    ),
    WarRoomPaletteAction(
      id: 'open_review',
      label: strings.actionOpenReview,
      icon: Icons.assignment_outlined,
      group: WarRoomPaletteGroup.actions,
      detail: strings.detailOpenReview,
      keywords: const ['review', 'card', 'insights'],
    ),
    WarRoomPaletteAction(
      id: 'toggle_inspector',
      label: strings.actionToggleInspector,
      icon: Icons.view_sidebar_outlined,
      group: WarRoomPaletteGroup.actions,
      detail: strings.detailToggleInspector,
      keywords: const ['inspector', 'assistant', 'collapse', 'expand'],
    ),
    WarRoomPaletteAction(
      id: 'toggle_rail',
      label: strings.actionToggleRail,
      icon: Icons.menu_open,
      group: WarRoomPaletteGroup.actions,
      detail: strings.detailToggleRail,
      keywords: const ['rail', 'navigation', 'collapse', 'expand'],
    ),
    WarRoomPaletteAction(
      id: 'toggle_canvas',
      label: strings.actionToggleCanvas,
      icon: Icons.unfold_less_outlined,
      group: WarRoomPaletteGroup.actions,
      detail: strings.detailToggleCanvas,
      keywords: const ['canvas', 'desk', 'collapse', 'expand'],
    ),
    WarRoomPaletteAction(
      id: 'finance',
      label: strings.actionFinance,
      icon: Icons.account_balance_wallet_outlined,
      group: WarRoomPaletteGroup.settings,
      detail: strings.financeLedger,
      keywords: const ['finance', 'money', 'ledger'],
    ),
    WarRoomPaletteAction(
      id: 'health',
      label: strings.actionHealth,
      icon: Icons.favorite_border,
      group: WarRoomPaletteGroup.settings,
      detail: strings.healthHabits,
      keywords: const ['health', 'habits', 'prayer'],
    ),
    WarRoomPaletteAction(
      id: 'knowledge',
      label: strings.actionKnowledge,
      icon: Icons.menu_book_outlined,
      group: WarRoomPaletteGroup.settings,
      detail: strings.knowledgeLibrary,
      keywords: const ['knowledge', 'library', 'books', 'notes'],
    ),
    WarRoomPaletteAction(
      id: 'settings',
      label: strings.actionSettings,
      icon: Icons.settings_outlined,
      group: WarRoomPaletteGroup.settings,
      detail: strings.connectorsSettings,
      keywords: const ['settings', 'connectors', 'integrations'],
    ),
    WarRoomPaletteAction(
      id: 'memory_inspector',
      label: strings.actionMemoryInspector,
      icon: Icons.manage_search_outlined,
      group: WarRoomPaletteGroup.settings,
      detail: strings.memoryInspector,
      keywords: const ['memory', 'inspector', 'facts'],
    ),
  ];

  void _rememberAction(String id) {
    _recentIds
      ..remove(id)
      ..insert(0, id);
    if (_recentIds.length > 4) {
      _recentIds.removeRange(4, _recentIds.length);
    }
  }

  void _onPaletteAction(
    BuildContext context,
    WarRoomController controller,
    WarRoomPaletteAction action,
  ) {
    _rememberAction(action.id);
    controller.setPaletteOpen(open: false);
    final current = ref.read(warRoomControllerProvider).value;
    switch (action.id) {
      case 'today':
        controller.selectSection(WarRoomSection.today);
      case 'weekly':
        controller.selectSection(WarRoomSection.weeklyWarRoom);
      case 'memory':
        controller.selectSection(WarRoomSection.memoryTimeline);
      case 'clickup':
        controller.selectSection(WarRoomSection.clickupWorkspaces);
      case 'day_view':
        controller.setViewMode(WarRoomViewMode.day);
      case 'week_view':
        controller.setViewMode(WarRoomViewMode.week);
      case 'refresh':
        unawaited(controller.refresh());
      case 'run_review':
        if (current is WarRoomPopulated) {
          controller.setInspectorTab(WarRoomInspectorTab.review);
          unawaited(controller.runWeeklyReview());
        }
      case 'refresh_briefing':
        if (current is WarRoomPopulated) {
          controller.setInspectorTab(WarRoomInspectorTab.assistant);
          unawaited(controller.refreshBriefing());
        }
      case 'open_proposals':
        controller.setInspectorTab(WarRoomInspectorTab.proposals);
      case 'open_review':
        controller.setInspectorTab(WarRoomInspectorTab.review);
      case 'toggle_inspector':
        controller.toggleInspector();
      case 'toggle_rail':
        controller.toggleRail();
      case 'toggle_canvas':
        controller.toggleCanvas();
      case 'finance':
        _openModule(context, WarRoomModule.finance);
      case 'health':
        _openModule(context, WarRoomModule.health);
      case 'knowledge':
        _openModule(context, WarRoomModule.knowledge);
      case 'settings':
        _openModule(context, WarRoomModule.settings);
      case 'memory_inspector':
        _openModule(context, WarRoomModule.memoryInspector);
    }
  }

  void _openModule(BuildContext context, WarRoomModule module) {
    final handler = widget.onOpenModule;
    if (handler != null) {
      handler(context, module);
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    switch (module) {
      case WarRoomModule.today:
        router.go('/');
      case WarRoomModule.finance:
        router.go(FinanceDeepViewScreen.routePath);
      case WarRoomModule.health:
        router.go(HealthDeepViewScreen.routePath);
      case WarRoomModule.knowledge:
        router.go(KnowledgeDeepViewScreen.routePath);
      case WarRoomModule.settings:
        router.go('/settings');
      case WarRoomModule.memoryInspector:
        router.go(MemoryInspectorScreen.routePath);
    }
  }

  void _backToPulse(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/');
      return;
    }
    final navigator = Navigator.maybeOf(context);
    if (navigator != null && navigator.canPop()) navigator.pop();
  }
}

class _CommandBar extends StatelessWidget {
  const _CommandBar({
    required this.strings,
    required this.lastSyncedAt,
    required this.onOpenPalette,
    required this.onRefresh,
  });

  final WarRoomStrings strings;
  final DateTime? lastSyncedAt;
  final VoidCallback onOpenPalette;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final synced = lastSyncedAt;
    return Container(
      constraints: const BoxConstraints(
        minHeight: LifeOSTokens.spaceTouchTarget,
      ),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: LifeOSTokens.spaceSm,
        vertical: LifeOSTokens.spaceXs / 2,
      ),
      decoration: BoxDecoration(
        color: surfaceColor(context),
        border: BorderDirectional(
          bottom: BorderSide(color: borderColor(context)),
        ),
      ),
      child: Row(
        children: [
          TextButton.icon(
            key: const ValueKey('war_room_palette_trigger'),
            onPressed: onOpenPalette,
            icon: const Icon(Icons.search, size: LifeOSTokens.spaceSm),
            label: Text(strings.paletteTrigger),
            style: TextButton.styleFrom(
              foregroundColor: primaryTextColor(context),
              minimumSize: const Size(
                LifeOSTokens.spaceTouchTarget,
                LifeOSTokens.spaceTouchTarget,
              ),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceXs,
              ),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
          ),
          const Spacer(),
          if (synced != null)
            Flexible(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: LifeOSTokens.spaceSm,
                ),
                child: LifeOsTabularText(
                  strings.lastSynced(strings.syncTime(synced)),
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(color: muted),
                ),
              ),
            ),
          IconButton(
            key: const ValueKey('war_room_refresh'),
            tooltip: strings.refresh,
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh, size: LifeOSTokens.spaceSm),
            color: LifeOsTheme.secondaryText(theme.brightness),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(
              minWidth: LifeOSTokens.spaceTouchTarget,
              minHeight: LifeOSTokens.spaceTouchTarget,
            ),
          ),
        ],
      ),
    );
  }
}

class _CollapsedCanvasStrip extends StatelessWidget {
  const _CollapsedCanvasStrip({
    required this.strings,
    required this.onExpand,
  });

  final WarRoomStrings strings;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: surfaceColor(context),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: const ValueKey('war_room_canvas_toggle'),
              tooltip: strings.expandCanvas,
              onPressed: onExpand,
              icon: const Icon(
                Icons.unfold_more_outlined,
                size: LifeOSTokens.spaceSm,
              ),
              color: LifeOsTheme.secondaryText(theme.brightness),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(
                minWidth: LifeOSTokens.spaceTouchTarget,
                minHeight: LifeOSTokens.spaceTouchTarget,
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.expandCanvas,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: LifeOsTheme.mutedText(theme.brightness),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
