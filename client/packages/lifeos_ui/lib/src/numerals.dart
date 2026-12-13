import 'package:material_ui/material_ui.dart';

/// Tabular numerals for counters, balances and clocks (Doc 01 §4-5, §8-7).
TextStyle tabularNumerals(TextStyle base) =>
    base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

/// Convenience text widget applying [tabularNumerals] to a shared style.
class LifeOsTabularText extends StatelessWidget {
  /// Creates tabular-numeral text.
  const LifeOsTabularText(
    this.data, {
    this.style,
    this.textAlign,
    this.maxLines,
    super.key,
  });

  /// The numeric string to render.
  final String data;

  /// Base style; tabular figures are added on top.
  final TextStyle? style;

  /// Directional-safe alignment (start/end, never left/right).
  final TextAlign? textAlign;

  /// Optional line cap; long values ellipsize instead of overflowing.
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final resolved = style ?? DefaultTextStyle.of(context).style;
    return Text(
      data,
      style: tabularNumerals(resolved),
      textAlign: textAlign ?? TextAlign.start,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}
