import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/login_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Auth controller stub: fixed signed-out state plus configurable failures,
/// with call counters so validation-only paths can prove no network happened.
class _StubAuthController extends AuthController {
  _StubAuthController({this.signInFailure, this.signUpFailure});

  final AuthFailure? signInFailure;
  final AuthFailure? signUpFailure;
  int loginCalls = 0;
  int signUpCalls = 0;

  @override
  Future<AuthState> build() async => const AuthSignedOut();

  @override
  Future<AuthFailure?> login(String email, String password) async {
    loginCalls++;
    return signInFailure;
  }

  @override
  Future<AuthFailure?> signUp(String email, String password) async {
    signUpCalls++;
    return signUpFailure;
  }
}

Widget _app(_StubAuthController controller) {
  final router = GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('home')),
      ),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: '/reset',
        builder: (_, _) => const Scaffold(body: Text('reset')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [authControllerProvider.overrideWith(() => controller)],
    child: MaterialApp.router(
      theme: LifeOsTheme.build(Brightness.dark),
      locale: const Locale('en'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    ),
  );
}

Finder get _emailField => find.byType(TextFormField).at(0);
Finder get _passwordField => find.byType(TextFormField).at(1);
Finder get _submit => find.byType(LifeOsButton);
Finder get _modeToggle => find.byType(LifeOsTextButton).first;

Future<void> _pump(WidgetTester tester, _StubAuthController controller) async {
  await tester.pumpWidget(_app(controller));
  await tester.pumpAndSettle();
}

Future<void> _switchToSignUp(WidgetTester tester) async {
  await tester.tap(_modeToggle);
  await tester.pumpAndSettle();
}

