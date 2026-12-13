import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/login_screen.dart';
import 'package:lifeos_app/features/auth/presentation/pairing_sheet.dart';
import 'package:lifeos_app/features/auth/presentation/reset_password_screen.dart';
import 'package:lifeos_app/today_home_shell.dart';

/// Typed route table with the first-run auth gate (Doc 07 §6.1): signed-out
/// users land on `/login`; signed-in users land on Today. `/reset` and `/pair`
/// stay reachable from the auth screen.
class AppRouter {
  /// Creates the router bound to [ref] for session-driven redirects.
  AppRouter(Ref ref) : _ref = ref;

  final Ref _ref;

  /// The go_router instance handed to `MaterialApp.router`.
  GoRouter get router => GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final session = _ref.read(authControllerProvider);
      final signedIn = session.value?.isSignedIn ?? false;
      final onAuthRoute = state.matchedLocation == '/login';
      final onSecondary =
          state.matchedLocation == '/reset' || state.matchedLocation == '/pair';
      if (!signedIn && !onAuthRoute && !onSecondary) return '/login';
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
    ],
  );
}

/// Router provider (rebuilt when the session flips so redirects re-evaluate).
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = AppRouter(ref).router;
  ref.onDispose(router.dispose);
  return router;
});
