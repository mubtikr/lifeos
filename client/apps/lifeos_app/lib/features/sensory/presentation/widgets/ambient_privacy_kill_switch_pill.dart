/// Visible ambient privacy kill-switch pill (TASK-505B; Doc 01 §5, Doc 03).
///
/// Shown on Today only while a live microphone or smart glasses node is
/// streaming; exposes 1-tap Pause Listening and Forget Last 5 Min.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_app/features/sensory/application/sensory_controller.dart';
import 'package:lifeos_app/features/sensory/l10n/sensory_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Ambient privacy kill-switch pill shown while a live node streams.
class AmbientPrivacyKillSwitchPill extends ConsumerStatefulWidget {
  /// Creates the pill.
  const AmbientPrivacyKillSwitchPill({super.key});

  @override
  ConsumerState<AmbientPrivacyKillSwitchPill> createState() =>
      _AmbientPrivacyKillSwitchPillState();
}

class _AmbientPrivacyKillSwitchPillState
    extends ConsumerState<AmbientPrivacyKillSwitchPill> {
  bool _pausing = false;
  bool _forgetting = false;

  Future<void> _pause() async {
    if (_pausing || _forgetting) return;
    final strings = SensoryStrings.of(context);
    setState(() => _pausing = true);
    try {
      await ref.read(sensoryControllerProvider.notifier).pauseListening();
      if (!mounted) return;
      showFinanceSnack(context, strings.listeningPausedSnack);
    } on Object {
      if (!mounted) return;
      showFinanceSnack(context, strings.actionFailed);
    } finally {
      if (mounted) setState(() => _pausing = false);
    }
  }

  Future<void> _forget() async {
    if (_pausing || _forgetting) return;
    final strings = SensoryStrings.of(context);
    setState(() => _forgetting = true);
    try {
      final action = await ref
          .read(sensoryControllerProvider.notifier)
          .forgetLastFiveMinutes();
      if (!mounted) return;
      showFinanceSnack(context, strings.forgetSnack(action.purge));
    } on Object {
      if (!mounted) return;
      showFinanceSnack(context, strings.actionFailed);
    } finally {
      if (mounted) setState(() => _forgetting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hub = ref.watch(sensoryControllerProvider).value;
    if (hub == null || !hub.dashboard.streaming) {
      return const SizedBox.shrink();
    }
    final strings = SensoryStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final surface = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final accent = dark
        ? LifeOSTokens.pillarInkHighlightDark
        : LifeOSTokens.pillarInkHighlightLight;
    final binary = _pausing || _forgetting;
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: LifeOSTokens.spaceSm),
      child: RepaintBoundary(
        child: DecoratedBox(
          key: const ValueKey<String>('ambient-privacy-kill-switch'),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            border: Border.all(color: border),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: LifeOSTokens.space2xs,
                      ),
                      child: _LiveDot(color: accent),
                    ),
                    const SizedBox(width: LifeOSTokens.spaceXs),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.killSwitchTitle,
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: LifeOSTokens.space2xs),
                          Text(
                            strings.killSwitchSubtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                Wrap(
                  spacing: LifeOSTokens.spaceXs,
                  runSpacing: LifeOSTokens.spaceXs,
                  children: [
                    LifeOsSecondaryButton(
                      key: const ValueKey<String>('kill-switch-pause'),
                      label: strings.pauseListeningAction,
                      leadingIcon: Icons.pause_circle_outline_rounded,
                      expanded: false,
                      isLoading: _pausing,
                      onPressed: binary ? null : () => unawaited(_pause()),
                    ),
                    LifeOsTextButton(
                      key: const ValueKey<String>('kill-switch-forget'),
                      label: strings.forgetFiveAction,
                      leadingIcon: Icons.delete_sweep_outlined,
                      expanded: false,
                      onPressed: binary ? null : () => unawaited(_forget()),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveDot extends StatefulWidget {
  const _LiveDot({required this.color});

  final Color color;

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: LifeOSTokens.motionShimmer,
  );
  bool _running = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = LifeOsMotion.reducedOf(context);
    if (reduced && _running) {
      _controller.stop();
      _running = false;
    } else if (!reduced && !_running) {
      _controller.repeat(reverse: true);
      _running = true;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: 18,
        height: 18,
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final opacity = _running ? 0.18 + 0.32 * _controller.value : 0.3;
              return Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.color.withValues(alpha: opacity),
                    ),
                  ),
                  child!,
                ],
              );
            },
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
