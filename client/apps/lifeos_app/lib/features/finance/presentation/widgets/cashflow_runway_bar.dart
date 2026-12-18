/// Monthly Cashflow vs. Business Runway dual bar (TASK-204B plan D8).
library;

import 'package:lifeos_app/features/finance/domain/finance_analytics.dart';
import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/amount_text.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Token-colored bars comparing the month's cashflow and the runway estimate.
class CashflowRunwayBar extends StatelessWidget {
  /// Creates the cashflow/runway card.
  const CashflowRunwayBar({
    required this.cashflow,
    required this.runway,
    required this.strings,
    required this.currency,
    super.key,
  });

  /// Current month's cashflow summary.
  final MonthlyCashflow cashflow;

  /// Runway estimate over the trailing 3-month overhead.
  final RunwaySummary runway;

  /// Localized copy.
  final FinanceStrings strings;

  /// ISO-4217 currency of the active wallet group.
  final String currency;

  /// Full bar length on the runway scale (12 months in tenths).
  static const int _runwayScaleTenths = 120;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final income = cashflow.income;
    final expense = cashflow.expense;
    final net = cashflow.net;
    final maxFlow = _max(_max(income, expense), _abs(net));
    final flowFraction = maxFlow.isPositive ? maxFlow : ExactDecimal.fromInt(1);
    final runwayFraction = (runway.monthsTenths / _runwayScaleTenths).clamp(
      0.0,
      1.0,
    );
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.cashflowTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Text(
                strings.thisMonthLabel,
                style: theme.textTheme.labelSmall?.copyWith(color: secondary),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          _BarRow(
            label: strings.cashflowIncome,
            value: AmountText(
              amount: income,
              currency: currency,
              style: theme.textTheme.labelMedium,
            ),
            fraction: _fraction(income, flowFraction),
            color: LifeOSTokens.pillarHealth,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          _BarRow(
            label: strings.cashflowExpense,
            value: AmountText(
              amount: expense,
              currency: currency,
              style: theme.textTheme.labelMedium,
            ),
            fraction: _fraction(expense, flowFraction),
            color: LifeOSTokens.statusWarning,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          _BarRow(
            label: strings.cashflowNet,
            value: AmountText(
              amount: _abs(net),
              currency: currency,
              sign: net.isNegative ? '-' : '+',
              style: theme.textTheme.labelMedium,
            ),
            fraction: _fraction(_abs(net), flowFraction),
            color: LifeOSTokens.pillarFinance,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          if (runway.hasOverhead) ...[
            _BarRow(
              label: strings.runwayLabel,
              value: LifeOsTabularText(
                strings.runwayMonths(runway.monthsLabel),
                style: theme.textTheme.labelMedium,
              ),
              fraction: runwayFraction,
              color: LifeOSTokens.pillarFinance,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.runwayExplanation,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
          ] else
            Text(
              strings.runwayNoData,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
        ],
      ),
    );
  }

  static ExactDecimal _abs(ExactDecimal value) =>
      value.isNegative ? -value : value;

  static ExactDecimal _max(ExactDecimal a, ExactDecimal b) =>
      a.compareTo(b) >= 0 ? a : b;

  static double _fraction(ExactDecimal value, ExactDecimal max) {
    if (!max.isPositive || !value.isPositive) return 0;
    return (value.scaled.toDouble() / max.scaled.toDouble()).clamp(0.0, 1.0);
  }
}

class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.label,
    required this.value,
    required this.fraction,
    required this.color,
  });

  final String label;
  final Widget value;
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final track = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            value,
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        SizedBox(
          width: double.infinity,
          height: LifeOSTokens.spaceXs,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: track,
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: fraction,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(
                      LifeOSTokens.radiusSheet,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
