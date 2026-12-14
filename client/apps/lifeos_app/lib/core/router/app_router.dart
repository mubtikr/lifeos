import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/first_run_screen.dart';
import 'package:lifeos_app/features/auth/presentation/login_screen.dart';
import 'package:lifeos_app/features/auth/presentation/pairing_sheet.dart';
import 'package:lifeos_app/features/auth/presentation/reset_password_screen.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/settings/presentation/settings_screen.dart';
import 'package:lifeos_app/features/today/presentation/today_nav_shell.dart';

/// Typed route table with the first-run gate (Doc 07 §6.1): a fresh install
/// opens the introduction (brand + appearance + language), then auth; a
/// returned signed-out user lands on `/login`; a signed-in user lands on
/// Today. `/reset` stays public, `/pair` requires a session, `/settings` is a
/// signed-in surface.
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
      final location = state.matchedLocation;
      final onIntroRoute = location == '/intro';
      if (!firstRunComplete) {
        return onIntroRoute ? null : '/intro';
      }
      if (onIntroRoute) return signedIn ? '/' : '/login';
      final onAuthRoute = location == '/login';
      final onOnboardingRoute = location == '/onboarding';
      // Pairing is a signed-in operation, so /pair is not public.
      final onPublicRoute = location == '/reset';
      if (!signedIn && !onAuthRoute && !onPublicRoute) return '/login';
      if (signedIn && onAuthRoute) return onboarded ? '/' : '/onboarding';
      // TASK-101: a signed-in user who has not finished the excavation wizard
      // is held on the wizard; a finished user never sees it again.
      if (signedIn && !onboarded && !onOnboardingRoute) return '/onboarding';
      if (signedIn && onboarded && onOnboardingRoute) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const TodayNavShell()),
      GoRoute(
        path: '/intro',
        builder: (context, state) => const FirstRunScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/reset',
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/pair',
        builder: (context, state) => const PairingSheet(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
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
