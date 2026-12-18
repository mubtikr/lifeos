/// The Temporal Horizon Strip (Doc 01 §5-17.1, Doc 02 §2.2).
///
/// A horizontal bar slicing the waking day at the solar prayer anchors —
/// Fajr → Dhuhr → Asr → Maghrib → Isha → Sleep — with Sanctuary Teal anchor
/// ticks, a glowing "You are here" dot and tabular clock times.
///
/// Every colour, radius, spacing and geometry value comes from
/// [LifeOSTokens] (Doc 01 §8-1); labels paint with the ambient
/// [TextDirection] so Arabic RTL shaping is correct; per-anchor semantics are
/// exposed to assistive tech; the ticking/painting output sits inside a
/// [RepaintBoundary] (Doc 01 §8-2). The widget is app-agnostic: copy and
/// anchors are injected through [TemporalHorizonData].
library;

import 'package:flutter/semantics.dart';
import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:lifeos_ui/widgets/temporal_horizon/temporal_horizon_data.dart';
import 'package:material_ui/material_ui.dart';

/// Left-to-Right Isolate (U+2066).
const String _lri = '\u2066';

/// Pop Directional Isolate (U+2069).
const String _pdi = '\u2069';

/// Wraps a Latin clock string so its digits keep left-to-right order inside
/// an RTL Arabic paragraph (`TextDirection.rtl`).
String _ltrIsolate(String value) => value.isEmpty ? value : '$_lri$value$_pdi';

/// Maps an axis [fraction] (0 = first anchor, 1 = last anchor) to a horizontal
/// pixel offset. LTR progresses left→right; RTL mirrors the axis so the first
/// anchor (Fajr) sits on the right and the day progresses right→left.
@visibleForTesting
double temporalHorizonAnchorX(
  double fraction,
  double width,
  TextDirection textDirection,
) {
  final clamped = fraction.clamp(0.0, 1.0);
  final oriented = textDirection == TextDirection.rtl ? 1.0 - clamped : clamped;
  return oriented * width;
}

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
    final textDirection = Directionality.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    // Grow the strip with text scaling so the two staggered label rows never
    // clip at 1.3× (or larger) accessibility scales.
    final scale = _temporalHorizonTextScale(labelStyle, textScaler);
    return RepaintBoundary(
      child: Semantics(
        label: data.youAreHereLabel,
        container: true,
        child: SizedBox(
          height: height * scale,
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
              textDirection: textDirection,
              textScaler: textScaler,
            ),
          ),
        ),
      ),
    );
  }
}

double _temporalHorizonTextScale(TextStyle style, TextScaler textScaler) {
  final base = style.fontSize ?? 11;
  if (base <= 0) return 1;
  return (textScaler.scale(base) / base).clamp(0.5, 4.0);
}

class _TemporalHorizonPainter extends CustomPainter {
  const _TemporalHorizonPainter({
    required this.data,
    required this.textDirection,
    required this.anchorColor,
    required this.trackColor,
    required this.elapsedColor,
    required this.glowColor,
    required this.labelStyle,
    required this.clockStyle,
    required this.textScaler,
  });

  final TemporalHorizonData data;
  final TextDirection textDirection;
  final Color anchorColor;
  final Color trackColor;
  final Color elapsedColor;
  final Color glowColor;
  final TextStyle labelStyle;
  final TextStyle clockStyle;
  final TextScaler textScaler;

  /// Vertical centre of the track inside the strip (token geometry).
  static const double _trackY = LifeOSTokens.horizonTrackInset;

  /// Track thickness.
  static const double _trackHeight = LifeOSTokens.horizonTrackHeight;

  /// Anchor tick height.
  static const double _tickHeight = LifeOSTokens.horizonTickHeight;

  /// "Now" dot radius.
  static const double _dotRadius = LifeOSTokens.horizonDotRadius;

  /// Label row height.
  static const double _rowHeight = LifeOSTokens.horizonRowHeight;

