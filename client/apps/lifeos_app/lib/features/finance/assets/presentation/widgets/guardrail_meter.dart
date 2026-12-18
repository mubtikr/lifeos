/// Safety Guardrail Meter (TASK-503B, Doc 01 §5 Finance Assets).
///
/// Renders the server-evaluated READY / BLOCKED_OVEREXTENDED verdict together
/// with every anti-overextension gate: 6-month cash floor, single-asset net
/// worth cap, monthly TCO income burden, trade-in swap gap and Safe-to-Buy
/// targets. Pass/fail is always carried by icon + label, never color alone.
library;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/finance/assets/l10n/assets_strings.dart';
import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_app/features/finance/l10n/finance_dates.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Guardrail meter for one upgrade goal.
class GuardrailMeter extends StatelessWidget {
  /// Creates a guardrail meter.
  const GuardrailMeter({
    required this.report,
    required this.strings,
    super.key,
  });

  /// Server evaluation for the goal.
  final GuardrailReportDto report;

  /// Localized copy.
  final AssetsStrings strings;

  /// True when the goal passes every gate.
  bool get isReady => report.verdict == 'READY';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final verdictColor = isReady
        ? LifeOSTokens.statusPositive
        : LifeOSTokens.statusUrgent;
    final verdictLabel = isReady
        ? strings.verdictReady
        : strings.verdictBlocked;
    final divider = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final tradeInGap = report.tradeInGap;
    final tradeInResale = ExactDecimal.tryParse(tradeInGap.currentResaleValue);
    final hasTradeIn =
        tradeInResale != null && tradeInResale.compareTo(ExactDecimal.zero) > 0;
    final safeDate = _parseCalendarDate(report.safeToBuyDate);
    return Semantics(
      container: true,
      label: '${strings.guardrailTitle}: $verdictLabel',
      child: Container(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        decoration: BoxDecoration(
          color: dark
              ? LifeOSTokens.surfacesSunkenDark
              : LifeOSTokens.surfacesSunkenLight,
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
          border: Border.all(color: divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.space2xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  strings.guardrailTitle,
                  style: theme.textTheme.titleSmall,
                ),
                _VerdictBadge(
                  label: verdictLabel,
                  color: verdictColor,
                  ready: isReady,
                ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            _GateRow(
              label: strings.cashFloorLabel,
              detail: strings.cashFloorDetail(
                _money(report.postPurchaseLiquidCash),
                _money(report.emergencyCashFloor),
              ),
              passed: report.cashFloorOk,
              strings: strings,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            _GateRow(
              label: strings.netWorthCapLabel,
              detail: strings.netWorthCapDetail(
                _pct(report.singleAssetSharePct),
                '30',
              ),
              passed: report.assetCapOk,
              strings: strings,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            _GateRow(
              label: strings.incomeBurdenLabel,
              detail: strings.incomeBurdenDetail(
                _pct(report.incomeBurdenPct),
                '15',
              ),
              passed: report.incomeBurdenOk,
              strings: strings,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            _TradeInRow(
              label: strings.tradeInGapLabel,
              detail: hasTradeIn
                  ? strings.tradeInGapDetail(
                      _money(tradeInGap.targetMedianPrice),
                      _money(tradeInGap.currentResaleValue),
                      _pct(tradeInGap.bufferPct),
                      _money(tradeInGap.netCashGap),
                    )
                  : strings.noTradeIn,
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            Divider(height: 1, color: divider),
            const SizedBox(height: LifeOSTokens.spaceSm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isReady ? Icons.event_available_outlined : Icons.timelapse,
                  size: 18,
                  color: isReady ? verdictColor : secondary,
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.safeToBuyLabel,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: secondary,
                        ),
                      ),
                      const SizedBox(height: LifeOSTokens.space2xs),
                      Text(
                        isReady
                            ? strings.safeToBuyNow
                            : safeDate != null
                            ? strings.safeToBuyProjected(
                                financeDateLabel(
                                  safeDate,
                                  arabic: strings.isArabic,
                                ),
                              )
                            : strings.safeToBuyLabel,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: isReady ? verdictColor : null,
                        ),
                      ),
                      const SizedBox(height: LifeOSTokens.space2xs),
                      Text(
                        strings.safeToBuyTargets(
                          _money(report.safeToBuyNetWorth),
                          _money(report.safeToBuyLiquidCash),
                          _money(report.safeToBuyMonthlyIncome),
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Parses the API's `yyyy-MM-dd` calendar date as UTC so the displayed day
  /// never shifts with the device timezone.
  static DateTime? _parseCalendarDate(String? raw) {
    if (raw == null) return null;
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw);
    if (match == null) return null;
    return DateTime.utc(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  static String _money(String raw) {
    final value = ExactDecimal.tryParse(raw);
    if (value == null) return raw;
    return _trim(value.format());
  }

  static String _pct(String raw) {
    final value = ExactDecimal.tryParse(raw);
    return value == null ? raw : _trim(value.format());
  }

  static String _trim(String formatted) {
    if (!formatted.contains('.')) return formatted;
    final trimmed = formatted.replaceFirst(RegExp(r'0+$'), '');
    return trimmed.endsWith('.')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }
}

class _VerdictBadge extends StatelessWidget {
  const _VerdictBadge({
    required this.label,
    required this.color,
    required this.ready,
  });

  final String label;
  final Color color;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: dark ? 0.22 : 0.14),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.space2xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              ready ? Icons.check_circle_outline : Icons.block,
              size: 14,
              color: color,
            ),
            const SizedBox(width: LifeOSTokens.space2xs),
            Flexible(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GateRow extends StatelessWidget {
  const _GateRow({
    required this.label,
    required this.detail,
    required this.passed,
    required this.strings,
  });

  final String label;
  final String detail;
  final bool passed;
  final AssetsStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final color = passed
        ? LifeOSTokens.statusPositive
        : LifeOSTokens.statusUrgent;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 2),
          child: Icon(
            passed ? Icons.check_circle_outline : Icons.error_outline,
            size: 18,
            color: color,
          ),
        ),
        const SizedBox(width: LifeOSTokens.spaceXs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(label, style: theme.textTheme.labelMedium),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Text(
                    passed ? strings.gatePass : strings.gateFail,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: LifeOSTokens.space3xs),
              Text(
                detail,
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TradeInRow extends StatelessWidget {
  const _TradeInRow({required this.label, required this.detail});

  final String label;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsetsDirectional.only(top: 2),
          child: Icon(
            Icons.swap_horiz,
            size: 18,
            color: LifeOSTokens.pillarFinance,
          ),
        ),
        const SizedBox(width: LifeOSTokens.spaceXs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelMedium),
              const SizedBox(height: LifeOSTokens.space3xs),
              Text(
                detail,
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
