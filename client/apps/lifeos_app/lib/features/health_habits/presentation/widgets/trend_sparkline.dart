/// Sleep / HRV sparkline painter (TASK-303B plan D4/D16).
///
/// Painted inside a [RepaintBoundary] with token colors only; the series also
/// carries a text summary so the data is never color/shape alone.
library;

import 'package:lifeos_app/features/health_habits/domain/trend_models.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A single-series sparkline with semantics.
class TrendSparkline extends StatelessWidget {
  /// Creates a sparkline over [points].
  const TrendSparkline({
    required this.points,
    required this.semanticLabel,
    super.key,
  });

  /// Chronological points to plot.
  final List<TrendPoint> points;

  /// VoiceOver/TalkBack series summary.
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final track = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return RepaintBoundary(
      child: Semantics(
        label: semanticLabel,
        child: SizedBox(
          height: LifeOSTokens.spaceXl * 1.5,
          width: double.infinity,
          child: CustomPaint(
            painter: _SparklinePainter(
              points: points,
              line: LifeOSTokens.pillarHealth,
              baseline: track,
            ),
          ),
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.points,
    required this.line,
    required this.baseline,
  });

  final List<TrendPoint> points;
  final Color line;
  final Color baseline;

  static const double _baselineStroke = LifeOSTokens.spaceUnit / 8;
  static const double _lineStroke = LifeOSTokens.spaceUnit / 4;
  static const double _dotRadius = LifeOSTokens.spaceUnit * 0.375;

  @override
  void paint(Canvas canvas, Size size) {
    final basePaint = Paint()
      ..color = baseline
      ..strokeWidth = _baselineStroke;
    canvas.drawLine(
      Offset(0, size.height - _baselineStroke),
      Offset(size.width, size.height - _baselineStroke),
      basePaint,
    );
    if (points.isEmpty) return;
    final values = points.map((point) => point.value).toList();
    var minValue = values.first;
    var maxValue = values.first;
    for (final value in values) {
      if (value < minValue) minValue = value;
      if (value > maxValue) maxValue = value;
    }
    final span = (maxValue - minValue).abs() < 0.0001
        ? 1.0
        : maxValue - minValue;
    final linePaint = Paint()
      ..color = line
      ..strokeWidth = _lineStroke
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dotPaint = Paint()..color = line;
    if (points.length == 1) {
      canvas.drawCircle(
        Offset(size.width / 2, size.height / 2),
        _dotRadius,
        dotPaint,
      );
      return;
    }
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final dx = size.width * (i / (points.length - 1));
      final normalized = (points[i].value - minValue) / span;
      final dy =
          size.height -
          _dotRadius -
          normalized * (size.height - _dotRadius * 2);
      if (i == 0) {
        path.moveTo(dx, dy);
      } else {
        path.lineTo(dx, dy);
      }
    }
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(_SparklinePainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.line != line ||
      oldDelegate.baseline != baseline;
}
