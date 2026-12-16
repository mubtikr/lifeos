/// Bidi-safe numeric readout for the health surfaces (Doc 01 §8-11).
///
/// Mixed number/sign/unit runs such as `4 / 5`, `7.1 h`, `+9%` or `35%`
/// reorder inside an RTL Arabic paragraph when laid out in the ambient
/// direction. Wrapping them in an explicit LTR [Directionality] isolates the
/// numeric run so it always renders in logical order while the surrounding
/// copy stays RTL.
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Tabular numeric text always laid out left-to-right inside RTL screens.
class HealthNumerals extends StatelessWidget {
  /// Creates an LTR-isolated tabular readout of [data].
  const HealthNumerals(
    this.data, {
    this.style,
    this.maxLines,
    super.key,
  });

  /// The numeric / mixed-Latin readout to render.
  final String data;

  /// Base text style; tabular figures are added on top.
  final TextStyle? style;

  /// Optional line cap; long values ellipsize instead of overflowing.
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LifeOsTabularText(
        data,
        style: style,
        textAlign: TextAlign.start,
        maxLines: maxLines,
      ),
    );
  }
}
