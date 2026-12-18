/// Interactive "Before you buy" search field (TASK-402B; T-P3-02).
///
/// Supports clear-while-typing, a search submit button, an optional in-flight
/// indicator and an externally owned `focusNode` for keyboard shortcuts.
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
    this.focusNode,
    this.searching = false,
    super.key,
  });

  /// Text controller owned by the screen.
  final TextEditingController controller;

  /// Localized copy.
  final KnowledgeStrings strings;

  /// Called with the raw query on submit or suffix search tap.
  final ValueChanged<String> onSearch;

  /// Optional focus node owned by the screen.
  final FocusNode? focusNode;

  /// Whether a search request is currently in flight.
  final bool searching;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
    );
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        key: const ValueKey<String>('value-search-field'),
        controller: controller,
        focusNode: focusNode,
        textInputAction: TextInputAction.search,
        onSubmitted: onSearch,
        style: theme.textTheme.bodyMedium,
        decoration: InputDecoration(
          hintText: strings.searchFieldHint,
          border: border,
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (value.text.isNotEmpty)
                IconButton(
                  key: const ValueKey<String>('value-search-clear'),
                  tooltip: strings.clearSearch,
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    controller.clear();
                    focusNode?.requestFocus();
                  },
                ),
              IconButton(
                key: const ValueKey<String>('value-search-submit'),
                tooltip: strings.searchAction,
                icon: searching
                    ? const SizedBox(
                        width: LifeOSTokens.spaceSm,
                        height: LifeOSTokens.spaceSm,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(
                        Icons.search,
                        color: LifeOSTokens.pillarKnowledge,
                      ),
                onPressed: searching ? null : () => onSearch(controller.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
