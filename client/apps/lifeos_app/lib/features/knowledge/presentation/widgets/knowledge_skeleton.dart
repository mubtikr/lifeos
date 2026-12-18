/// Calm obsidian skeleton block for the Knowledge Library loading faces.
///
/// Feature-local because the shared `LoadingShimmer` does not respect the
/// platform Reduce Motion setting (Chapter 5 §7 accessibility note); this
/// block renders static when animations are disabled and pulses gently
/// otherwise, sized to match the real card geometry.
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One skeleton placeholder block of [height] and optional [width].
class KnowledgeSkeleton extends StatefulWidget {
  /// Creates a skeleton block.
  const KnowledgeSkeleton({this.height = 72, this.width, super.key});

  /// Logical height of the block.
  final double height;

  /// Logical width; stretches to the parent when null.
  final double? width;

  @override
  State<KnowledgeSkeleton> createState() => _KnowledgeSkeletonState();
}

class _KnowledgeSkeletonState extends State<KnowledgeSkeleton>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _controller?.dispose();
      _controller = null;
    } else {
      _controller ??= AnimationController(
        vsync: this,
        duration: LifeOSTokens.motionMax * 3,
      )..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final fill = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final block = Container(
      height: widget.height,
      width: widget.width,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
        border: Border.all(color: border),
      ),
    );
    final controller = _controller;
    if (controller == null) {
      return ExcludeSemantics(child: block);
    }
    return ExcludeSemantics(
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.45, end: 0.9).animate(controller),
        child: block,
      ),
    );
  }
}
