/// Mandatory non-diagnostic wellness disclaimer footer (Doc 06 §5.3-4,
/// TASK-303B plan D14).
///
/// Rendered on the conditions editor sheet and inside the deep view's
/// conditions card so Apple Review sees the wellness disclaimer wherever
/// health conditions are edited or shown.
library;

import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Calm footer carrying the non-diagnostic wellness disclaimer.
class HealthDisclaimerFooter extends StatelessWidget {
  /// Creates the disclaimer footer.
  ///
  /// [text] overrides the default wellness disclaimer — the Regimen & Labs
  /// surfaces pass their own mandatory medication-spacing copy (Doc 07
  /// §6.7-61, TASK-304B plan D13).
  const HealthDisclaimerFooter({this.text, super.key});

  /// Optional explicit disclaimer copy instead of the default.
  final String? text;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          top: LifeOSTokens.spaceSm,
        ),
        child: Text(
          text ?? strings.disclaimer,
          style: theme.textTheme.bodySmall?.copyWith(
            color: LifeOsTheme.mutedText(theme.brightness),
          ),
        ),
      ),
    );
  }
}
