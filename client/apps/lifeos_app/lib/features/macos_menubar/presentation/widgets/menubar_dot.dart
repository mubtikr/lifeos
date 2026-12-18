import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The semantic status dot shared by the pill preview and the Highlight card:
/// Dawn Gold during Laser mode, prayer teal in the normal flow
/// (Doc 01 §6A.22).
class MenubarDot extends StatelessWidget {
  /// Creates the dot in [color].
  const MenubarDot({required this.color, this.semanticLabel, super.key});

  /// Token color: `pillarHighlight` or `pillarSpiritual`.
  final Color color;

  /// Optional VoiceOver label; decorative when omitted.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: LifeOSTokens.spaceXs,
      height: LifeOSTokens.spaceXs,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    final label = semanticLabel;
    if (label == null) return ExcludeSemantics(child: dot);
    return Semantics(
      label: label,
      child: ExcludeSemantics(child: dot),
    );
  }
}