Future<void> _fill(
  WidgetTester tester, {
  String email = 'founder@lifeos.app',
  String password = 'valid-password',
}) async {
  await tester.enterText(_emailField, email);
  await tester.enterText(_passwordField, password);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('sign-in mode keeps the welcome copy', (tester) async {
    await _pump(tester, _StubAuthController());
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in to your calm daily cockpit.'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('sign-up mode is fully mode-correct, never "Welcome back"', (
    tester,
  ) async {
    await _pump(tester, _StubAuthController());
    await _switchToSignUp(tester);

    expect(find.text('Welcome back'), findsNothing);
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Create your LifeOS account.'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
  });

  testWidgets('sign-up 400 shows the server reason, never the mismatch copy', (
    tester,
  ) async {
    final controller = _StubAuthController(
      signUpFailure: const ServerRejected(
        'password must be 8 to 128 characters',
      ),
    );
    await _pump(tester, controller);
    await _switchToSignUp(tester);
    await _fill(tester);
    await tester.tap(_submit);
    await tester.pumpAndSettle();

    expect(controller.signUpCalls, 1);
    expect(find.text("We couldn't create your account."), findsOneWidget);
    expect(
      find.text('password must be 8 to 128 characters'),
      findsOneWidget,
    );
    expect(
      find.text('That email and password did not match. Try again.'),
      findsNothing,
    );
  });

  testWidgets('sign-up invalid_request without detail uses the calm fallback', (
    tester,
  ) async {
    final controller = _StubAuthController(
      signUpFailure: const ServerRejected(null),
    );
    await _pump(tester, controller);
    await _switchToSignUp(tester);
    await _fill(tester);
    await tester.tap(_submit);
    await tester.pumpAndSettle();

    expect(
      find.text('Check the email and password, then try again.'),
      findsOneWidget,
    );
    expect(
      find.text('That email and password did not match. Try again.'),
      findsNothing,
    );
  });

  testWidgets('sign-up 409 says the email is already registered (AC 3)', (
    tester,
  ) async {
    final controller = _StubAuthController(
      signUpFailure: const EmailTaken(),
    );
    await _pump(tester, controller);
    await _switchToSignUp(tester);
    await _fill(tester);
    await tester.tap(_submit);
    await tester.pumpAndSettle();

    expect(find.text("We couldn't create your account."), findsOneWidget);
    expect(
      find.text('This email is already registered. Log in instead.'),
      findsOneWidget,
    );
    expect(
      find.text('That email and password did not match. Try again.'),
      findsNothing,
    );
  });

  testWidgets('sign-in 401 still shows the mismatch copy', (tester) async {
    final controller = _StubAuthController(
      signInFailure: const WrongCredentials(),
    );
    await _pump(tester, controller);
    await _fill(tester, password: 'wrong-password');
    await tester.tap(_submit);
    await tester.pumpAndSettle();

    expect(find.text("We couldn't sign you in."), findsOneWidget);
    expect(
      find.text('That email and password did not match. Try again.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'a sign-in failure renders the inline message with no Retry button, and '
    'the primary CTA stays enabled (TASK-009 edit 10)',
    (tester) async {
      final controller = _StubAuthController(
        signInFailure: const WrongCredentials(),
      );
      await _pump(tester, controller);
      await _fill(tester, password: 'wrong-password');
      await tester.tap(_submit);
      await tester.pumpAndSettle();

      expect(find.text('Retry'), findsNothing);
      expect(find.text("We couldn't sign you in."), findsOneWidget);
      expect(
        find.text('That email and password did not match. Try again.'),
        findsOneWidget,
      );
      final cta = tester.widget<LifeOsButton>(_submit);
      expect(cta.onPressed, isNotNull);
      // The CTA itself is the retry: tapping it re-runs the request.
      await tester.tap(_submit);
      await tester.pumpAndSettle();
      expect(controller.loginCalls, 2);
    },
  );

  testWidgets('sign-up failures also render without a Retry control', (
    tester,
  ) async {
    final controller = _StubAuthController(
      signUpFailure: const ServerRejected('password must be 8 to 128 chars'),
    );
    await _pump(tester, controller);
    await _switchToSignUp(tester);
    await _fill(tester);
    await tester.tap(_submit);
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsNothing);
    expect(tester.widget<LifeOsButton>(_submit).onPressed, isNotNull);
  });

  testWidgets('empty submit shows inline field errors, no network call', (
    tester,
  ) async {
    final controller = _StubAuthController();
    await _pump(tester, controller);
    await tester.tap(_submit);
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Use 8 to 128 characters.'), findsOneWidget);
    expect(controller.loginCalls, 0);
    expect(controller.signUpCalls, 0);
  });

  testWidgets('a 129-character password is caught before the network', (
    tester,
  ) async {
    final controller = _StubAuthController();
    await _pump(tester, controller);
    await _switchToSignUp(tester);
    await _fill(tester, password: 'x' * 129);
    await tester.tap(_submit);
    await tester.pumpAndSettle();

    expect(find.text('Use 8 to 128 characters.'), findsOneWidget);
    expect(controller.signUpCalls, 0);
  });

  testWidgets('switching mode clears the previous failure copy', (
    tester,
  ) async {
    final controller = _StubAuthController(
      signInFailure: const WrongCredentials(),
    );
    await _pump(tester, controller);
    await _fill(tester, password: 'wrong-password');
    await tester.tap(_submit);
    await tester.pumpAndSettle();
    expect(find.text("We couldn't sign you in."), findsOneWidget);

    // After a failure the mode toggle is targeted by its own label.
    await tester.tap(find.text('Create a new account'));
    await tester.pumpAndSettle();

    expect(find.text("We couldn't sign you in."), findsNothing);
    expect(
      find.text('That email and password did not match. Try again.'),
      findsNothing,
    );
  });

  testWidgets('successful sign-up lands signed-in on home (AC 2)', (
    tester,
  ) async {
    final controller = _StubAuthController();
    await _pump(tester, controller);
    await _switchToSignUp(tester);
    await _fill(tester, email: 'fresh@lifeos.app');
    await tester.tap(_submit);
    await tester.pumpAndSettle();

    expect(controller.signUpCalls, 1);
    expect(find.text('home'), findsOneWidget);
  });
}
