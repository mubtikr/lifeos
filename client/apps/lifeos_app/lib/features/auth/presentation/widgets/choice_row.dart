import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One selectable option of a [ChoiceRow].
class ChoiceOption<T> {
  /// Creates an option rendering [label] for [value].
  const ChoiceOption({required this.value, required this.label});

  /// The value handed to `onSelected`.
  final T value;

  /// Localized option label.
  final String label;
}

/// Segmented single-choice row shared by the first-run introduction and
/// Settings (TASK-009 context 2/3 + AC 6): both screens must offer the same
/// System / Light / Dark and System / English / العربية choices.
///
/// Doc 01 §8: token spacing and radii only, Directionality-aware layout (the
/// segmented control flips with the locale), and each segment keeps the 48dp
/// touch target from the tokens.
class ChoiceRow<T> extends StatelessWidget {
  /// Creates the choice row.
  const ChoiceRow({
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// Localized row label (e.g. Appearance).
  final String title;

  /// The offered options.
  final List<ChoiceOption<T>> options;

  /// The currently selected value.
  final T selected;

  /// Called with the new value on tap — applies immediately.
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.labelLarge?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<T>(
            segments: [
              for (final option in options)
                ButtonSegment<T>(
                  value: option.value,
                  label: Text(option.label, textAlign: TextAlign.center),
                ),
            ],
            selected: {selected},
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              minimumSize: const Size(0, LifeOSTokens.spaceTouchTarget),
              textStyle: theme.textTheme.labelMedium,
            ),
            onSelectionChanged: (selection) => onSelected(selection.first),
          ),
        ),
      ],
    );
  }
}
