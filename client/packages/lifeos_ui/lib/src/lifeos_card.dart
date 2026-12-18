import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/state_views.dart';
import 'package:material_ui/material_ui.dart';

/// Legacy universal card wrapper — retired by T-P7-03.
///
/// Prefer purposeful surfaces: [LifeOsSurface] (with an explicit
/// [LifeOsSurfaceTone]) for content blocks, `LifeOsInteractiveCard` where the
/// whole surface is an action, and `LifeOsSectionHeader` for grouped sections.
/// This class stays as a thin deprecated wrapper so out-of-wave code keeps
/// compiling until each wave migrates its usages.
@Deprecated(
  'Universal card wrapper is retired (T-P7-03). Use LifeOsSurface or '
  'LifeOsInteractiveCard instead.',
)
class LifeOsCard extends StatelessWidget {
  /// Creates a card around [child] with token padding.
  @Deprecated(
    'Universal card wrapper is retired (T-P7-03). Use LifeOsSurface or '
    'LifeOsInteractiveCard instead.',
  )
  const LifeOsCard({required this.child, this.padding, super.key});

  /// Card content.
  final Widget child;

  /// Overrides the default token padding.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return LifeOsSurface(
      padding: padding ?? const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      child: child,
    );
  }
}
