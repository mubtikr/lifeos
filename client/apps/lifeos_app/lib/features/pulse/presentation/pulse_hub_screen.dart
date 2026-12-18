/// Pulse Life Modules Hub (TASK-506 / follow-up F7; Doc 01 §5-11;
/// T-W1-02).
///
/// The Pulse tab is a living 2×2 grid (4-up on desktop widths) into Finance,
/// Health & Habits, Deen & Relations and Knowledge Library, each card carrying
/// its pillar tint from `LifeOSTokens` plus any live status the local data can
/// truthfully supply today. Desktop platforms additionally surface the
/// Strategy War Room entry. A "More" section makes Settings, AI Memory,
/// Devices & Pairing, Shortcuts setup (iOS), Grace and Help reachable from the
/// hub instead of burying them. Every value is token-driven (Doc 01 §8-1).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/finance/presentation/finance_routes.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_habits_routes.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_routes.dart';
import 'package:lifeos_app/features/pulse/l10n/pulse_strings.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/prayer_location_store.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/spiritual_relations_routes.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Pulse tab's Life Modules Hub.
class PulseHubScreen extends ConsumerWidget {
  /// Creates the Pulse hub.
  const PulseHubScreen({super.key});

  /// Route path of the desktop Strategy War Room.
  static const String warRoomPath = '/war-room';

  /// Width at which module cards switch from stacked to horizontal content.
  static const double wideCardBreakpoint = 520;