  double _xFor(Size size, DateTime moment) {
    final anchors = data.anchors;
    final axisMinutes = anchors.last.at.difference(anchors.first.at).inMinutes;
    if (axisMinutes <= 0) return 0;
    final fraction =
        moment.difference(anchors.first.at).inMinutes / axisMinutes;
    return temporalHorizonAnchorX(fraction, size.width, textDirection);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final anchors = data.anchors;
    if (axesInvalid(anchors)) return;

    final trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, _trackY - _trackHeight / 2, size.width, _trackHeight),
      const Radius.circular(_trackHeight / 2),
    );
    canvas.drawRRect(trackRect, Paint()..color = trackColor);

    // Elapsed portion of the waking day, growing from the start edge
    // (left in LTR, right in RTL) to the "now" marker.
    final nowX = _xFor(size, data.now);
    final elapsedStart = textDirection == TextDirection.rtl ? nowX : 0.0;
    final elapsedEnd = textDirection == TextDirection.rtl ? size.width : nowX;
    if (elapsedEnd > elapsedStart) {
      final elapsedRect = RRect.fromRectAndRadius(
        Rect.fromLTRB(
          elapsedStart,
          _trackY - _trackHeight / 2,
          elapsedEnd,
          _trackY + _trackHeight / 2,
        ),
        const Radius.circular(_trackHeight / 2),
      );
      canvas.drawRRect(elapsedRect, Paint()..color = elapsedColor);
    }

    // Prayer anchors: Sanctuary Teal ticks with a label and clock time.
    // Labels stagger across two rows so close anchors (Isha → Sleep) never
    // overlap; row height grows with text scaling so 1.3× stays legible.
    final tickPaint = Paint()
      ..color = anchorColor
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const firstRowTop = _trackY + _tickHeight / 2 + LifeOSTokens.space3xs;
    final textScale = _temporalHorizonTextScale(labelStyle, textScaler);
    final staggerRows = LifeOSTokens.horizonStaggerRows.toInt();
    final rowHeight = _rowHeight * textScale;
    for (var index = 0; index < anchors.length; index++) {
      final anchor = anchors[index];
      final x = _xFor(size, anchor.at);
      canvas.drawLine(
        Offset(x, _trackY - _tickHeight / 2),
        Offset(x, _trackY + _tickHeight / 2),
        tickPaint,
      );
      final row = staggerRows <= 0 ? 0 : index % staggerRows;
      final rowTop = firstRowTop + row * rowHeight;
      final label = _layout(anchor.label, labelStyle, size.width);
      final clockText = textDirection == TextDirection.rtl
          ? _ltrIsolate(_clock(anchor.at))
          : _clock(anchor.at);
      final clock = _layout(clockText, clockStyle, size.width);
      final labelX = (x - label.width / 2).clamp(
        0.0,
        (size.width - label.width).clamp(0.0, double.infinity),
      );
      label.paint(canvas, Offset(labelX, rowTop));
      final clockX = (x - clock.width / 2).clamp(
        0.0,
        (size.width - clock.width).clamp(0.0, double.infinity),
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

  static bool axesInvalid(List<TemporalHorizonAnchor> anchors) =>
      anchors.length < 2 ||
      anchors.last.at.difference(anchors.first.at).inMinutes <= 0;

  static String _clock(DateTime at) {
    final hour = at.hour.toString().padLeft(2, '0');
    final minute = at.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  TextPainter _layout(String text, TextStyle style, double maxWidth) =>
      TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth);

  @override
  SemanticsBuilderCallback get semanticsBuilder => (size) {
    final anchors = data.anchors;
    if (axesInvalid(anchors)) return const [];
    final nodes = <CustomPainterSemantics>[
      for (final anchor in anchors)
        CustomPainterSemantics(
          rect: Rect.fromCenter(
            center: Offset(_xFor(size, anchor.at), _trackY),
            width: LifeOSTokens.spaceTouchTarget,
            height: LifeOSTokens.spaceTouchTarget,
          ),
          properties: SemanticsProperties(
            label: '${anchor.label} ${_clock(anchor.at)}',
            textDirection: textDirection,
          ),
        ),
    ];
    final nowX = _xFor(size, data.now);
    nodes.add(
      CustomPainterSemantics(
        rect: Rect.fromCenter(
          center: Offset(nowX, _trackY),
          width: LifeOSTokens.spaceTouchTarget,
          height: LifeOSTokens.spaceTouchTarget,
        ),
        properties: SemanticsProperties(
          label: data.youAreHereLabel,
          textDirection: textDirection,
        ),
      ),
    );
    return nodes;
  };

  @override
  bool shouldRepaint(_TemporalHorizonPainter oldDelegate) =>
      oldDelegate.data != data ||
      oldDelegate.textDirection != textDirection ||
      oldDelegate.anchorColor != anchorColor ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.elapsedColor != elapsedColor ||
      oldDelegate.glowColor != glowColor ||
      oldDelegate.labelStyle != labelStyle ||
      oldDelegate.clockStyle != clockStyle ||
      oldDelegate.textScaler != textScaler;

  @override
  bool shouldRebuildSemantics(_TemporalHorizonPainter oldDelegate) =>
      shouldRepaint(oldDelegate);
}
