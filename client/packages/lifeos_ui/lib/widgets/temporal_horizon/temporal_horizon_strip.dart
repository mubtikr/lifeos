/// The Temporal Horizon Strip (Doc 01 §5-17.1, Doc 02 §2.2).
///
/// A horizontal bar slicing the waking day at the solar prayer anchors —
/// Fajr → Dhuhr → Asr → Maghrib → Isha → Sleep — with Sanctuary Teal anchor
/// ticks, a glowing "You are here" dot and tabular clock times.
///
/// Every colour, radius and spacing value comes from [LifeOSTokens]
/// (Doc 01 §8-1); the ticking/painting output sits inside a [RepaintBoundary]
/// (Doc 01 §8-2). The widget is app-agnostic: copy and anchors are injected
/// through [TemporalHorizonData].
library;

import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:lifeos_ui/widgets/temporal_horizon/temporal_horizon_data.dart';
import 'package:material_ui/material_ui.dart';

/// Horizontal waking-day strip with prayer anchors and a "now" marker.
class TemporalHorizonStrip extends StatelessWidget {
  /// Creates the strip.
  const TemporalHorizonStrip({
    required this.data,
    this.height = 88,
    super.key,
  });

  /// The day's anchors and the current moment.
  final TemporalHorizonData data;

  /// Total strip height (track plus label row), in logical pixels.
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    const anchorColor = LifeOSTokens.pillarSpiritual;
    final trackColor = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final elapsedColor = anchorColor.withValues(
      alpha: LifeOSTokens.pillarTintAlpha + 0.26,
    );
    final glowColor = anchorColor.withValues(
      alpha: LifeOSTokens.pillarTintAlpha,
    );
    final labelStyle = (theme.textTheme.labelSmall ?? const TextStyle())
        .copyWith(color: LifeOsTheme.secondaryText(theme.brightness));

    return RepaintBoundary(
      child: Semantics(
        label: data.youAreHereLabel,
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _TemporalHorizonPainter(
              data: data,
              anchorColor: anchorColor,
              trackColor: trackColor,
              elapsedColor: elapsedColor,
              glowColor: glowColor,
              labelStyle: labelStyle,
              clockStyle: labelStyle.copyWith(
                color: dark
                    ? LifeOSTokens.textMutedDark
                    : LifeOSTokens.textMutedLight,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TemporalHorizonPainter extends CustomPainter {
  const _TemporalHorizonPainter({
    required this.data,
    required this.anchorColor,
    required this.trackColor,
    required this.elapsedColor,
    required this.glowColor,
    required this.labelStyle,
    required this.clockStyle,
  });

  final TemporalHorizonData data;
  final Color anchorColor;
  final Color trackColor;
  final Color elapsedColor;
  final Color glowColor;
  final TextStyle labelStyle;
  final TextStyle clockStyle;

  /// Vertical centre of the track inside the strip.
  static const double _trackY = 22;

  /// Track thickness.
  static const double _trackHeight = 6;

  /// Anchor tick height.
  static const double _tickHeight = 14;

  /// "Now" dot radius.
  static const double _dotRadius = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final anchors = data.anchors;
    final axisStart = anchors.first.at;
    final axisEnd = anchors.last.at;
    final axisMinutes = axisEnd.difference(axisStart).inMinutes;
    if (axisMinutes <= 0) return;

    double xFor(DateTime moment) {
      final fraction = moment.difference(axisStart).inMinutes / axisMinutes;
      return (fraction.clamp(0.0, 1.0)) * size.width;
    }

    final trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, _trackY - _trackHeight / 2, size.width, _trackHeight),
      const Radius.circular(_trackHeight / 2),
    );
    canvas.drawRRect(trackRect, Paint()..color = trackColor);

    // Elapsed portion of the waking day.
    final nowX = xFor(data.now);
    if (nowX > 0) {
      final elapsedRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          0,
          _trackY - _trackHeight / 2,
          nowX,
          _trackHeight,
        ),
        const Radius.circular(_trackHeight / 2),
      );
      canvas.drawRRect(elapsedRect, Paint()..color = elapsedColor);
    }

    // Prayer anchors: Sanctuary Teal ticks with a label and clock time.
    // Labels stagger across two rows so close anchors (Isha → Sleep) never
    // overlap.
    final tickPaint = Paint()
      ..color = anchorColor
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const firstRowTop = _trackY + _tickHeight / 2 + 2;
    const rowHeight = 26.0;
    for (var index = 0; index < anchors.length; index++) {
      final anchor = anchors[index];
      final x = xFor(anchor.at);
      canvas.drawLine(
        Offset(x, _trackY - _tickHeight / 2),
        Offset(x, _trackY + _tickHeight / 2),
        tickPaint,
      );
      final rowTop = firstRowTop + (index.isEven ? 0 : rowHeight);
      final label = _layout(anchor.label, labelStyle);
      final clock = _layout(_clock(anchor.at), clockStyle);
      final labelX = (x - label.width / 2).clamp(
        0.0,
        size.width - label.width,
      );
      label.paint(canvas, Offset(labelX, rowTop));
      final clockX = (x - clock.width / 2).clamp(
        0.0,
        size.width - clock.width,
      );
      clock.paint(canvas, Offset(clockX, rowTop + label.height + 1));
    }

    // "You are here": soft static glow plus the solid dot (calm, no pulse —
    // Doc 01 §8-14).
    canvas
      ..drawCircle(
        Offset(nowX, _trackY),
        _dotRadius * 2.6,
        Paint()..color = glowColor,
      )
      ..drawCircle(
        Offset(nowX, _trackY),
        _dotRadius,
        Paint()..color = anchorColor,
      )
      ..drawCircle(
        Offset(nowX, _trackY),
        _dotRadius * 0.42,
        Paint()..color = trackColor,
      );
  }

  static String _clock(DateTime at) {
    final hour = at.hour.toString().padLeft(2, '0');
    final minute = at.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  static TextPainter _layout(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  @override
  bool shouldRepaint(_TemporalHorizonPainter oldDelegate) =>
      oldDelegate.data != data ||
      oldDelegate.anchorColor != anchorColor ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.elapsedColor != elapsedColor ||
      oldDelegate.glowColor != glowColor ||
      oldDelegate.labelStyle != labelStyle ||
      oldDelegate.clockStyle != clockStyle;
}
