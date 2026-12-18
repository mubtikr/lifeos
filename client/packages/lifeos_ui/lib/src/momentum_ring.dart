import 'dart:math' as math;

import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:lifeos_ui/src/numerals.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic momentum ring, 0–100 % (Doc 01 §1-5: a 45-day streak never
/// resets for one sick day). The ticking arc sits inside a [RepaintBoundary]
/// (Doc 01 §8-2) and skips animation when reduce-motion is on (Doc 01 §8-8).
/// The centre label uses the AA primary text token on light surfaces.
class MomentumRing extends StatefulWidget {
  /// Creates a ring for [value] (0–100).
  const MomentumRing({
    required this.value,
    this.pillarColor,
    this.size = 96,
    this.strokeWidth = 8,
    this.semanticLabel,
    super.key,
  });

  /// Momentum percentage; values outside 0–100 are clamped when painted.
  final double value;

  /// Semantic pillar color; defaults to the Dawn Gold highlight pillar.
  final Color? pillarColor;

  /// Diameter in logical pixels (token-scaled by callers when needed).
  final double size;

  /// Ring thickness in logical pixels.
  final double strokeWidth;

  /// VoiceOver label; falls back to the percentage.
  final String? semanticLabel;

  @override
  State<MomentumRing> createState() => _MomentumRingState();
}

class _MomentumRingState extends State<MomentumRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: LifeOSTokens.motionMax,
  )..value = 0;
  late final Animation<double> _animation = CurvedAnimation(
    parent: _controller,
    curve: LifeOSTokens.motionCurveEaseOutCubic,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (LifeOsMotion.reducedOf(context)) {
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
    final pillar =
        widget.pillarColor ??
        (dark
            ? LifeOSTokens.pillarHighlight
            : LifeOSTokens.pillarInkHighlightLight);
    final track = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final labelColor = dark ? pillar : LifeOSTokens.textPrimaryLight;
    return RepaintBoundary(
      child: Semantics(
        label: widget.semanticLabel ?? '${widget.value.round()}%',
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: _animation,
            builder: (context, child) => CustomPaint(
              painter: _MomentumPainter(
                progress: (widget.value / 100) * _animation.value,
                pillar: pillar,
                track: track,
                strokeWidth: widget.strokeWidth,
              ),
              child: Center(
                child: Text(
                  '${widget.value.round()}%',
                  style: tabularNumerals(
                    theme.textTheme.titleMedium ?? const TextStyle(),
                  ).copyWith(color: labelColor),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MomentumPainter extends CustomPainter {
  const _MomentumPainter({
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
  bool shouldRepaint(_MomentumPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.pillar != pillar ||
      oldDelegate.track != track ||
      oldDelegate.strokeWidth != strokeWidth;
}
