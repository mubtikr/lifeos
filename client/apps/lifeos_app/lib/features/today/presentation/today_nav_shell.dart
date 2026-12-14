/// The four-tab navigation shell + Quick-Capture FAB (TASK-103B, D1;
/// Doc 01 §5-9..13).
///
/// Today is fully built; Horizon and Pulse are reserved faces; Future Self
/// hosts the Weekly Memory Filmstrip (D12). The shell is a plain IndexedStack —
/// go_router deep links arrive with the modules that need them.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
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

class _TodayNavShellState extends ConsumerState<TodayNavShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final brightness = Theme.of(context).brightness;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const TodayScreen(),
          TabPlaceholder(title: l10n.tabHorizon),
          TabPlaceholder(title: l10n.tabPulse),
          // Built only when visited: the filmstrip fetches on build, and an
          // unseen tab should not fire a request at app launch.
          if (_index == 3) const _FutureSelfTab() else const SizedBox.shrink(),
        ],
      ),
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
