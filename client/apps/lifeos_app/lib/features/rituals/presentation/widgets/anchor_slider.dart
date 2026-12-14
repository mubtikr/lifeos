/// The 1–5 Energy / Focus slider (TASK-103B, D11; Doc 02 §2.2 Likert).
library;

import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A labeled 1–5 slider with tabular numerals.
class AnchorSlider extends StatelessWidget {
  /// Creates the slider.
  const AnchorSlider({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  /// The rating's name.
  final String label;

  /// The current rating, 1–5.
  final int value;

  /// Called with the new rating.
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: theme.textTheme.titleSmall),
            ),
            LifeOsTabularText(
              '$value',
              style: theme.textTheme.titleMedium,
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: LifeOSTokens.pillarHighlight,
            inactiveTrackColor: borderColor(context),
            thumbColor: LifeOSTokens.pillarHighlight,
            overlayColor: LifeOSTokens.pillarHighlight.withValues(
              alpha: LifeOSTokens.pillarTintAlpha,
            ),
          ),
          child: Slider(
            value: value.toDouble(),
            min: 1,
            max: 5,
            divisions: 4,
            semanticFormatterCallback: (rating) => '$rating',
            onChanged: (rating) => onChanged(rating.round()),
          ),
        ),
      ],
    );
  }
}
