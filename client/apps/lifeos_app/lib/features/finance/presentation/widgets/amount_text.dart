/// Bidi-safe, tabular amount rendering for Finance (Chapter 2 §6.4).
///
/// Amounts and currency codes stay LTR-isolated even inside RTL Arabic copy,
/// while the literal text remains `"350.00 EGP"` (no invisible control
/// characters) so screen readers and tests read the value verbatim.
library;

import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders an exact decimal amount with its ISO currency, LTR-isolated.
class AmountText extends StatelessWidget {
  /// Creates an amount renderer.
  const AmountText({
    required this.amount,
    required this.currency,
    this.sign,
    this.style,
    this.textAlign,
    this.maxLines = 1,
    super.key,
  });

  /// Exact decimal value.
  final ExactDecimal amount;

  /// ISO-4217 currency code.
  final String currency;

  /// Optional explicit sign prefix (`+`, `-`); omit for plain magnitudes.
  final String? sign;

  /// Base text style.
  final TextStyle? style;

  /// Directional alignment (defaults to start).
  final TextAlign? textAlign;

  /// Maximum lines before ellipsis.
  final int? maxLines;

  /// The rendered literal, e.g. `350.00 EGP` or `-165.00 EGP`.
  String get value => '${sign ?? ''}${amount.format()} $currency';

  @override
  Widget build(BuildContext context) {
    final resolved = style ?? DefaultTextStyle.of(context).style;
    return Text(
      value,
      textDirection: TextDirection.ltr,
      style: tabularNumerals(resolved),
      textAlign: textAlign ?? TextAlign.start,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}