  /// Width at which the module grid switches from 2×2 to a 4-up row.
  static const double fourColumnBreakpoint = 780;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = PulseStrings.of(context);
    final theme = Theme.of(context);
    final caps = ref.watch(platformCapabilitiesProvider);
    final nextPrayer = _nextPrayerStatus(ref, strings);
    final pendingProposals = caps.isDesktop
        ? _pendingProposalCount(ref.watch(supervisorProposalsProvider))
        : 0;
    final modules = <_PulseModule>[
      _PulseModule(
        title: strings.financeTitle,
        subtitle: strings.financeSubtitle,
        icon: Icons.account_balance_wallet_outlined,
        tint: LifeOSTokens.pillarFinance,
        route: FinanceRoutes.deepViewPath,
      ),
      _PulseModule(
        title: strings.healthTitle,
        subtitle: strings.healthSubtitle,
        icon: Icons.favorite_border,
        tint: LifeOSTokens.pillarHealth,
        route: HealthHabitsRoutes.deepViewPath,
      ),
      _PulseModule(
        title: strings.deenTitle,
        subtitle: strings.deenSubtitle,
        status: nextPrayer,
        icon: Icons.menu_book_outlined,
        tint: LifeOSTokens.pillarSpiritual,
        route: SpiritualRelationsRoutes.deepViewPath,
      ),
      _PulseModule(
        title: strings.knowledgeTitle,
        subtitle: strings.knowledgeSubtitle,
        icon: Icons.library_books_outlined,
        tint: LifeOSTokens.pillarKnowledge,
        route: KnowledgeRoutes.deepViewPath,
      ),
    ];
    final utilities = <_UtilityEntry>[
      _UtilityEntry(
        title: strings.moreSettings,
        subtitle: strings.moreSettingsSubtitle,
        icon: Icons.settings_outlined,
        onTap: () => _openRoute(context, '/settings'),
      ),
      _UtilityEntry(
        title: strings.moreMemory,
        subtitle: strings.moreMemorySubtitle,
        icon: Icons.psychology_outlined,
        onTap: () => _openRoute(context, '/settings/memory'),
      ),
      _UtilityEntry(
        title: strings.moreDevices,
        subtitle: caps.canScanPairingQr
            ? strings.moreDevicesScanSubtitle
            : strings.moreDevicesManageSubtitle,
        icon: Icons.devices_outlined,
        onTap: () => _openRoute(
          context,
          caps.canScanPairingQr ? '/pair' : '/settings',
        ),
      ),
      if (caps.canUseAppleCalendar)
        _UtilityEntry(
          title: strings.shortcutsTitle,
          subtitle: strings.moreShortcutsSubtitle,
          icon: Icons.bolt_outlined,
          onTap: () => _openRoute(
            context,
            FinanceRoutes.shortcutsWizardPath,
          ),
        ),
      _UtilityEntry(
        title: strings.moreGrace,
        subtitle: strings.moreGraceSubtitle,
        icon: Icons.bedtime_outlined,
        onTap: () => _openRoute(context, '/settings'),
      ),
      _UtilityEntry(
        title: strings.moreHelp,
        subtitle: strings.moreHelpSubtitle,
        icon: Icons.info_outline,
        onTap: () => _showAbout(context, strings),
      ),
    ];
    return SafeArea(
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          LifeOSTokens.spaceMd,
          LifeOSTokens.spaceLg,
          LifeOSTokens.spaceMd,
          // Clear the floating quick-capture button (Doc 01 §8-12).
          LifeOSTokens.spaceXl * 2,
        ),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.hubTitle,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: LifeOSTokens.spaceXs),
                  Text(
                    strings.hubSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: LifeOsTheme.secondaryText(theme.brightness),
                    ),
                  ),
                  const SizedBox(height: LifeOSTokens.spaceMd),
                  _ModuleGrid(modules: modules),
                  if (caps.isDesktop) ...[
                    const SizedBox(height: LifeOSTokens.spaceMd),
                    _WarRoomCard(
                      strings: strings,
                      pendingProposals: pendingProposals,
                    ),
                  ],
                  const SizedBox(height: LifeOSTokens.spaceLg),
                  Text(
                    strings.moreTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: LifeOSTokens.spaceXs),
                  _MoreSection(entries: utilities),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Derives the next prayer anchor from the on-device city + offline engine
  /// (no network, no midnight timer). Missing prefs or city simply omit the
  /// status line instead of showing a fake value.
  String? _nextPrayerStatus(WidgetRef ref, PulseStrings strings) {
    final cityAsync = ref.watch(selectedPrayerCityProvider);
    final city = switch (cityAsync) {
      AsyncData(:final value) => value,
      _ => null,
    };
    if (city == null) return null;
    try {
      final snapshot = ref
          .watch(prayerTimesSourceProvider)
          .build(city: city, now: DateTime.now());
      final now = DateTime.now();
      final entries = snapshot.clockTimes.entries.toList()
        ..sort((a, b) => a.value.compareTo(b.value));
      String? nextKey;
      DateTime? nextTime;
      for (final entry in entries) {
        if (entry.value.isAfter(now)) {
          nextKey = entry.key;
          nextTime = entry.value;
          break;
        }
      }
      if (nextKey == null || nextTime == null) return null;
      final name = switch (nextKey) {
        'fajr' => strings.isArabic ? 'الفجر' : 'Fajr',
        'dhuhr' => strings.isArabic ? 'الظهر' : 'Dhuhr',
        'asr' => strings.isArabic ? 'العصر' : 'Asr',
        'maghrib' => strings.isArabic ? 'المغرب' : 'Maghrib',
        _ => strings.isArabic ? 'العشاء' : 'Isha',
      };
      String two(int n) => n.toString().padLeft(2, '0');
      final clock = '${two(nextTime.hour)}:${two(nextTime.minute)}';
      return strings.nextPrayerStatus(name, '\u2066$clock\u2069');
    } on Object {
      return null;
    }
  }

  int _pendingProposalCount(AsyncValue<SupervisorProposalsState> async) =>
      switch (async) {
        AsyncData(value: final SupervisorProposalsPopulated populated) =>
          populated.proposals.where((proposal) => proposal.isPending).length,
        _ => 0,
      };

  void _showAbout(BuildContext context, PulseStrings strings) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.moreHelp),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LifeOS',
                style: Theme.of(dialogContext).textTheme.titleMedium,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(strings.aboutBody),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                strings.aboutLegalese,
                style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                  color: LifeOsTheme.secondaryText(
                    Theme.of(dialogContext).brightness,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(strings.close),
            ),
          ],
        ),
      ),
    );
  }
}

/// Navigator push that degrades to a no-op when no router is mounted (goldens).
void _openRoute(BuildContext context, String route) {
  GoRouter.maybeOf(context)?.push(route);
}

class _PulseModule {
  const _PulseModule({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tint,
    required this.route,
    this.status,
  });

  final String title;
  final String subtitle;
  final String? status;
  final IconData icon;
  final Color tint;
  final String route;
}

