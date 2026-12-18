/// Level 2 Auto-Block Rules panel (T-W6-01; TASK-502; T-API-05 A17).
///
/// Reached from the calendar management sheet. Lists the three opt-in
/// protective categories (`highlight_lock`, `prayer_buffer`, `wind_down`),
/// each with an enable switch and a 0–60 minute protective buffer stepper.
/// Consent copy explains the `[LifeOS]` tag semantics up front; saves are
/// optimistic and revert with a calm message when the server fails. Loading,
/// error, unavailable (backend without the route) and success are all
/// distinct faces (Doc 01 §8-3); copy comes from [HorizonStrings].
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/horizon/application/horizon_auto_rules_controller.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/features/horizon/l10n/horizon_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Auto-Block Rules panel as a scroll-controlled sheet.
Future<void> showHorizonAutoBlockPanel(BuildContext context) {
  final brightness = Theme.of(context).brightness;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: brightness == Brightness.dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(LifeOSTokens.radiusSheet),
      ),
    ),
    builder: (_) => const HorizonAutoBlockPanel(),
  );
}

/// The Level 2 Auto-Block Rules panel content.
class HorizonAutoBlockPanel extends ConsumerWidget {
  /// Creates the panel.
  const HorizonAutoBlockPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final async = ref.watch(horizonAutoRulesProvider);
    final content = switch (async) {
      AsyncLoading() => const Column(
        children: [
          LoadingShimmer(height: 96),
          SizedBox(height: LifeOSTokens.spaceXs),
          LoadingShimmer(height: 96),
        ],
      ),
      AsyncError() => const _LoadError(),
      AsyncData(:final value) when value.unavailable => Text(
        strings.autoBlockUnavailable,
        style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
      ),
      AsyncData() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final rule in HorizonProtectiveRule.values)
            _RuleCard(rule: rule),
        ],
      ),
    };
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.dark
                      ? LifeOSTokens.surfacesBorderSubtleDark
                      : LifeOSTokens.surfacesBorderSubtleLight,
                  borderRadius: BorderRadius.circular(LifeOSTokens.spaceXs / 2),
                ),
                child: const SizedBox(
                  width: LifeOSTokens.spaceXl,
                  height: LifeOSTokens.spaceXs / 2,
                ),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    strings.autoBlockTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: strings.closeSheet,
                  constraints: const BoxConstraints(
                    minWidth: LifeOSTokens.spaceTouchTarget,
                    minHeight: LifeOSTokens.spaceTouchTarget,
                  ),
                  icon: Icon(
                    Icons.close,
                    size: LifeOSTokens.spaceMd,
                    color: secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.autoBlockIntro,
              style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.dark
                    ? LifeOSTokens.surfacesElevatedDark
                    : LifeOSTokens.surfacesElevatedLight,
                borderRadius: BorderRadius.circular(
                  LifeOSTokens.radiusCardMacos,
                ),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.sell_outlined,
                      size: LifeOSTokens.spaceSm,
                      color: LifeOSTokens.pillarHighlight,
                    ),
                    const SizedBox(width: LifeOSTokens.spaceXs),
                    Expanded(
                      child: Text(
                        strings.autoBlockTagNote,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            content,
            const SizedBox(height: LifeOSTokens.spaceXs),
            LifeOsTextButton(
              label: strings.closeSheet,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends ConsumerWidget {
  const _LoadError();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.autoBlockLoadFailed,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs / 2),
        LifeOsTextButton(
          label: strings.retry,
          onPressed: () =>
              unawaited(ref.read(horizonAutoRulesProvider.notifier).refresh()),
        ),
      ],
    );
  }
}

class _RuleCard extends ConsumerWidget {
  const _RuleCard({required this.rule});

  final HorizonProtectiveRule rule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final snapshot = ref.watch(horizonAutoRulesProvider).value;
    if (snapshot == null || snapshot.unavailable) {
      return const SizedBox.shrink();
    }
    final current = snapshot.ruleFor(rule);
    final saving = snapshot.isSaving(rule);
    final (title, body) = switch (rule) {
      HorizonProtectiveRule.highlightLock => (
        strings.ruleHighlightLockTitle,
        strings.ruleHighlightLockBody,
      ),
      HorizonProtectiveRule.prayerBuffer => (
        strings.rulePrayerBufferTitle,
        strings.rulePrayerBufferBody,
      ),
      HorizonProtectiveRule.windDown => (
        strings.ruleWindDownTitle,
        strings.ruleWindDownBody,
      ),
    };
    final notifier = ref.read(horizonAutoRulesProvider.notifier);

    Future<void> save({bool? enabled, int? bufferMinutes}) async {
      final messenger = ScaffoldMessenger.maybeOf(context);
      final ok = await notifier.setRule(
        rule,
        enabled: enabled,
        bufferMinutes: bufferMinutes,
      );
      if (ok || messenger == null || !context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(strings.autoBlockSaveFailed)));
    }

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: LifeOSTokens.spaceXs),
      child: LifeOsSurface(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleSmall),
                      const SizedBox(height: LifeOSTokens.spaceXs / 4),
                      Text(
                        body,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Semantics(
                  label: title,
                  toggled: current.enabled,
                  child: Switch(
                    value: current.enabled,
                    onChanged: saving
                        ? null
                        : (value) => unawaited(save(enabled: value)),
                  ),
                ),
              ],
            ),
            if (current.enabled) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Row(
                children: [
                  IconButton(
                    onPressed: saving || current.bufferMinutes <= 0
                        ? null
                        : () => unawaited(
                            save(bufferMinutes: current.bufferMinutes - 5),
                          ),
                    tooltip: strings.bufferDecrease,
                    constraints: const BoxConstraints(
                      minWidth: LifeOSTokens.spaceTouchTarget,
                      minHeight: LifeOSTokens.spaceTouchTarget,
                    ),
                    icon: Icon(
                      Icons.remove,
                      size: LifeOSTokens.spaceMd,
                      color: secondary,
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: LifeOsTabularText(
                        strings.bufferMinutes(current.bufferMinutes),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: muted,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: saving || current.bufferMinutes >= 60
                        ? null
                        : () => unawaited(
                            save(bufferMinutes: current.bufferMinutes + 5),
                          ),
                    tooltip: strings.bufferIncrease,
                    constraints: const BoxConstraints(
                      minWidth: LifeOSTokens.spaceTouchTarget,
                      minHeight: LifeOSTokens.spaceTouchTarget,
                    ),
                    icon: Icon(
                      Icons.add,
                      size: LifeOSTokens.spaceMd,
                      color: secondary,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
