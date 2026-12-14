import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/core/router/app_router.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/login_screen.dart';
import 'package:lifeos_app/features/auth/presentation/mac_pairing_signin_screen.dart';
import 'package:lifeos_app/features/auth/presentation/scanner_screen.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubAuthController extends AuthController {
  _StubAuthController(this.result, {this.delay = Duration.zero});

  final AuthState result;
  final Duration delay;

  @override
  Future<AuthState> build() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return result;
  }
}

class _StubSettings extends AppSettings {
  @override
  Future<AppSettingsState> build() async =>
      const AppSettingsState(firstRunComplete: true);
}

Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  required TargetPlatform platform,
  required AuthState auth,
  Duration delay = Duration.zero,
}) async {
  SharedPreferences.setMockInitialValues({});
  final container = ProviderContainer(
    overrides: [
      platformCapabilitiesProvider.overrideWithValue(
        PlatformCapabilities(platform: platform),
      ),
      authControllerProvider.overrideWith(
        () => _StubAuthController(auth, delay: delay),
      ),
      appSettingsProvider.overrideWith(_StubSettings.new),
      onboardingCompleteProvider.overrideWith((ref) async => true),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) => MaterialApp.router(
          theme: LifeOsTheme.build(Brightness.dark),
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: ref.watch(appRouterProvider),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
  final context = tester.element(find.byType(Navigator).first);
  return GoRouter.of(context);
}

void main() {
  testWidgets(
    'macOS signed-out lands on the QR pairing sign-in screen',
    (tester) async {
      await _pumpApp(
        tester,
        platform: TargetPlatform.macOS,
        auth: const AuthSignedOut(),
      );
      expect(find.byType(MacPairingSignInScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
    },
  );

  testWidgets(
    'macOS signed-out lands on the QR screen even when auth resolves late',
    (tester) async {
      await _pumpApp(
        tester,
        platform: TargetPlatform.macOS,
        auth: const AuthSignedOut(),
        delay: const Duration(milliseconds: 30),
      );
      expect(find.byType(MacPairingSignInScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
    },
  );

  testWidgets(
    'mobile signed-out lands on email/password login with no pairing QR entry',
    (tester) async {
      await _pumpApp(
        tester,
        platform: TargetPlatform.iOS,
        auth: const AuthSignedOut(),
      );
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(MacPairingSignInScreen), findsNothing);
    },
  );

  testWidgets(
    'macOS hides the scanner route and redirects /pair away',
    (tester) async {
      final router = await _pumpApp(
        tester,
        platform: TargetPlatform.macOS,
        auth: const AuthSignedIn(),
      );
      router.go('/pair');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(ScannerScreen), findsNothing);
    },
  );

  testWidgets(
    'Windows signed-out lands on email/password login with no pairing QR '
    '(Apple-only QR sign-in hidden)',
    (tester) async {
      await _pumpApp(
        tester,
        platform: TargetPlatform.windows,
        auth: const AuthSignedOut(),
      );
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(MacPairingSignInScreen), findsNothing);
    },
  );

  testWidgets(
    'Windows hides both the Mac QR sign-in route and the scanner route',
    (tester) async {
      final router = await _pumpApp(
        tester,
        platform: TargetPlatform.windows,
        auth: const AuthSignedIn(),
      );
      router.go('/pair');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(ScannerScreen), findsNothing);
      router.go('/sign-in/mac');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(MacPairingSignInScreen), findsNothing);
    },
  );

  testWidgets(
    'mobile rejects the Mac QR sign-in route and redirects it away',
    (tester) async {
      final router = await _pumpApp(
        tester,
        platform: TargetPlatform.iOS,
        auth: const AuthSignedOut(),
      );
      router.go('/sign-in/mac');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(MacPairingSignInScreen), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );
}
