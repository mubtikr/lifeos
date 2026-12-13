import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/login_screen.dart';
import 'package:lifeos_app/features/auth/presentation/pairing_sheet.dart';
import 'package:lifeos_app/features/auth/presentation/reset_password_screen.dart';
import 'package:lifeos_app/features/settings/presentation/settings_screen.dart';
import 'package:lifeos_app/today_home_shell.dart';

/// Typed route table with the first-run auth gate (Doc 07 §6.1): signed-out
/// users land on `/login`; signed-in users land on Today. `/reset` and `/pair`
/// stay reachable from the auth screen, `/settings` from a signed-in session.
class AppRouter {
  /// Creates the router bound to the given container reference; the listenable
  /// re-runs the redirect whenever the session flips (sign-out included).
  AppRouter(this._ref, {required this.refreshListenable});

  final Ref _ref;

  /// Re-runs the redirect whenever the session flips.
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
      final signedIn = session.value?.isSignedIn ?? false;
      final location = state.matchedLocation;
      final onAuthRoute = location == '/login';
      // Pairing is a signed-in operation, so /pair is not public.
      final onPublicRoute = location == '/reset';
      if (!signedIn && !onAuthRoute && !onPublicRoute) return '/login';
      if (signedIn && onAuthRoute) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const TodayHomeShell()),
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
    ],
  );
}

/// Router provider. Rebuilds its `refreshListenable` on every auth-state change
/// so redirects are re-evaluated (a plain `read` inside `redirect` only runs on
/// navigation — sign-out would otherwise leave the app on Today).
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh();
  ref.listen(authControllerProvider, (previous, next) => refresh.ping());
  final router = AppRouter(ref, refreshListenable: refresh).router;
  ref
    ..onDispose(router.dispose)
    ..onDispose(refresh.dispose);
  return router;
});

class _AuthRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}
