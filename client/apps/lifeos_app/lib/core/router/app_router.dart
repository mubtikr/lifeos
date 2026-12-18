import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/core/router/route_catalog.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/first_run_screen.dart';
import 'package:lifeos_app/features/auth/presentation/login_screen.dart';
import 'package:lifeos_app/features/auth/presentation/mac_pairing_signin_screen.dart';
import 'package:lifeos_app/features/auth/presentation/reset_password_screen.dart';
import 'package:lifeos_app/features/auth/presentation/scanner_screen.dart';
import 'package:lifeos_app/features/finance/presentation/finance_deep_view_screen.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/shortcuts_wizard_screen.dart';
import 'package:lifeos_app/features/focus_shield/presentation/bypass_flow_screen.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_deep_view_screen.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_deep_view_screen.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:lifeos_app/features/pulse/presentation/module_route_frame.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/memory_inspector_screen.dart';
import 'package:lifeos_app/features/settings/presentation/settings_screen.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/deen_relations_screen.dart';
import 'package:lifeos_app/features/today/presentation/today_nav_shell.dart';
import 'package:lifeos_app/features/war_room/presentation/war_room_screen.dart';

/// Typed route table with the first-run gate (Doc 07 §6.1) and the
/// platform-capability matrix (Doc 09 v3.8, TASK-010): a fresh install opens
/// the introduction (brand + appearance + language), then auth; a returned
/// signed-out user lands on `/login`; a signed-in user lands on Today.
///
/// Platform roles: on the **Mac** the sign-in screen is `/sign-in/mac` (QR
/// pairing-as-sign-in — the mobile QR entry never renders there); on **mobile**
/// `/pair` is the camera scanner ("Pair a Mac") and `/sign-in/mac` is
/// unreachable. `/reset` stays public.
class AppRouter {
  /// Creates the router bound to the given container reference; the listenable
  /// re-runs the redirect whenever the session or the first-run state flips.
  AppRouter(this._ref, {required this.refreshListenable});

  final Ref _ref;

  /// Re-runs the redirect whenever the session or the intro completion flips.
  final Listenable refreshListenable;

