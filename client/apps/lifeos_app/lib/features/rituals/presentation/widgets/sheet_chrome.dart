/// Shared modal-sheet chrome for the two rituals (TASK-103B).
///
/// Token surfaces, the sheet radius, and a scroll guard so the 390×844 phone
/// and the macOS window both keep the content reachable.
library;

import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The sheet's surface: rounded top, token background, safe-area padding.
class RitualSheetSurface extends StatelessWidget {
  /// Creates the surface around [child].
  const RitualSheetSurface({required this.child, super.key});

  /// The sheet content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor(context),
        borderRadius: const BorderRadiusDirectional.vertical(
          top: Radius.circular(LifeOSTokens.radiusSheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceMd,
            LifeOSTokens.spaceMd,
            LifeOSTokens.spaceMd,
            LifeOSTokens.spaceMd + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: child,
        ),
      ),
    );
  }
}
