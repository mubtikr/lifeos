/// Interactive Value Search field (TASK-402B; Doc 07 §6.3-46).
library;

import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Search input for the 4-Tier Acquisition ROI lookup.
class ValueSearchField extends StatelessWidget {
  /// Creates the value search field.
  const ValueSearchField({
    required this.controller,
    required this.strings,
    required this.onSearch,
    super.key,
  });

  /// Text controller owned by the screen.
  final TextEditingController controller;

  /// Localized copy.
  final KnowledgeStrings strings;

  /// Called with the raw query on submit or suffix search tap.
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      onSubmitted: onSearch,
      style: theme.textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: strings.searchFieldHint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        ),
        suffixIcon: IconButton(
          tooltip: strings.searchAction,
          icon: const Icon(
            Icons.search,
            color: LifeOSTokens.pillarKnowledge,
          ),
          onPressed: () => onSearch(controller.text),
        ),
      ),
    );
  }
}
