/// The global shell: per-tab routes, window-class layout, desktop sidebar,
/// command palette, shortcuts and quick capture (TASK-103B, D1; T-P7-04;
/// Doc 01 §5-9..13).
///
/// Phone keeps the four-tab bottom bar; desktop window classes swap to a
/// grouped collapsible sidebar (≥ 1024 dp) or a navigation rail (narrower
/// desktop windows) — never a stretched phone shell. Each tab owns a route
/// (`/today`, `/horizon`, `/pulse`, `/future-self`) so deep links, back and
/// state survive; the shell still works standalone in widget tests without a
/// router.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/core/router/route_catalog.dart';
import 'package:lifeos_app/core/shell/app_sidebar.dart';
import 'package:lifeos_app/core/shell/command_palette.dart';
import 'package:lifeos_app/core/shell/shell_strings.dart';
import 'package:lifeos_app/features/future_self/presentation/future_self_screen.dart';
import 'package:lifeos_app/features/horizon/presentation/horizon_screen.dart';
import 'package:lifeos_app/features/pulse/presentation/pulse_hub_screen.dart';
import 'package:lifeos_app/features/today/presentation/today_screen.dart';
import 'package:lifeos_app/features/today/presentation/widgets/quick_capture_fab.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Native menu-bar → Flutter shell bridge (macOS `MainMenu.xib`).
const MethodChannel shellMenuChannel = MethodChannel('lifeos/shell_menu');

/// The app's signed-in shell.
class TodayNavShell extends ConsumerStatefulWidget {
  /// Creates the shell starting on the tab at [initialIndex] (0 = Today).
  const TodayNavShell({this.initialIndex = 0, super.key});

  /// Tab index the route opened on (`/today` 0, `/horizon` 1, `/pulse` 2,
  /// `/future-self` 3).
  final int initialIndex;

  @override
  ConsumerState<TodayNavShell> createState() => _TodayNavShellState();
}

class _TodayNavShellState extends ConsumerState<TodayNavShell> {
  late int _index = widget.initialIndex;

  @override
  void initState() {
    super.initState();
    shellMenuChannel.setMethodCallHandler(_onMenuCall);
  }

