/// Net Worth Allocation Ring card (TASK-503B, Doc 01 §5 Finance Assets).
///
/// Static donut wrapped in a [RepaintBoundary] separating Liquid Cash,
/// Business Runway, Appreciating Assets and Depreciating Assets. The legend
/// carries label, percentage and exact amount so meaning never relies on color
/// alone (ui-ux-pro-max chart guidance).
library;

import 'dart:math' as math;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/finance/assets/l10n/assets_strings.dart';
import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/amount_text.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Allocation card with the four-slice ring and direct-label legend.
class AllocationRingCard extends StatelessWidget {
  /// Creates the allocation card.
  const AllocationRingCard({
    required this.allocation,
    required this.strings,
    super.key,
  });

  /// Allocation slices from the overview API.
  final NetWorthAllocationDto allocation;

  /// Localized copy.
  final AssetsStrings strings;

  static const double _ringSize = LifeOSTokens.spaceXl * 2;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final total = _dec(allocation.totalNetWorth);
    final slices = <_Slice>[
      _Slice(
        label: strings.liquidCash,
        amount: _dec(allocation.liquidCash),
        color: LifeOSTokens.pillarFinance,
      ),
      _Slice(
        label: strings.businessRunway,
        amount: _dec(allocation.businessRunway),
        color: LifeOSTokens.pillarHighlight,
      ),
      _Slice(
        label: strings.appreciatingAssets,
        amount: _dec(allocation.appreciatingAssets),
        color: LifeOSTokens.pillarHealth,
      ),
      _Slice(
        label: strings.depreciatingAssets,
        amount: _dec(allocation.depreciatingAssets),
        color: LifeOSTokens.pillarFamily,
      ),
    ];
    final totalScaled = total.scaled;
    final shares = <int>[];
    for (final slice in slices) {
      final tenths = totalScaled > BigInt.zero
          ? (slice.amount.scaled * BigInt.from(1000) ~/ totalScaled).toInt()
          : 0;
      shares.add(tenths);
    }
    final parts = [
      for (var i = 0; i < slices.length; i++)
        '${slices[i].label} ${_percent(shares[i])}',
    ].join(', ');
    final track = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.allocationTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Center(
            child: RepaintBoundary(
              child: Semantics(
                label: strings.allocationSemantics(parts),
                child: SizedBox.square(
                  dimension: _ringSize,
                  child: CustomPaint(
                    painter: _AllocationRingPainter(
                      shares: shares,
                      colors: [for (final slice in slices) slice.color],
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
                                total.format(),
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                'EGP',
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
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.totalNetWorth,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.space2xs),
          AmountText(
            amount: total,
            currency: 'EGP',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          for (var i = 0; i < slices.length; i++)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: Row(
                children: [
                  _LegendDot(color: slices[i].color),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: Text(
                      slices[i].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  LifeOsTabularText(
                    _percent(shares[i]),
                    style: theme.textTheme.labelMedium,
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  AmountText(
                    amount: slices[i].amount,
                    currency: 'EGP',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static ExactDecimal _dec(String? raw) =>
      ExactDecimal.tryParse(raw) ?? ExactDecimal.zero;

  static String _percent(int tenths) {
    final whole = tenths ~/ 10;
    final fraction = tenths.abs() % 10;
    return fraction == 0 ? '$whole%' : '$whole.$fraction%';
  }
}

class _Slice {
  const _Slice({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final ExactDecimal amount;
  final Color color;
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

class _AllocationRingPainter extends CustomPainter {
  const _AllocationRingPainter({
    required this.shares,
    required this.colors,
    required this.track,
  });

  final List<int> shares;
  final List<Color> colors;
  final Color track;

  static const double _strokeWidth = LifeOSTokens.spaceSm;
  static const double _gapRadians = 0.035;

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
    var totalTenths = 0;
    for (final share in shares) {
      totalTenths += share;
    }
    for (var i = 0; i < shares.length; i++) {
      if (shares[i] <= 0) continue;
      final sweep =
          2 * math.pi * (shares[i] / (totalTenths == 0 ? 1000 : totalTenths));
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = colors[i];
      final drawSweep = sweep > _gapRadians ? sweep - _gapRadians : 0.0;
      canvas.drawArc(rect, start + (_gapRadians / 2), drawSweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_AllocationRingPainter oldDelegate) {
    if (oldDelegate.track != track) return true;
    return oldDelegate.shares != shares || oldDelegate.colors != colors;
  }
}