class _UtilityEntry {
  const _UtilityEntry({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
}

class _ModuleGrid extends StatelessWidget {
  const _ModuleGrid({required this.modules});

  final List<_PulseModule> modules;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= PulseHubScreen.fourColumnBreakpoint) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < modules.length; i++) ...[
                  if (i > 0) const SizedBox(width: LifeOSTokens.spaceSm),
                  Expanded(
                    child: _ModuleCard(
                      module: modules[i],
                      horizontal: false,
                    ),
                  ),
                ],
              ],
            ),
          );
        }
        final horizontal =
            constraints.maxWidth >= PulseHubScreen.wideCardBreakpoint;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ModuleCard(
                      module: modules[0],
                      horizontal: horizontal,
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceSm),
                  Expanded(
                    child: _ModuleCard(
                      module: modules[1],
                      horizontal: horizontal,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ModuleCard(
                      module: modules[2],
                      horizontal: horizontal,
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceSm),
                  Expanded(
                    child: _ModuleCard(
                      module: modules[3],
                      horizontal: horizontal,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.module, required this.horizontal});

  final _PulseModule module;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badge = Container(
      width: LifeOSTokens.spaceXl,
      height: LifeOSTokens.spaceXl,
      decoration: BoxDecoration(
        color: module.tint.withValues(alpha: LifeOSTokens.pillarTintAlpha),
        borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
      ),
      alignment: Alignment.center,
      child: Icon(module.icon, color: module.tint),
    );
    final title = Text(module.title, style: theme.textTheme.titleMedium);
    final status = module.status;
    final secondary = status == null
        ? Text(
            module.subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: LifeOSTokens.spaceUnit,
                height: LifeOSTokens.spaceUnit,
                decoration: BoxDecoration(
                  color: module.tint,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs / 2),
              Flexible(
                child: Text(
                  status,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
              ),
            ],
          );
    final chevron = Icon(
      // Directional icon: Flutter mirrors it in RTL via matchTextDirection.
      Icons.chevron_right,
      color: LifeOsTheme.mutedText(theme.brightness),
    );
    final content = horizontal
        ? Row(
            children: [
              badge,
              const SizedBox(width: LifeOSTokens.spaceSm),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    const SizedBox(height: LifeOSTokens.spaceXs / 2),
                    secondary,
                  ],
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              chevron,
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [badge, const Spacer(), chevron]),
              const SizedBox(height: LifeOSTokens.spaceSm),
              title,
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              secondary,
            ],
          );
    final radius = BorderRadius.circular(LifeOsTheme.cardRadius);
    return LifeOsSurface(
      padding: EdgeInsets.zero,
      child: Semantics(
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: () => _openRoute(context, module.route),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

class _WarRoomCard extends StatelessWidget {
  const _WarRoomCard({required this.strings, required this.pendingProposals});

  final PulseStrings strings;
  final int pendingProposals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badge = Container(
      width: LifeOSTokens.spaceXl,
      height: LifeOSTokens.spaceXl,
      decoration: BoxDecoration(
        color: LifeOSTokens.pillarHighlight.withValues(
          alpha: LifeOSTokens.pillarTintAlpha,
        ),
        borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.insights_outlined,
        color: LifeOSTokens.pillarHighlight,
      ),
    );
    return LifeOsSurface(
      padding: EdgeInsets.zero,
      child: Semantics(
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
            onTap: () => _openRoute(context, PulseHubScreen.warRoomPath),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
              child: Row(
                children: [
                  badge,
                  const SizedBox(width: LifeOSTokens.spaceSm),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.warRoomTitle,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: LifeOSTokens.spaceXs / 2),
                        Text(
                          pendingProposals > 0
                              ? strings.pendingProposals(pendingProposals)
                              : strings.warRoomSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: pendingProposals > 0
                                ? LifeOSTokens.statusWarning
                                : LifeOsTheme.secondaryText(theme.brightness),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Icon(
                    Icons.chevron_right,
                    color: LifeOsTheme.mutedText(theme.brightness),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MoreSection extends StatelessWidget {
  const _MoreSection({required this.entries});

  final List<_UtilityEntry> entries;

  @override
  Widget build(BuildContext context) {
    final border = Theme.of(context).brightness == Brightness.dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return LifeOsSurface(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: border),
            _UtilityRow(entry: entries[i]),
          ],
        ],
      ),
    );
  }
}

class _UtilityRow extends StatelessWidget {
  const _UtilityRow({required this.entry});

  final _UtilityEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: entry.onTap,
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
                    entry.icon,
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceSm),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entry.title, style: theme.textTheme.bodyLarge),
                        Text(
                          entry.subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: LifeOsTheme.mutedText(theme.brightness),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Icon(
                    Icons.chevron_right,
                    color: LifeOsTheme.mutedText(theme.brightness),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
