/// The calm face of a tab whose module has not shipped yet (TASK-103B, D2).
///
/// Deliberately button-free: a CTA would point at a surface that does not
/// exist, and a dead affordance is worse than a quiet, honest page.
library;

import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A reserved tab's message.
class TabPlaceholder extends StatelessWidget {
  /// Creates the placeholder.
  const TabPlaceholder({required this.title, super.key});

  /// The tab's name, already localized.
  final String title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              l10n.tabReservedMessage,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
