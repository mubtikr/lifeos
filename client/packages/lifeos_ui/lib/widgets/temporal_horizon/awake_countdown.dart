/// Tabular remaining-awake countdown for the Temporal Horizon Strip
/// (Doc 01 §5-17.1, §8-7).
///
/// The countdown ticks once per minute rather than once per frame — a 1-minute
/// cadence is all the copy needs, and it keeps the 120 Hz budget untouched.
/// The ticking text sits inside its own [RepaintBoundary] (Doc 01 §8-2) and
/// uses [LifeOsTabularText] so digits never jitter (Doc 01 §8-7).
library;

import 'dart:async';

import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:lifeos_ui/src/numerals.dart';
import 'package:material_ui/material_ui.dart';

/// `Xh YYm awake left`-style countdown to the sleep anchor.
///
/// The caller supplies the formatting function so the widget stays
/// app-agnostic (localized copy lives in the app's ARB files).
class AwakeCountdown extends StatefulWidget {
  /// Creates the countdown.
  const AwakeCountdown({
    required this.sleepAt,
    required this.now,
    required this.format,
    this.tick = true,
    this.clock,
    this.style,
    super.key,
  });

  /// The sleep boundary the countdown targets.
  final DateTime sleepAt;

  /// Reference moment; the initial value when [tick] is false (tests/goldens).
  final DateTime now;

  /// Formats the remaining duration into localized copy.
  final String Function(Duration remaining) format;

  /// Whether the widget advances itself once per minute.
  final bool tick;

  /// Source of the advancing moment; defaults to the device wall clock.
  ///
  /// Callers presenting another city's anchors must inject that city's clock
  /// (for example a fixed-offset conversion) so the tick never jumps to the
  /// device's timezone.
  final DateTime Function()? clock;

  /// Optional text style; tabular figures are applied on top.
  final TextStyle? style;

  @override
  State<AwakeCountdown> createState() => _AwakeCountdownState();
}

class _AwakeCountdownState extends State<AwakeCountdown> {
  late DateTime _now = widget.now;
  Timer? _timer;

  DateTime _readClock() => widget.clock?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.tick) {
      _timer = Timer.periodic(const Duration(minutes: 1), (_) {
        if (!mounted) return;
        setState(() => _now = _readClock());
      });
    }
  }

  @override
  void didUpdateWidget(AwakeCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sleepAt != widget.sleepAt ||
        oldWidget.now != widget.now ||
        oldWidget.tick != widget.tick) {
      _timer?.cancel();
      _timer = null;
      _now = widget.now;
      if (widget.tick) {
        _timer = Timer.periodic(const Duration(minutes: 1), (_) {
          if (!mounted) return;
          setState(() => _now = _readClock());
        });
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.sleepAt.difference(_now);
    final safe = remaining.isNegative ? Duration.zero : remaining;
    final theme = Theme.of(context);
    return RepaintBoundary(
      child: LifeOsTabularText(
        widget.format(safe),
        style:
            widget.style ??
            theme.textTheme.labelLarge?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
        textAlign: TextAlign.start,
        maxLines: 1,
      ),
    );
  }
}