  /// The go_router instance handed to `MaterialApp.router`.
  GoRouter get router => GoRouter(
    initialLocation: '/',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final session = _ref.read(authControllerProvider);
      // While the Keychain read is in flight, stay put instead of flashing the
      // auth screen; the refresh listenable re-runs this once it resolves.
      if (session.isLoading) return null;
      final settings = _ref.read(appSettingsProvider);
      // While the preference read is in flight, stay put (the intro's own
      // loading face is the now-loaded screen). Once it resolves: an error —
      // i.e. preferences that could not be read — surfaces on the
      // introduction's calm error state, whose CTA still advances; only a
      // known-completed first run skips the intro.
      final firstRunComplete =
          settings.isLoading || (settings.value?.firstRunComplete ?? false);
      final signedIn = session.value?.isSignedIn ?? false;
      final onboarding = _ref.read(onboardingCompleteProvider);
      // While the completion flag is still loading, stay put instead of
      // flashing the wrong surface; the refresh listenable re-runs this.
      if (signedIn && onboarding.isLoading) return null;
      // An unreadable completion store must never trap a signed-in user on the
      // wizard (Doc 01 §8-3 calm error): fall through to Today instead.
      final onboarded = onboarding.hasError || (onboarding.value ?? false);
      final caps = _ref.read(platformCapabilitiesProvider);
      final location = state.matchedLocation;
      final onIntroRoute = location == '/intro';
      if (!firstRunComplete) {
        return onIntroRoute ? null : '/intro';
      }
      // GoRouter 16 runs a top-level redirect at most once per navigation, so
      // every signed-out bounce must land directly on the platform's sign-in
      // screen (Mac: QR pairing /sign-in/mac; mobile: /login) — never via an
      // intermediate '/login' that would not be re-redirected.
      final signedOutLanding = caps.canDisplayPairingQr
          ? '/sign-in/mac'
          : '/login';
      if (onIntroRoute) return signedIn ? '/' : signedOutLanding;
      final onAuthRoute = location == '/login';
      final onOnboardingRoute = location == '/onboarding';
      final onMacSignInRoute = location == '/sign-in/mac';
      // TASK-010 / Doc 09 v3.8: the camera scanner is mobile-only and the QR
      // sign-in screen is Mac-only.
      if (onMacSignInRoute && !caps.canDisplayPairingQr) {
        return signedIn ? '/' : '/login';
      }
      if (location == '/pair' && !caps.canScanPairingQr) {
        return signedIn && onboarded ? '/' : signedOutLanding;
      }
      // On the Mac, the QR pairing screen IS the sign-in screen: no
      // email/password step is ever required there (TASK-010 Edit 1).
      if (!signedIn && onAuthRoute && caps.canDisplayPairingQr) {
        return '/sign-in/mac';
      }
      // Pairing-as-sign-in is public: it starts from zero credentials.
      final onPublicRoute = location == '/reset' || onMacSignInRoute;
      if (!signedIn && !onAuthRoute && !onPublicRoute) return signedOutLanding;
      if (signedIn && onAuthRoute) return onboarded ? '/' : '/onboarding';
      // A Mac that just paired lands straight in the live companion.
      if (signedIn && onMacSignInRoute) return onboarded ? '/' : '/onboarding';
      // TASK-101: a signed-in user who has not finished the excavation wizard
      // is held on the wizard; a finished user never sees it again.
      if (signedIn && !onboarded && !onOnboardingRoute) return '/onboarding';
      if (signedIn && onboarded && onOnboardingRoute) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const TodayNavShell()),
      // T-P7-04: per-tab routes so deep links, back and state survive.
      for (var i = 0; i < ShellRoutes.tabPaths.length; i++)
        GoRoute(
          path: ShellRoutes.tabPaths[i],
          builder: (context, state) => TodayNavShell(initialIndex: i),
        ),
      GoRoute(
        path: '/war-room',
        builder: (context, state) =>
            const ModuleRouteFrame(child: WarRoomScreen()),
      ),
      // TASK-506 / follow-up F7: module deep views with their shipped route
      // constants, framed with the shared RTL-aware back affordance.
      GoRoute(
        path: FinanceDeepViewScreen.routePath,
        builder: (context, state) =>
            const ModuleRouteFrame(child: FinanceDeepViewScreen()),
      ),
      GoRoute(
        path: ShortcutsWizardScreen.routePath,
        builder: (context, state) =>
            const ModuleRouteFrame(child: ShortcutsWizardScreen()),
      ),
      GoRoute(
        path: HealthDeepViewScreen.routePath,
        builder: (context, state) =>
            const ModuleRouteFrame(child: HealthDeepViewScreen()),
      ),
      GoRoute(
        path: DeenRelationsScreen.routePath,
        builder: (context, state) =>
            const ModuleRouteFrame(child: DeenRelationsScreen()),
      ),
      GoRoute(
        path: KnowledgeDeepViewScreen.routePath,
        builder: (context, state) =>
            const ModuleRouteFrame(child: KnowledgeDeepViewScreen()),
      ),
      GoRoute(
        path: '/intro',
        builder: (context, state) => const FirstRunScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/reset',
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/sign-in/mac',
        builder: (context, state) => const MacPairingSignInScreen(),
      ),
      GoRoute(
        path: '/pair',
        builder: (context, state) => const ScannerScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: MemoryInspectorScreen.routePath,
        builder: (context, state) => const MemoryInspectorScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      // TASK-105: Laser Mode bypass channels (Doc 02 §2.3), opened by the
      // ShieldAction extension's pending bypass request.
      GoRoute(
        path: BypassFlowScreen.routePath,
        builder: (context, state) => const BypassFlowScreen(),
      ),
    ],
  );
}

/// Router provider. Rebuilds its `refreshListenable` on every auth-state and
/// first-run change so redirects are re-evaluated (a plain `read` inside
/// `redirect` only runs on navigation — sign-out would otherwise leave the app
/// on Today, and finishing the introduction would not advance to auth).
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh();
  ref
    ..listen(authControllerProvider, (previous, next) => refresh.ping())
    ..listen(appSettingsProvider, (previous, next) => refresh.ping())
    ..listen(onboardingCompleteProvider, (previous, next) => refresh.ping());
  final router = AppRouter(ref, refreshListenable: refresh).router;
  ref
    ..onDispose(router.dispose)
    ..onDispose(refresh.dispose);
  return router;
});

class _AuthRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}
