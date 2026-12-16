/// Calm Vitality Emerald Fasted Coffee/Meal Buffer countdown pill
/// (TASK-304B plan D7, Doc 03 §3.4-2, Doc 07 §6.7-60).
///
/// Rendered in the Temporal Horizon card after a fasted dose is logged
/// ("Fasted window · Coffee/meal safe in 38m"). Ticks once per minute inside
/// its own `RepaintBoundary` with an injectable clock (`tick: false` for
/// goldens), mirroring `AwakeCountdown`; hides itself the minute the buffer
/// elapses.
library;

import 'dart:async';

import 'package:lifeos_app/features/health_habits/domain/regimen_buffer.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The ticking fasted-buffer pill.
class FastedBufferPill extends StatefulWidget {
  /// Creates the buffer pill for an active [buffer].
  const FastedBufferPill({
    required this.buffer,
    this.clock,
    this.tick = true,
    super.key,
  });

  /// The active buffer (taken instant + safe coffee/meal instant).
  final RegimenBufferView buffer;

  /// Injectable clock for tests/goldens; wall clock when null.
  final DateTime Function()? clock;

  /// Whether the countdown advances once per minute.
  final bool tick;

  @override
  State<FastedBufferPill> createState() => _FastedBufferPillState();
}

class _FastedBufferPillState extends State<FastedBufferPill> {
  Timer? _timer;
  late DateTime _now;

  DateTime _readClock() => widget.clock?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _now = _readClock();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant FastedBufferPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.buffer.regimenId != widget.buffer.regimenId ||
        oldWidget.buffer.safeAt != widget.buffer.safeAt ||
        oldWidget.clock != widget.clock) {
      _now = _readClock();
    }
    if (oldWidget.tick != widget.tick || oldWidget.clock != widget.clock) {
      _timer?.cancel();
      _startTimer();
    }
  }

  void _startTimer() {
    if (!widget.tick) return;
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted) return;
      setState(() => _now = _readClock());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final minutes = widget.buffer.remainingMinutes(_now);
    if (!widget.buffer.isActive(_now) || minutes <= 0) {
      return const SizedBox.shrink();
    }
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final label = strings.fastedBufferPill(minutes);
    return Semantics(
      container: true,
      label: strings.fastedBufferSemantics(
        widget.buffer.regimenName,
        minutes,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: LifeOSTokens.pillarHealth.withValues(
            alpha: LifeOSTokens.pillarTintAlpha,
          ),
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
          border: Border.all(color: LifeOSTokens.pillarHealth),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: LifeOSTokens.spaceXs,
            vertical: LifeOSTokens.spaceXs / 2,
          ),
          child: RepaintBoundary(
            child: LifeOsTabularText(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.brightness == Brightness.dark
                    ? LifeOSTokens.pillarHealth
                    : LifeOSTokens.textPrimaryLight,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
