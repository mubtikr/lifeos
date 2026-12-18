/// Token-only route frame for module deep views (TASK-506 / follow-up F7).
///
/// Wraps each registered module screen with a 48px RTL-aware back affordance
/// so a pushed deep view always returns cleanly to its origin (Pulse or the
/// deep link's root), while the module screens themselves stay untouched
/// (Doc 01 §8-1, §8-7).
library;

import 'package:go_router/go_router.dart';
import 'package:lifeos_app/features/pulse/l10n/pulse_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Adds the back affordance above a module deep view.
class ModuleRouteFrame extends StatelessWidget {
  /// Creates the frame around [child].
  const ModuleRouteFrame({required this.child, super.key});

  /// The deep-view screen to frame.
  final Widget child;

  void _goBack(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/');
      }
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = PulseStrings.of(context);
    final brightness = Theme.of(context).brightness;
    final dark = brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark
          ? LifeOSTokens.surfacesCanvasDark
          : LifeOSTokens.surfacesCanvasLight,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SizedBox(
              height: LifeOSTokens.spaceTouchTarget,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: LifeOSTokens.spaceXs,
                  end: LifeOSTokens.spaceSm,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: IconButton(
                    tooltip: strings.back,
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(
                        LifeOSTokens.spaceTouchTarget,
                      ),
                      foregroundColor: dark
                          ? LifeOSTokens.textPrimaryDark
                          : LifeOSTokens.textPrimaryLight,
                    ),
                    onPressed: () => _goBack(context),
                    // Icons.arrow_back sets matchTextDirection; Icon mirrors
                    // it automatically in RTL.
                    icon: const Icon(Icons.arrow_back),
                  ),
                ),
              ),
            ),
            // The outer SafeArea already consumed the top inset, so the inner
            // module Scaffold does not add a second status-bar gap.
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
