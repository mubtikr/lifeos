/// Five-bucket intent ring chart in Ledger Cobalt & pillar colors (plan D6).
library;

import 'dart:math' as math;

import 'package:lifeos_app/features/finance/domain/finance_analytics.dart';
import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/amount_text.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Donut ring for the five net-spend intent buckets plus a compact direct-label
/// legend (ui-ux-pro-max chart guidance: ≤5 donut categories, direct % labels,
/// never color-alone — the legend carries label, percentage and amount).
///
/// The chart is static (no ticking animation), wrapped in [RepaintBoundary]
/// per Doc 01 §8-2, and exposes a part-to-whole semantic summary.
class IntentRingChart extends StatelessWidget {
  /// Creates the ring chart.
  const IntentRingChart({
    required this.buckets,
    required this.strings,
    required this.currency,
    super.key,
  });

  /// Five bucket slices (all five always present).
  final List<BucketTotal> buckets;

  /// Localized copy.
  final FinanceStrings strings;

  /// ISO-4217 currency of the active wallet group.
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final track = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    var grand = ExactDecimal.zero;
    for (final bucket in buckets) {
      grand = grand + bucket.total;
    }
    final hasSpending = grand.isPositive;
    final summaryParts = [
      for (final bucket in buckets)
        '${strings.bucketLabel(bucket.bucket)} ${bucket.sharePercent}%',
    ].join(', ');
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.intentRingTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Row(
            children: [
              RepaintBoundary(
                child: Semantics(
                  label: strings.intentRingSemantics(summaryParts),
                  child: SizedBox.square(
                    dimension: _ringSize,
                    child: CustomPaint(
                      painter: _IntentRingPainter(
                        buckets: buckets,
                        track: track,
                      ),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: LifeOSTokens.spaceSm,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                LifeOsTabularText(
                                  grand.format(),
                                  style: theme.textTheme.titleSmall,
                                ),
                                Text(
                                  currency,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: LifeOsTheme.mutedText(
                                      theme.brightness,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceSm),
              Expanded(
                child: hasSpending
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final bucket in buckets)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                bottom: LifeOSTokens.spaceXs,
                              ),
                              child: Row(
                                children: [
                                  _LegendDot(
                                    color: bucketColor(bucket.bucket),
                                  ),
                                  const SizedBox(width: LifeOSTokens.spaceXs),
                                  Expanded(
                                    child: Text(
                                      strings.bucketLabel(bucket.bucket),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                  const SizedBox(width: LifeOSTokens.spaceXs),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      LifeOsTabularText(
                                        '${bucket.sharePercent}%',
                                        style: theme.textTheme.labelMedium,
                                      ),
                                      AmountText(
                                        amount: bucket.total,
                                        currency: currency,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(color: secondary),
                                        textAlign: TextAlign.end,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                        ],
                      )
                    : Text(
                        strings.noSpendingYet,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: secondary,
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: LifeOSTokens.spaceXs,
      height: LifeOSTokens.spaceXs,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// Token-derived ring diameter (2 × spaceXl).
const double _ringSize = LifeOSTokens.spaceXl * 2;

class _IntentRingPainter extends CustomPainter {
  const _IntentRingPainter({required this.buckets, required this.track});

  final List<BucketTotal> buckets;
  final Color track;

  static const double _strokeWidth = LifeOSTokens.spaceSm;
  static const double _gapRadians = 0.03;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - _strokeWidth) / 2;
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..color = track;
    canvas.drawCircle(center, radius, trackPaint);

    var start = -math.pi / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (final bucket in buckets) {
      if (bucket.shareTenths <= 0) continue;
      final sweep = 2 * math.pi * (bucket.shareTenths / 1000);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..color = bucketColor(bucket.bucket);
      final drawSweep = sweep > _gapRadians ? sweep - _gapRadians : 0.0;
      canvas.drawArc(rect, start + (_gapRadians / 2), drawSweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_IntentRingPainter oldDelegate) {
    if (oldDelegate.track != track) return true;
    if (oldDelegate.buckets.length != buckets.length) return true;
    for (var i = 0; i < buckets.length; i++) {
      final a = buckets[i];
      final b = oldDelegate.buckets[i];
      if (a.bucket != b.bucket ||
          a.shareTenths != b.shareTenths ||
          a.total != b.total) {
        return true;
      }
    }
    return false;
  }
}
