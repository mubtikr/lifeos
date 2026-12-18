/// The 380×520 Menu Bar Popover (TASK-106, Doc 01 §6A.23).
///
/// Every state is explicit and exhaustive (Doc 01 §8-3): Loading shimmer,
/// Empty, Populated, Offline/Cached and Error. All copy is bilingual and all
/// layout is directional (Doc 01 §8-11).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/macos_menubar/application/menubar_controller.dart';
import 'package:lifeos_app/features/macos_menubar/data/menubar_providers.dart';
import 'package:lifeos_app/features/macos_menubar/domain/menubar_layout.dart';
import 'package:lifeos_app/features/macos_menubar/l10n/menubar_strings.dart';
import 'package:lifeos_app/features/macos_menubar/presentation/widgets/blocker_toggle_card.dart';
import 'package:lifeos_app/features/macos_menubar/presentation/widgets/focus_breakdown_list.dart';
import 'package:lifeos_app/features/macos_menubar/presentation/widgets/laser_toggle_card.dart';
import 'package:lifeos_app/features/macos_menubar/presentation/widgets/menubar_dot.dart';
import 'package:lifeos_app/features/macos_menubar/presentation/widgets/quick_capture_section.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The popover root screen.
class MacOsMenubarScreen extends ConsumerWidget {
  /// Creates the screen.
  const MacOsMenubarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = MenubarStrings.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(menubarControllerProvider);
    final controller = ref.read(menubarControllerProvider.notifier);
    return Material(
      color: theme.scaffoldBackgroundColor,
      // The popover is a fixed 380×520 macOS panel with no system bars or
      // notch, so no SafeArea inset applies (Doc 01 §6A.23).
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const MenubarDot(color: LifeOSTokens.pillarHighlight),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: Text(
                    strings.title,
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.start,
                  ),
                ),
                if (async.value is MenubarPopulated)
                  Text(
                    strings.refreshingNote,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: LifeOsTheme.mutedText(theme.brightness),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            Expanded(
              child: switch (async) {
                AsyncData(value: MenubarLoading()) => _loading(),
                AsyncData(value: MenubarEmpty()) => _empty(
                  context,
                  strings,
                  ref,
                ),
                AsyncData(value: final MenubarPopulated populated) =>
                  _populated(context, strings, controller, populated),
                AsyncData(value: final MenubarOffline offline) => _offline(
                  context,
                  strings,
                  offline,
                  controller,
                ),
                AsyncData(value: MenubarError()) => _error(
                  strings,
                  controller,
                ),
                AsyncError() => _error(strings, controller),
                _ => _loading(),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _loading() {
    return const SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LoadingShimmer(height: MenubarLayout.highlightCardHeight),
          SizedBox(height: LifeOSTokens.spaceSm),
          LoadingShimmer(height: MenubarLayout.breakdownCardHeight),
          SizedBox(height: LifeOSTokens.spaceSm),
          LoadingShimmer(height: MenubarLayout.quickCaptureCardHeight),
        ],
      ),
    );
  }

  Widget _empty(BuildContext context, MenubarStrings strings, WidgetRef ref) {
    return LifeOsSurface(
      child: EmptyStateView(
        title: strings.emptyTitle,
        message: strings.emptyMessage,
        actionLabel: strings.emptyCta,
        onAction: () => ref.read(nativeTelemetryHostProvider).showMainWindow(),
      ),
    );
  }

  Widget _populated(
    BuildContext context,
    MenubarStrings strings,
    MenubarController controller,
    MenubarPopulated populated,
  ) {
    final highlight = populated.summary.highlight;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LaserToggleCard(
            strings: strings,
            highlightTitle: highlight?.title ?? '',
            laserActive: populated.laserActive,
            elapsedMinutes: populated.elapsedMinutes,
            busy: populated.busy,
            onToggle: controller.toggleLaser,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          FocusBreakdownList(
            strings: strings,
            breakdown: populated.summary.breakdown,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          QuickCaptureSection(strings: strings),
          const SizedBox(height: LifeOSTokens.spaceXs),
          BlockerToggleCard(
            strings: strings,
            laserActive: populated.laserActive,
          ),
        ],
      ),
    );
  }

  Widget _offline(
    BuildContext context,
    MenubarStrings strings,
    MenubarOffline offline,
    MenubarController controller,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OfflineBanner(message: strings.offlinePending(offline.pendingSessions)),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.offlineBody,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.start,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              LifeOsTextButton(
                label: strings.retry,
                onPressed: controller.refresh,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _error(MenubarStrings strings, MenubarController controller) {
    return LifeOsSurface(
      child: ErrorStateView(
        title: strings.errorTitle,
        message: strings.errorMessage,
        retryLabel: strings.retry,
        onRetry: controller.refresh,
      ),
    );
  }
}
