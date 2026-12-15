/// The four-tab navigation shell + Quick-Capture FAB (TASK-103B, D1;
/// Doc 01 §5-9..13).
///
/// Today and Horizon are built; Pulse is a reserved face; Future Self
/// hosts the Weekly Memory Filmstrip (D12). The shell is a plain IndexedStack —
/// go_router deep links arrive with the modules that need them.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/horizon/presentation/horizon_screen.dart';
import 'package:lifeos_app/features/memory_filmstrip/presentation/filmstrip_view.dart';
import 'package:lifeos_app/features/today/presentation/today_screen.dart';
import 'package:lifeos_app/features/today/presentation/widgets/quick_capture_fab.dart';
import 'package:lifeos_app/features/today/presentation/widgets/tab_placeholder.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The app's signed-in shell.
class TodayNavShell extends ConsumerStatefulWidget {
  /// Creates the shell.
  const TodayNavShell({super.key});

  @override
  ConsumerState<TodayNavShell> createState() => _TodayNavShellState();
}

/// Widest comfortable column for desktop tab content (Doc 09 v3.8).
const double _desktopContentMaxWidth = 900;

class _TodayNavShellState extends ConsumerState<TodayNavShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final brightness = Theme.of(context).brightness;
    final caps = ref.watch(platformCapabilitiesProvider);
    final content = IndexedStack(
      index: _index,
      children: [
        const TodayScreen(),
        // Built only when visited: Horizon fetches on build, and an unseen
        // tab must not fire a request (or shimmer) at app launch.
        if (_index == 1) const HorizonScreen() else const SizedBox.shrink(),
        TabPlaceholder(title: l10n.tabPulse),
        // Built only when visited: the filmstrip fetches on build, and an
        // unseen tab should not fire a request at app launch.
        if (_index == 3) const _FutureSelfTab() else const SizedBox.shrink(),
      ],
    );
    final destinations = [
      (Icons.wb_sunny_outlined, Icons.wb_sunny, l10n.tabToday),
      (Icons.calendar_today_outlined, Icons.calendar_today, l10n.tabHorizon),
      (Icons.grid_view_outlined, Icons.grid_view, l10n.tabPulse),
      (Icons.auto_awesome_outlined, Icons.auto_awesome, l10n.tabFutureSelf),
    ];
    if (caps.isDesktop) {
      // Desktop variant (Doc 09 v3.8/v3.9 — macOS companion + Windows
      // desktop): a left NavigationRail and a bounded content column — never
      // a stretched phone shell with a bottom bar.
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: (index) => setState(() => _index = index),
              backgroundColor: surfaceColor(context),
              indicatorColor: elevatedColor(context),
              labelType: NavigationRailLabelType.all,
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
                  constraints: const BoxConstraints(
                    maxWidth: _desktopContentMaxWidth,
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
    return Scaffold(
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
          onDestinationSelected: (index) => setState(() => _index = index),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.wb_sunny_outlined),
              selectedIcon: const Icon(Icons.wb_sunny),
              label: l10n.tabToday,
            ),
            NavigationDestination(
              icon: const Icon(Icons.calendar_today_outlined),
              selectedIcon: const Icon(Icons.calendar_today),
              label: l10n.tabHorizon,
            ),
            NavigationDestination(
              icon: const Icon(Icons.grid_view_outlined),
              selectedIcon: const Icon(Icons.grid_view),
              label: l10n.tabPulse,
            ),
            NavigationDestination(
              icon: const Icon(Icons.auto_awesome_outlined),
              selectedIcon: const Icon(Icons.auto_awesome),
              label: l10n.tabFutureSelf,
            ),
          ],
        ),
      ),
    );
  }
}

class _FutureSelfTab extends StatelessWidget {
  const _FutureSelfTab();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
        children: [
          const FilmstripView(),
          const SizedBox(height: LifeOSTokens.spaceLg),
          Text(
            l10n.tabReservedMessage,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
