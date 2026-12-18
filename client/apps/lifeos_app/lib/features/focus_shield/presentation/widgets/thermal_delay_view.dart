import 'dart:async';

import 'package:lifeos_app/features/focus_shield/l10n/focus_shield_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Channel A: the 180-second blank thermal delay (Doc 02 §2.3; T-W4-03).
///
/// The countdown is driven by the wall clock (`endsAt`), ticked by a short
/// periodic timer that asks the controller to recompute remaining time, and
/// re-evaluated on app resume so a timer that ran out while the app was
/// backgrounded completes immediately instead of restarting. The user can
/// cancel back to the channel sheet at any time.
class ThermalDelayView extends StatefulWidget {
  /// Creates the thermal delay view.
  const ThermalDelayView({
    required this.strings,
    required this.remainingSeconds,
    required this.totalSeconds,
    required this.onTick,
    required this.onCompleted,
    required this.onCancel,
    required this.onReturn,
    super.key,
  });

  /// Localized copy.
  final FocusShieldStrings strings;

  /// Seconds still remaining (already computed from the wall clock).
  final int remainingSeconds;

  /// The full countdown length at mount (180 s).
  final int totalSeconds;

  /// Asks the controller to recompute remaining time from the clock.
  final VoidCallback onTick;

  /// Called once the countdown finishes.
  final VoidCallback onCompleted;

  /// Cancels the timer and returns to the channel sheet.
  final VoidCallback onCancel;

  /// Returns to the Highlight screen.
  final VoidCallback onReturn;

  @override
  State<ThermalDelayView> createState() => _ThermalDelayViewState();
}

class _ThermalDelayViewState extends State<ThermalDelayView> {
  Timer? _timer;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      _evaluate();
    });
    // Background-safe: when the app resumes, recompute from the wall clock.
    _lifecycle = AppLifecycleListener(onResume: _evaluate);
  }

  void _evaluate() {
    if (!mounted) return;
    widget.onTick();
  }

  @override
  void didUpdateWidget(covariant ThermalDelayView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.remainingSeconds <= 0 && _timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: LifeOsTheme.secondaryText(theme.brightness),
    );
    final total = widget.totalSeconds <= 0 ? 1 : widget.totalSeconds;
    final remaining = widget.remainingSeconds < 0 ? 0 : widget.remainingSeconds;
    final progress = (remaining / total).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.strings.thermalTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(widget.strings.thermalBody, style: secondary),
        const SizedBox(height: LifeOSTokens.spaceMd),
        LifeOsSurface(
          child: Column(
            children: [
              Center(
                child: RepaintBoundary(
                  child: LifeOsTabularText(
                    widget.strings.thermalRemaining(remaining),
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: dark
                          ? LifeOSTokens.textPrimaryDark
                          : LifeOSTokens.textPrimaryLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              ClipRRect(
                borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: LifeOSTokens.spaceUnit,
                  backgroundColor: dark
                      ? LifeOSTokens.surfacesBorderSubtleDark
                      : LifeOSTokens.surfacesBorderSubtleLight,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    LifeOSTokens.pillarHighlight,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsTextButton(
          label: widget.strings.thermalCancel,
          onPressed: widget.onCancel,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: widget.strings.returnToFocus,
          onPressed: widget.onReturn,
        ),
      ],
    );
  }
}
