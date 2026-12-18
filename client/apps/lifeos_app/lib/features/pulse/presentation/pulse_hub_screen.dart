/// Pulse Life Modules Hub (TASK-506 / follow-up F7; Doc 01 §5-11).
///
/// The Pulse tab is a clean 2×2 grid into Finance, Health & Habits, Deen &
/// Relations and Knowledge Library, each card carrying its pillar tint from
/// `LifeOSTokens`. Desktop platforms additionally surface the Strategy War
/// Room entry. Every value is token-driven (Doc 01 §8-1).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/finance/presentation/finance_routes.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_habits_routes.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_routes.dart';
import 'package:lifeos_app/features/pulse/l10n/pulse_strings.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/spiritual_relations_routes.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = PulseStrings.of(context);
    final theme = Theme.of(context);
    final caps = ref.watch(platformCapabilitiesProvider);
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
          Text(strings.hubTitle, style: theme.textTheme.headlineSmall),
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
            _WarRoomCard(strings: strings),
          ],
        ],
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
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final String route;
}

class _ModuleGrid extends StatelessWidget {
  const _ModuleGrid({required this.modules});

  final List<_PulseModule> modules;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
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
    final isRtl = Directionality.of(context) == TextDirection.rtl;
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
    final subtitle = Text(
      module.subtitle,
      style: theme.textTheme.bodySmall?.copyWith(
        color: LifeOsTheme.secondaryText(theme.brightness),
      ),
    );
    final chevron = Icon(
      isRtl ? Icons.chevron_left : Icons.chevron_right,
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
                    subtitle,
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
              subtitle,
            ],
          );
    final radius = BorderRadius.circular(LifeOsTheme.cardRadius);
    return LifeOsSurface(
      padding: EdgeInsets.zero,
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
    );
  }
}

class _WarRoomCard extends StatelessWidget {
  const _WarRoomCard({required this.strings});

  final PulseStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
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
                        strings.warRoomSubtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: LifeOsTheme.secondaryText(theme.brightness),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Icon(
                  isRtl ? Icons.chevron_left : Icons.chevron_right,
                  color: LifeOsTheme.mutedText(theme.brightness),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
