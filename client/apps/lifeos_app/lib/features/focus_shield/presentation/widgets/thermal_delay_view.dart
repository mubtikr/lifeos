import 'package:lifeos_app/features/focus_shield/l10n/focus_shield_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Channel A: the 180-second blank thermal delay (Doc 02 §2.3).
///
/// The ticking counter lives inside a `RepaintBoundary` so the rest of the
/// screen never repaints (Doc 01 §8-2), and the digits are tabular (Doc 01
/// §8-7). When the countdown reaches zero it calls [onCompleted]; the flow
/// returns to the channel sheet — only the Emergency pass unlocks.
class ThermalDelayView extends StatefulWidget {
  /// Creates the thermal delay view.
  const ThermalDelayView({
    required this.strings,
    required this.remainingSeconds,
    required this.onCompleted,
    required this.onReturn,
    super.key,
  });

  /// Localized copy.
  final FocusShieldStrings strings;

  /// The full countdown length at mount (180 s).
  final int remainingSeconds;

  /// Called once the countdown finishes.
  final VoidCallback onCompleted;

  /// Returns to the Highlight screen.
  final VoidCallback onReturn;

  @override
  State<ThermalDelayView> createState() => _ThermalDelayViewState();
}

class _ThermalDelayViewState extends State<ThermalDelayView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.remainingSeconds),
  );

  @override
  void initState() {
    super.initState();
    _controller
      ..addStatusListener(_onStatus)
      ..forward();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      widget.onCompleted();
    }
  }

  @override
  void dispose() {
    _controller
      ..removeStatusListener(_onStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: LifeOsTheme.secondaryText(theme.brightness),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.strings.thermalTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(widget.strings.thermalBody, style: secondary),
        const SizedBox(height: LifeOSTokens.spaceMd),
        LifeOsSurface(
          child: Center(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final remainingMillis =
                      (widget.remainingSeconds * 1000 * (1 - _controller.value))
                          .round();
                  final remaining = (remainingMillis / 1000).ceil();
                  return LifeOsTabularText(
                    widget.strings.thermalRemaining(remaining),
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: dark
                          ? LifeOSTokens.textPrimaryDark
                          : LifeOSTokens.textPrimaryLight,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsTextButton(
          label: widget.strings.returnToFocus,
          onPressed: widget.onReturn,
        ),
      ],
    );
  }
}
