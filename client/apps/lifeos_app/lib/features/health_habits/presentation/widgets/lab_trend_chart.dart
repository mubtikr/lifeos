/// Biomarker trend line with reference band (TASK-304B plan D10, §4.8).
///
/// A line-with-band plot computed client-side from flat `listLabResults`
/// rows: the reference band (`ref_low..ref_high`) is a soft Vitality Emerald
/// tint, the latest point is Coral Crimson when out of range, and every chart
/// carries a text summary in `Semantics` (ui-ux-pro-max: never hue alone,
/// custom painter for small series).
library;

import 'package:lifeos_app/features/health_habits/domain/lab_trend_models.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The sparkline-style trend painter for one biomarker series.
class LabTrendChart extends StatelessWidget {
  /// Creates the chart for [series].
  const LabTrendChart({
    required this.series,
    required this.semanticsLabel,
    super.key,
  });

  /// The series to plot.
  final LabSeries series;

  /// Screen-reader summary of the latest value and range state.
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final outOfRange = series.outOfRange ?? false;
    final lineColor = outOfRange
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.pillarHealth;
    final bandColor = LifeOSTokens.pillarHealth.withValues(
      alpha: LifeOSTokens.pillarTintAlpha,
    );
    final gridColor = theme.brightness == Brightness.dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final labelColor = LifeOsTheme.mutedText(theme.brightness);
    return Semantics(
      container: true,
      label: semanticsLabel,
      child: RepaintBoundary(
        child: SizedBox(
          height: LifeOSTokens.spaceXl + LifeOSTokens.spaceSm,
          width: double.infinity,
          child: CustomPaint(
            painter: _LabTrendPainter(
              series: series,
              lineColor: lineColor,
              bandColor: bandColor,
              gridColor: gridColor,
              labelColor: labelColor,
              outOfRange: outOfRange,
            ),
          ),
        ),
      ),
    );
  }
}

class _LabTrendPainter extends CustomPainter {
  const _LabTrendPainter({
    required this.series,
    required this.lineColor,
    required this.bandColor,
    required this.gridColor,
    required this.labelColor,
    required this.outOfRange,
  });

  final LabSeries series;
  final Color lineColor;
  final Color bandColor;
  final Color gridColor;
  final Color labelColor;
  final bool outOfRange;

  @override
  void paint(Canvas canvas, Size size) {
    final points = series.points;
    if (points.isEmpty) return;
    const pad = LifeOSTokens.spaceXs;
    const left = pad;
    final right = size.width - pad;
    const top = pad;
    final bottom = size.height - pad;
    if (right <= left || bottom <= top) return;

    // Value range spans every point plus both reference bounds.
    var minValue = points.first.value.toDouble();
    var maxValue = minValue;
    for (final point in points) {
      final value = point.value.toDouble();
      if (value < minValue) minValue = value;
      if (value > maxValue) maxValue = value;
    }
    final low = series.refLow?.toDouble();
    final high = series.refHigh?.toDouble();
    if (low != null) {
      if (low < minValue) minValue = low;
      if (low > maxValue) maxValue = low;
    }
    if (high != null) {
      if (high > maxValue) maxValue = high;
      if (high < minValue) minValue = high;
    }
    if (maxValue == minValue) {
      // Flat series: pad the axis so the point renders mid-height.
      minValue -= 1;
      maxValue += 1;
    }

    double yFor(double value) =>
        bottom - ((value - minValue) / (maxValue - minValue)) * (bottom - top);
    double xFor(int index) {
      if (points.length == 1) return (left + right) / 2;
      return left + (index / (points.length - 1)) * (right - left);
    }

    // Reference band.
    if (low != null || high != null) {
      final bandTop = yFor(high ?? maxValue);
      final bandBottom = yFor(low ?? minValue);
      canvas.drawRect(
        Rect.fromLTRB(left, bandTop, right, bandBottom),
        Paint()..color = bandColor,
      );
    }

    // Baseline.
    canvas.drawLine(
      Offset(left, bottom),
      Offset(right, bottom),
      Paint()
        ..color = gridColor
        ..strokeWidth = 1,
    );

    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final offset = Offset(xFor(i), yFor(points[i].value.toDouble()));
      if (i == 0) {
        path.moveTo(offset.dx, offset.dy);
      } else {
        path.lineTo(offset.dx, offset.dy);
      }
    }
    if (points.length > 1) {
      canvas.drawPath(
        path,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    const dotRadius = LifeOSTokens.spaceXs / 2;
    for (var i = 0; i < points.length; i++) {
      final latest = i == points.length - 1;
      final offset = Offset(xFor(i), yFor(points[i].value.toDouble()));
      final color = latest && outOfRange
          ? LifeOSTokens.statusUrgent
          : lineColor;
      canvas.drawCircle(
        offset,
        latest ? dotRadius + 1 : dotRadius - 1,
        Paint()..color = color,
      );
      if (latest) {
        canvas.drawCircle(
          offset,
          dotRadius + 1,
          Paint()
            ..color = labelColor.withValues(alpha: 0.4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LabTrendPainter oldDelegate) =>
      oldDelegate.series != series ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.bandColor != bandColor ||
      oldDelegate.outOfRange != outOfRange;
}
