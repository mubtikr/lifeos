/// The 2-second morning subjective energy slider, 1–5 (Doc 03 §3.2-7
/// zero-hardware mode, task spec "manual slider when no wearable connected").
library;

import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_numerals.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Token-only 1–5 subjective energy slider with a 48dp touch target.
class SubjectiveEnergySlider extends StatefulWidget {
  /// Creates the subjective energy slider.
  const SubjectiveEnergySlider({
    required this.value,
    required this.onChanged,
    super.key,
  });

  /// Current rating 1–5.
  final int value;

  /// Called with the committed rating when the user releases the thumb.
  final ValueChanged<int> onChanged;

  @override
  State<SubjectiveEnergySlider> createState() => _SubjectiveEnergySliderState();
}

class _SubjectiveEnergySliderState extends State<SubjectiveEnergySlider> {
  late int _value = widget.value.clamp(1, 5);

  @override
  void didUpdateWidget(SubjectiveEnergySlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _value = widget.value.clamp(1, 5);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                strings.sliderLabel,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            HealthNumerals(
              strings.sliderValue(_value),
              style: theme.textTheme.titleSmall?.copyWith(
                color: LifeOSTokens.pillarHealth,
              ),
            ),
          ],
        ),
        Semantics(
          label: strings.sliderLabel,
          value: strings.sliderValue(_value),
          child: SizedBox(
            height: LifeOSTokens.spaceTouchTarget,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: LifeOSTokens.pillarHealth,
                inactiveTrackColor: theme.brightness == Brightness.dark
                    ? LifeOSTokens.surfacesBorderSubtleDark
                    : LifeOSTokens.surfacesBorderSubtleLight,
                thumbColor: LifeOSTokens.pillarHealth,
                overlayColor: LifeOSTokens.pillarHealth.withValues(
                  alpha: LifeOSTokens.pillarTintAlpha,
                ),
              ),
              child: Slider(
                value: _value.toDouble(),
                min: 1,
                max: 5,
                divisions: 4,
                label: strings.sliderValue(_value),
                onChanged: (next) => setState(() => _value = next.round()),
                onChangeEnd: (next) => widget.onChanged(next.round()),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
