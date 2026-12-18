/// Token-only route frame for module deep views (TASK-506 / follow-up F7;
/// T-W1-02).
///
/// Wraps each registered module screen with a persistent 48dp top bar: a
/// back affordance (auto-mirrored in RTL) and the module title so the user
/// never loses context after a push, while the module screens themselves stay
/// untouched (Doc 01 §8-1, §8-7).
library;

import 'package:go_router/go_router.dart';
import 'package:lifeos_app/features/pulse/l10n/pulse_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Adds the back affordance and title above a module deep view.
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

  String? _titleFor(String path, PulseStrings strings) {
    return switch (path) {
      '/finance' => strings.financeTitle,
      '/finance/shortcuts-wizard' => strings.shortcutsTitle,
      '/health-habits' => strings.healthTitle,
      '/spiritual-relations' => strings.deenTitle,
      '/knowledge' => strings.knowledgeTitle,
      '/war-room' => strings.warRoomTitle,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = PulseStrings.of(context);
    final brightness = Theme.of(context).brightness;
    final dark = brightness == Brightness.dark;
    final path = GoRouterState.of(context).uri.path;
    final title = _titleFor(path, strings);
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
                  start: LifeOSTokens.spaceXs / 2,
                  end: LifeOSTokens.spaceSm,
                ),
                child: Row(
                  children: [
                    IconButton(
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
                      // Directional Material icon mirrors itself in RTL.
                      icon: const Icon(Icons.arrow_back),
                    ),
                    if (title != null) ...[
                      const SizedBox(width: LifeOSTokens.spaceXs / 2),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ),
                    ],
                  ],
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
