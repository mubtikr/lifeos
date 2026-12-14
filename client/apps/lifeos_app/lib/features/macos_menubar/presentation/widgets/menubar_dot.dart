import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The semantic status dot shared by the pill preview and the Highlight card:
/// Dawn Gold during Laser mode, prayer teal in the normal flow
/// (Doc 01 §6A.22).
class MenubarDot extends StatelessWidget {
  /// Creates the dot in [color].
  const MenubarDot({required this.color, super.key});

  /// Token color: `pillarHighlight` or `pillarSpiritual`.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: LifeOSTokens.spaceXs,
      height: LifeOSTokens.spaceXs,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
