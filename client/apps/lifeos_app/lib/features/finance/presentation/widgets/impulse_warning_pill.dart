/// Conditional impulse circuit-breaker warning (Doc 03 §4.4-9, plan D5).
library;

import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the calm impulse warning pill when the transaction is flagged.
///
/// The parent only mounts this widget when `transaction.impulseFlagged` is
/// true; the backend `impulse_flag` column exists today but is always false
/// on the wire (TASK-204B plan D5 / follow-up F4), so this is the complete
/// flagged presentation ready for that exposure.
class ImpulseWarningPill extends StatelessWidget {
  /// Creates the impulse warning pill.
  const ImpulseWarningPill({required this.label, super.key});

  /// Localized warning copy.
  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: FinancePill(
        label: label,
        color: LifeOSTokens.statusUrgent,
        selected: true,
      ),
    );
  }
}