  @override
  void didUpdateWidget(covariant TodayNavShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialIndex != oldWidget.initialIndex) {
      _index = widget.initialIndex;
    }
  }

  @override
  void dispose() {
    shellMenuChannel.setMethodCallHandler(null);
    super.dispose();
  }

  Future<void> _onMenuCall(MethodCall call) async {
    if (!mounted) return;
    switch (call.method) {
      case 'command_palette':
        unawaited(_openPalette());
      case 'quick_capture':
        unawaited(showQuickCaptureSheet(context));
      case 'settings':
        _openPath(ShellRoutes.settings);
      case 'tab_today':
        _selectTab(0);
      case 'tab_horizon':
        _selectTab(1);
      case 'tab_pulse':
        _selectTab(2);
      case 'tab_future_self':
        _selectTab(3);
    }
  }

  /// Switches the active tab in place. Per-tab routes (`/today`, `/horizon`,
  /// `/pulse`, `/future-self`) still resolve deep links into the right tab,
  /// while in-shell tab taps keep the current shell location/back stack.
  void _selectTab(int index) {
    if (index < 0 || index >= ShellRoutes.tabPaths.length) return;
    if (_index != index) setState(() => _index = index);
  }

  /// Navigates to a shell destination: tabs switch in place, module routes
  /// push above the shell so their back affordance returns to the tab.
  void _openPath(String path) {
    final tabIndex = ShellRoutes.tabPaths.indexOf(path);
    if (tabIndex >= 0) {
      _selectTab(tabIndex);
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    unawaited(router.push(path));
  }

  void _openSettings() {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    unawaited(router.push(ShellRoutes.settings));
  }

  String _tabId(int index) =>
      ShellRoutes.tabPaths[index].substring(1).replaceAll('-', '_');

  List<ShellCommand> _commands(ShellStrings strings) {
    final navigation = <ShellCommand>[
      for (var i = 0; i < ShellRoutes.tabPaths.length; i++)
        _command(
          id: 'tab_${_tabId(i)}',
          label: [
            strings.today,
            strings.horizon,
            strings.pulse,
            strings.futureSelf,
          ][i],
          icon: [
            Icons.wb_sunny_outlined,
            Icons.calendar_today_outlined,
            Icons.grid_view_outlined,
            Icons.auto_awesome_outlined,
          ][i],
          kind: ShellCommandKind.navigation,
          path: ShellRoutes.tabPaths[i],
        ),
      _command(
        id: 'nav_finance',
        label: strings.finance,
        icon: Icons.account_balance_wallet_outlined,
        kind: ShellCommandKind.navigation,
        path: ShellRoutes.finance,
      ),
      _command(
        id: 'nav_health',
        label: strings.health,
        icon: Icons.favorite_border,
        kind: ShellCommandKind.navigation,
        path: ShellRoutes.healthHabits,
      ),
      _command(
        id: 'nav_deen',
        label: strings.deen,
        icon: Icons.menu_book_outlined,
        kind: ShellCommandKind.navigation,
        path: ShellRoutes.deenRelations,
      ),
      _command(
        id: 'nav_knowledge',
        label: strings.knowledge,
        icon: Icons.library_books_outlined,
        kind: ShellCommandKind.navigation,
        path: ShellRoutes.knowledge,
      ),
      _command(
        id: 'nav_war_room',
        label: strings.warRoom,
        icon: Icons.insights_outlined,
        kind: ShellCommandKind.navigation,
        path: ShellRoutes.warRoom,
      ),
      _command(
        id: 'nav_memory',
        label: strings.memory,
        icon: Icons.psychology_outlined,
        kind: ShellCommandKind.navigation,
        path: ShellRoutes.memory,
      ),
      _command(
        id: 'nav_settings',
        label: strings.settings,
        icon: Icons.settings_outlined,
        kind: ShellCommandKind.navigation,
        path: ShellRoutes.settings,
      ),
    ];
    final actions = <ShellCommand>[
      ShellCommand(
        id: 'action_quick_capture',
        label: strings.quickCaptureAction,
        icon: Icons.add,
        kind: ShellCommandKind.action,
        onSelected: () => unawaited(showQuickCaptureSheet(context)),
      ),
    ];
    return [...navigation, ...actions];
  }

  ShellCommand _command({
    required String id,
    required String label,
    required IconData icon,
    required ShellCommandKind kind,
    required String path,
  }) => ShellCommand(
    id: id,
    label: label,
    icon: icon,
    kind: kind,
    keywords: [path],
    onSelected: () => _openPath(path),
  );

  Future<void> _openPalette() async {
    if (!mounted) return;
    await showShellCommandPalette(
      context,
      commands: _commands(ShellStrings.of(context)),
    );
  }

  Widget _shortcutScope({
    required bool enabled,
    required bool isMac,
    required Widget child,
  }) {
    if (!enabled) return child;
    final modifier = isMac
        ? (meta: true, control: false)
        : (meta: false, control: true);
    return CallbackShortcuts(
      bindings: {
        SingleActivator(
          LogicalKeyboardKey.keyK,
          meta: modifier.meta,
          control: modifier.control,
        ): () =>
            unawaited(_openPalette()),
        SingleActivator(
          LogicalKeyboardKey.space,
          meta: modifier.meta,
          control: modifier.control,
          shift: true,
        ): () =>
            unawaited(showQuickCaptureSheet(context)),
        SingleActivator(
          LogicalKeyboardKey.comma,
          meta: modifier.meta,
          control: modifier.control,
        ): _openSettings,
        for (var i = 0; i < ShellRoutes.tabPaths.length; i++)
          SingleActivator(
            [
              LogicalKeyboardKey.digit1,
              LogicalKeyboardKey.digit2,
              LogicalKeyboardKey.digit3,
              LogicalKeyboardKey.digit4,
            ][i],
            meta: modifier.meta,
            control: modifier.control,
          ): () =>
              _selectTab(i),
      },
      child: Focus(
        autofocus: true,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final brightness = Theme.of(context).brightness;
    final caps = ref.watch(platformCapabilitiesProvider);
    final windowClass = LifeOsWindowClassScope.of(context);
    final content = IndexedStack(
      index: _index,
      children: [
        const TodayScreen(),
        // Built only when visited: Horizon fetches on build, and an unseen
        // tab must not fire a request (or shimmer) at app launch.
        if (_index == 1) const HorizonScreen() else const SizedBox.shrink(),
        const PulseHubScreen(),
        // Built only when visited: the filmstrip fetches on build, and an
        // unseen tab should not fire a request at app launch.
        if (_index == 3) const FutureSelfScreen() else const SizedBox.shrink(),
      ],
    );
    final destinations = [
      (Icons.wb_sunny_outlined, Icons.wb_sunny, l10n.tabToday),
      (Icons.calendar_today_outlined, Icons.calendar_today, l10n.tabHorizon),
      (Icons.grid_view_outlined, Icons.grid_view, l10n.tabPulse),
      (Icons.auto_awesome_outlined, Icons.auto_awesome, l10n.tabFutureSelf),
    ];
    if (caps.isDesktop) {
      final isMac = caps.isMacCompanion;
      final Widget desktop;
      if (windowClass.isLarge) {
        // Large desktop window classes (≥ 1440 dp): grouped collapsible
        // sidebar + bounded content column (Doc 01 §8, T-P7-04).
        desktop = Scaffold(
          body: Row(
            children: [
              AppSidebar(
                selectedPath: ShellRoutes.tabPaths[_index],
                onSelectPath: _openPath,
                onOpenPalette: () => unawaited(_openPalette()),
              ),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: lifeOsContentMaxWidthFor(windowClass),
                    ),
                    child: content,
                  ),
                ),
              ),
            ],
          ),
          floatingActionButton: const QuickCaptureFab(),
        );
      } else {
        // Desktop window classes below large: navigation rail — labelled at
        // medium/expanded width, icon-only rail under compact width (never a
        // stretched phone bar).
        final narrow = windowClass.isCompact;
        desktop = Scaffold(
          body: Row(
            children: [
              NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: _selectTab,
                backgroundColor: surfaceColor(context),
                indicatorColor: elevatedColor(context),
                labelType: narrow
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                destinations: [
                  for (final destination in destinations)
                    NavigationRailDestination(
                      icon: Icon(destination.$1),
                      selectedIcon: Icon(destination.$2),
                      label: Text(destination.$3),
                    ),
                ],
              ),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: lifeOsContentMaxWidthFor(windowClass),
                    ),
                    child: content,
                  ),
                ),
              ),
            ],
          ),
          floatingActionButton: const QuickCaptureFab(),
        );
      }
      return _shortcutScope(enabled: true, isMac: isMac, child: desktop);
    }
    final mobile = Scaffold(
      body: content,
      floatingActionButton: const QuickCaptureFab(),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: surfaceColor(context),
          indicatorColor: elevatedColor(context),
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? primaryTextColor(context)
                  : LifeOsTheme.mutedText(brightness),
            ),
          ),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => Theme.of(context).textTheme.labelSmall?.copyWith(
              color: states.contains(WidgetState.selected)
                  ? primaryTextColor(context)
                  : LifeOsTheme.mutedText(brightness),
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _selectTab,
          destinations: [
            for (final destination in destinations)
              NavigationDestination(
                icon: Icon(destination.$1),
                selectedIcon: Icon(destination.$2),
                label: destination.$3,
              ),
          ],
        ),
      ),
    );
    return mobile;
  }
}
