/// Grouped, collapsible desktop sidebar (T-P7-04).
///
/// Shown on the large desktop window class (≥ 1440 dp); narrower desktop
/// windows use the navigation rail. Four collapsible sections — Daily, Life,
/// Strategy, System — with 48dp rows, hover/focus states, selected
/// highlighting and semantic labels. Sign out calls the real auth controller;
/// no dead controls (Doc 09 v3.11 visibility gate).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/router/route_catalog.dart';
import 'package:lifeos_app/core/shell/shell_strings.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One sidebar destination.
class SidebarDestination {
  /// Creates a destination.
  const SidebarDestination({
    required this.id,
    required this.label,
    required this.icon,
    this.path,
    this.isAction = false,
  });

  /// Stable id (`nav_today`, `nav_finance`, `action_sign_out`).
  final String id;

  /// Localized label.
  final String label;

  /// Leading icon.
  final IconData icon;

  /// Route path for navigation destinations; null for actions.
  final String? path;

  /// Whether the destination is an action (sign out) rather than a route.
  final bool isAction;
}

/// One collapsible sidebar section.
class SidebarSection {
  /// Creates a section.
  const SidebarSection({
    required this.id,
    required this.title,
    required this.destinations,
  });

  /// Stable section id.
  final String id;

  /// Localized section title.
  final String title;

  /// Destinations inside the section.
  final List<SidebarDestination> destinations;
}

/// The desktop grouped sidebar.
class AppSidebar extends ConsumerStatefulWidget {
  /// Creates the sidebar.
  const AppSidebar({
    required this.selectedPath,
    required this.onSelectPath,
    required this.onOpenPalette,
    super.key,
  });

  /// Currently active shell tab path (for selected highlighting).
  final String selectedPath;

  /// Called with the route path of a tapped destination.
  final ValueChanged<String> onSelectPath;

  /// Opens the global command palette.
  final VoidCallback onOpenPalette;

  @override
  ConsumerState<AppSidebar> createState() => _AppSidebarState();
}

class _AppSidebarState extends ConsumerState<AppSidebar> {
  final Set<String> _collapsed = {};

  List<SidebarSection> _sections(ShellStrings strings) => [
    SidebarSection(
      id: 'daily',
      title: strings.groupDaily,
      destinations: [
        SidebarDestination(
          id: 'nav_today',
          label: strings.today,
          icon: Icons.wb_sunny_outlined,
          path: ShellRoutes.today,
        ),
        SidebarDestination(
          id: 'nav_horizon',
          label: strings.horizon,
          icon: Icons.calendar_today_outlined,
          path: ShellRoutes.horizon,
        ),
        SidebarDestination(
          id: 'nav_pulse',
          label: strings.pulse,
          icon: Icons.grid_view_outlined,
          path: ShellRoutes.pulse,
        ),
        SidebarDestination(
          id: 'nav_future_self',
          label: strings.futureSelf,
          icon: Icons.auto_awesome_outlined,
          path: ShellRoutes.futureSelf,
        ),
      ],
    ),
    SidebarSection(
      id: 'life',
      title: strings.groupLife,
      destinations: [
        SidebarDestination(
          id: 'nav_finance',
          label: strings.finance,
          icon: Icons.account_balance_wallet_outlined,
          path: ShellRoutes.finance,
        ),
        SidebarDestination(
          id: 'nav_health',
          label: strings.health,
          icon: Icons.favorite_border,
          path: ShellRoutes.healthHabits,
        ),
        SidebarDestination(
          id: 'nav_deen',
          label: strings.deen,
          icon: Icons.menu_book_outlined,
          path: ShellRoutes.deenRelations,
        ),
        SidebarDestination(
          id: 'nav_knowledge',
          label: strings.knowledge,
          icon: Icons.library_books_outlined,
          path: ShellRoutes.knowledge,
        ),
      ],
    ),
    SidebarSection(
      id: 'strategy',
      title: strings.groupStrategy,
      destinations: [
        SidebarDestination(
          id: 'nav_war_room',
          label: strings.warRoom,
          icon: Icons.insights_outlined,
          path: ShellRoutes.warRoom,
        ),
      ],
    ),
    SidebarSection(
      id: 'system',
      title: strings.groupSystem,
      destinations: [
        SidebarDestination(
          id: 'nav_memory',
          label: strings.memory,
          icon: Icons.psychology_outlined,
          path: ShellRoutes.memory,
        ),
        SidebarDestination(
          id: 'nav_settings',
          label: strings.settings,
          icon: Icons.settings_outlined,
          path: ShellRoutes.settings,
        ),
        SidebarDestination(
          id: 'action_sign_out',
          label: strings.signOut,
          icon: Icons.logout,
          isAction: true,
        ),
      ],
    ),
  ];

