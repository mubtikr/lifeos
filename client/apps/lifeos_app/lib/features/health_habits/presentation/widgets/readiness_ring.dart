/// Daily Energy Readiness ring painter (TASK-303B plan D16).
///
/// The ticking arc sits inside a [RepaintBoundary] (Doc 01 §8-2) and skips
/// animation when reduce-motion is on (Doc 01 §8-8), mirroring `MomentumRing`.
/// The numeric value is rendered as tabular text in the centre so color is
/// never the only carrier of meaning (ui-ux-pro-max chart guidance).
library;

import 'dart:math' as math;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Token-colored readiness ring, 0–100 (nullable while calibrating).
class ReadinessRing extends StatefulWidget {
  /// Creates a readiness ring for [value] (0–100; null draws the track only).
  const ReadinessRing({
    required this.value,
    this.centerLabel,
    this.semanticLabel,
    this.size = 120,
    this.strokeWidth = 10,
    super.key,
  });

  /// Readiness percentage; null while calibrating (no score yet).
  final double? value;

  /// Tabular text shown in the ring centre (e.g. `84` or `—`).
  final String? centerLabel;

  /// VoiceOver/TalkBack label.
  final String? semanticLabel;

  /// Diameter in logical pixels.
  final double size;

  /// Ring thickness in logical pixels.
  final double strokeWidth;

  @override
  State<ReadinessRing> createState() => _ReadinessRingState();
}

class _ReadinessRingState extends State<ReadinessRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: LifeOSTokens.motionMax,
  )..value = 0;
  late final Animation<double> _animation = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final track = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    const pillar = LifeOSTokens.pillarHealth;
    final label = widget.centerLabel ?? '—';
    return RepaintBoundary(
      child: Semantics(
        label: widget.semanticLabel ?? label,
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: _animation,
            builder: (context, child) => CustomPaint(
              painter: _ReadinessPainter(
                progress:
                    ((widget.value ?? 0).clamp(0, 100) / 100) *
                    _animation.value,
                pillar: pillar,
                track: track,
                strokeWidth: widget.strokeWidth,
              ),
              child: Center(
                child: LifeOsTabularText(
                  label,
                  style: (theme.textTheme.headlineSmall ?? const TextStyle())
                      .copyWith(color: pillar),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadinessPainter extends CustomPainter {
  const _ReadinessPainter({
    required this.progress,
    required this.pillar,
    required this.track,
    required this.strokeWidth,
  });

  final double progress;
  final Color pillar;
  final Color track;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = track;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = pillar;
    canvas
      ..drawCircle(center, radius, base)
      ..drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0, 1),
        false,
        arc,
      );
  }

  @override
  bool shouldRepaint(_ReadinessPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.pillar != pillar ||
      oldDelegate.track != track ||
      oldDelegate.strokeWidth != strokeWidth;
}
