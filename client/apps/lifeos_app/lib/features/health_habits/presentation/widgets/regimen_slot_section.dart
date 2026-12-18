/// Today Home Card 4 embedded regimen-slot section (TASK-304B plan D19, AC1;
/// Doc 07 §6.7-59, Doc 01 §5-17).
///
/// Renders the day stack's grouped slots (Morning Fasted, With Lunch, Before
/// Sleep) with 1-tap dose pills and a per-group **Take all in slot** action
/// **inside** the existing Card 4 `LifeOsSurface` — never as a new top-level
/// card, preserving Today Home's four-card cap. Sections hide themselves while
/// their module has nothing to show (same self-hiding convention as
/// `MicroHabitPills`).
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/regimen_group_block.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The self-contained Card 4 regimen-slot region.
class RegimenSlotSection extends ConsumerWidget {
  /// Creates the section.
  const RegimenSlotSection({super.key});

  void _haptic(WidgetRef ref) {
    if (ref.read(platformCapabilitiesProvider).canUseTouchHaptics) {
      HapticFeedback.lightImpact();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(regimenStackControllerProvider);

    // Cards without content self-hide (MicroHabitPills convention).
    final current = switch (async) {
      AsyncData<RegimenStackState>(:final value) => value,
      _ => null,
    };
    if (current is RegimenStackEmpty) return const SizedBox.shrink();
    if (current is RegimenStackData && current.stack.groups.isEmpty) {
      return const SizedBox.shrink();
    }

    final section = switch (async) {
      AsyncLoading<RegimenStackState>() => const Padding(
        padding: EdgeInsetsDirectional.symmetric(
          vertical: LifeOSTokens.spaceXs,
        ),
        child: LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
      ),
      AsyncError<RegimenStackState>() => ErrorStateView(
        title: strings.regimenErrorTitle,
        message: strings.regimenErrorMessage,
        retryLabel: strings.retry,
        onRetry: () => ref.invalidate(regimenStackControllerProvider),
      ),
      AsyncData<RegimenStackState>(:final value) => switch (value) {
        RegimenStackLoading() => const Padding(
          padding: EdgeInsetsDirectional.symmetric(
            vertical: LifeOSTokens.spaceXs,
          ),
          child: LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
        ),
        RegimenStackEmpty() => const SizedBox.shrink(),
        RegimenStackError() => ErrorStateView(
          title: strings.regimenErrorTitle,
          message: strings.regimenErrorMessage,
          retryLabel: strings.retry,
          onRetry: () => ref.invalidate(regimenStackControllerProvider),
        ),
        RegimenStackData(
          :final stack,
          :final pendingGroupKeys,
          :final pendingRegimenIds,
        ) =>
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < stack.groups.length; i++) ...[
                RegimenGroupBlock(
                  group: stack.groups[i],
                  busy: pendingGroupKeys.contains(stack.groups[i].key),
                  busyRegimenIds: pendingRegimenIds,
                  onTake: (slot) {
                    _haptic(ref);
                    ref
                        .read(regimenStackControllerProvider.notifier)
                        .take(slot);
                  },
                  onTakeAll: (group) {
                    _haptic(ref);
                    ref
                        .read(regimenStackControllerProvider.notifier)
                        .takeAll(group);
                  },
                  onSkip: (slot) {
                    _haptic(ref);
                    ref
                        .read(regimenStackControllerProvider.notifier)
                        .skip(slot);
                  },
                  onUndo: (slot) {
                    _haptic(ref);
                    ref
                        .read(regimenStackControllerProvider.notifier)
                        .undoDose(slot);
                  },
                ),
                if (i < stack.groups.length - 1)
                  const SizedBox(height: LifeOSTokens.spaceXs),
              ],
            ],
          ),
      },
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.regimenCardTitle,
          style: theme.textTheme.labelLarge?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        section,
        const SizedBox(height: LifeOSTokens.spaceSm),
      ],
    );
  }
}