  Future<void> _signOut() async {
    final strings = ShellStrings.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await ref.read(authControllerProvider.notifier).signOut();
    } on Object {
      messenger?.showSnackBar(SnackBar(content: Text(strings.signOutFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ShellStrings.of(context);
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final sections = _sections(strings);
    return Semantics(
      container: true,
      label: strings.sidebarLabel,
      child: Container(
        width: LifeOSTokens.geometrySettingsSidebarWidth,
        decoration: BoxDecoration(
          color: surfaceColor(context),
          border: BorderDirectional(
            end: BorderSide(color: borderColor(context)),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                LifeOSTokens.spaceSm,
                LifeOSTokens.spaceSm,
                LifeOSTokens.spaceXs,
                LifeOSTokens.spaceXs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.appTitle,
                      style: theme.textTheme.titleLg,
                    ),
                  ),
                  LifeOsIconButton(
                    icon: Icons.search,
                    tooltip: strings.commandPalette,
                    onPressed: widget.onOpenPalette,
                    color: LifeOsTheme.secondaryText(brightness),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsetsDirectional.only(
                  bottom: LifeOSTokens.spaceSm,
                ),
                children: [
                  for (final section in sections)
                    ..._section(
                      context,
                      strings,
                      section,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _section(
    BuildContext context,
    ShellStrings strings,
    SidebarSection section,
  ) {
    final theme = Theme.of(context);
    final collapsed = _collapsed.contains(section.id);
    return [
      Semantics(
        button: true,
        toggled: !collapsed,
        label: collapsed
            ? strings.expandSection(section.title)
            : strings.collapseSection(section.title),
        child: InkWell(
          onTap: () => setState(() {
            if (collapsed) {
              _collapsed.remove(section.id);
            } else {
              _collapsed.add(section.id);
            }
          }),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: LifeOSTokens.spaceTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                LifeOSTokens.spaceSm,
                LifeOSTokens.spaceXs,
                LifeOSTokens.spaceSm,
                LifeOSTokens.space2xs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      section.title,
                      style: theme.textTheme.labelSm?.copyWith(
                        color: LifeOsTheme.mutedText(theme.brightness),
                      ),
                    ),
                  ),
                  Icon(
                    collapsed ? Icons.expand_more : Icons.expand_less,
                    size: LifeOSTokens.spaceSm,
                    color: LifeOsTheme.mutedText(theme.brightness),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      if (!collapsed)
        for (final destination in section.destinations)
          _destination(context, destination),
    ];
  }

  Widget _destination(BuildContext context, SidebarDestination destination) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final selected =
        !destination.isAction &&
        destination.path != null &&
        destination.path == widget.selectedPath;
    final foreground = selected
        ? LifeOsTheme.primaryText(brightness)
        : LifeOsTheme.secondaryText(brightness);
    final radius = BorderRadius.circular(LifeOSTokens.radiusControl);
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: LifeOSTokens.spaceXs,
        vertical: LifeOSTokens.space3xs,
      ),
      child: Semantics(
        button: true,
        selected: selected,
        label: destination.label,
        child: Material(
          color: selected
              ? LifeOsTheme.surfacesSelectedFor(brightness)
              : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: () {
              final path = destination.path;
              if (destination.isAction) {
                unawaited(_signOut());
              } else if (path != null) {
                widget.onSelectPath(path);
              }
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
                    Icon(destination.icon, size: 20, color: foreground),
                    const SizedBox(width: LifeOSTokens.spaceXs),
                    Expanded(
                      child: Text(
                        destination.label,
                        style: theme.textTheme.bodyMd?.copyWith(
                          color: foreground,
                          fontWeight: selected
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
        ),
      ),
    );
  }
}
