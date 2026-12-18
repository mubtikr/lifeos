import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/core/router/app_router.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/login_screen.dart';
import 'package:lifeos_app/features/auth/presentation/mac_pairing_signin_screen.dart';
import 'package:lifeos_app/features/auth/presentation/scanner_screen.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_draft.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_gateway.dart';
import 'package:lifeos_app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/presentation/today_nav_shell.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sensory/sensory_support.dart';
import 'supervisor_support.dart';

String _accessJwtFor(String sub) {
  String encode(String payload) =>
      base64Url.encode(utf8.encode(payload)).replaceAll('=', '');
  return '${encode('{"alg":"EdDSA"}')}.${encode('{"sub":"$sub"}')}.sig';
}

class _GateSession extends AuthSession {
  _GateSession(this.tokens);

  final AuthTokens tokens;

  @override
  Future<AuthTokens?> read() async => tokens;
}

/// Gateway double for the real `onboardingCompleteProvider` body.
class _GateGateway implements OnboardingGateway {
  _GateGateway({this.completed = false, this.statusError});

  final bool completed;
  final Exception? statusError;
  int statusCalls = 0;

  @override
  Future<OnboardingStatus> fetchOnboardingStatus() async {
    statusCalls++;
    if (statusError != null) throw statusError!;
    return OnboardingStatus(
      completed: completed,
      completedAt: completed ? '2026-12-16T12:00:00Z' : null,
    );
  }

  @override
  Future<OnboardingStatus> completeOnboarding() async =>
      const OnboardingStatus(completed: true);

  @override
  Future<void> putProfile(Map<String, Object?> body) async {}

  @override
  Future<void> putPillars(List<Map<String, Object?>> pillars) async {}

  @override
  Future<void> putGoals({
    required List<Map<String, Object?>> bossFights,
    required List<Map<String, Object?>> dailyLevers,
  }) async {}

  @override
  Future<Map<String, dynamic>> fetchProfile() async => {'id': 'profile'};

  @override
  Future<List<Object?>> fetchPillars() async => const [];

  @override
  Future<List<Object?>> fetchGoals() async => const [];
}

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

class _StubOnboardingController extends OnboardingController {
  @override
  Future<OnboardingState> build() async =>
      OnboardingReady(draft: OnboardingDraft.empty(), stage: 0);
}

Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  required TargetPlatform platform,
  required AuthState auth,
  Duration delay = Duration.zero,
  bool onboarded = true,
  bool overrideGate = true,
  Map<String, Object> initialPrefs = const {},
  List<Object> extraOverrides = const [],
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  final container = ProviderContainer(
    overrides: [
      sensoryGatewayProvider.overrideWithValue(
        FakeSensoryGateway.empty(),
      ),
      platformCapabilitiesProvider.overrideWithValue(
        PlatformCapabilities(platform: platform),
      ),
      authControllerProvider.overrideWith(
        () => _StubAuthController(auth, delay: delay),
      ),
      appSettingsProvider.overrideWith(_StubSettings.new),
      supervisorProposalsProvider.overrideWith(
        () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
      ),
      if (overrideGate)
        onboardingCompleteProvider.overrideWith((ref) async => onboarded),
      ...extraOverrides.cast(),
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

  testWidgets(
    'a signed-in account that has not onboarded is held on the wizard '
    '(TASK-013 server-backed gate)',
    (tester) async {
      final router = await _pumpApp(
        tester,
        platform: TargetPlatform.iOS,
        auth: const AuthSignedIn(),
        onboarded: false,
        extraOverrides: [
          onboardingControllerProvider.overrideWith(
            _StubOnboardingController.new,
          ),
        ],
      );
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        '/onboarding',
      );
    },
  );

  testWidgets(
    'a signed-out user cannot reach /onboarding and lands on login (AC4)',
    (tester) async {
      final router = await _pumpApp(
        tester,
        platform: TargetPlatform.iOS,
        auth: const AuthSignedOut(),
      );
      router.go('/onboarding');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/login');
    },
  );

  testWidgets(
    'the real server-backed gate lands a completed account on Today (AC1)',
    (tester) async {
      final database = LifeOsDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final gateway = _GateGateway(completed: true);
      final router = await _pumpApp(
        tester,
        platform: TargetPlatform.iOS,
        auth: const AuthSignedIn(),
        overrideGate: false,
        extraOverrides: [
          authSessionProvider.overrideWithValue(
            _GateSession(
              AuthTokens(
                accessToken: _accessJwtFor('user-a'),
                refreshToken: 'refresh-a',
              ),
            ),
          ),
          onboardingGatewayProvider.overrideWithValue(gateway),
          lifeOsDatabaseProvider.overrideWith((ref) async => database),
        ],
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(gateway.statusCalls, greaterThanOrEqualTo(1));
      expect(router.routerDelegate.currentConfiguration.uri.path, '/');
      expect(find.byType(TodayNavShell), findsOneWidget);
      expect(find.byType(OnboardingScreen), findsNothing);
    },
  );

  testWidgets(
    'the real server-backed gate holds an incomplete account on the wizard '
    '(TASK-013)',
    (tester) async {
      final database = LifeOsDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final gateway = _GateGateway();
      final router = await _pumpApp(
        tester,
        platform: TargetPlatform.iOS,
        auth: const AuthSignedIn(),
        overrideGate: false,
        extraOverrides: [
          authSessionProvider.overrideWithValue(
            _GateSession(
              AuthTokens(
                accessToken: _accessJwtFor('user-b'),
                refreshToken: 'refresh-b',
              ),
            ),
          ),
          onboardingGatewayProvider.overrideWithValue(gateway),
          lifeOsDatabaseProvider.overrideWith((ref) async => database),
          onboardingControllerProvider.overrideWith(
            _StubOnboardingController.new,
          ),
        ],
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(gateway.statusCalls, greaterThanOrEqualTo(1));
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        '/onboarding',
      );
      expect(find.byType(OnboardingScreen), findsOneWidget);
    },
  );

  testWidgets(
    'the real server-backed gate keeps a cached-complete account on Today '
    'when the status request fails (AC5)',
    (tester) async {
      final database = LifeOsDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final gateway = _GateGateway(
        statusError: DioException(
          requestOptions: RequestOptions(
            path: '/api/v1/identity/onboarding-status',
          ),
          type: DioExceptionType.connectionError,
        ),
      );
      final router = await _pumpApp(
        tester,
        platform: TargetPlatform.iOS,
        auth: const AuthSignedIn(),
        overrideGate: false,
        initialPrefs: const {'onboarding.complete.user-a': true},
        extraOverrides: [
          authSessionProvider.overrideWithValue(
            _GateSession(
              AuthTokens(
                accessToken: _accessJwtFor('user-a'),
                refreshToken: 'refresh-a',
              ),
            ),
          ),
          onboardingGatewayProvider.overrideWithValue(gateway),
          lifeOsDatabaseProvider.overrideWith((ref) async => database),
        ],
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(gateway.statusCalls, greaterThanOrEqualTo(1));
      expect(router.routerDelegate.currentConfiguration.uri.path, '/');
      expect(find.byType(TodayNavShell), findsOneWidget);
      expect(find.byType(OnboardingScreen), findsNothing);
    },
  );

  testWidgets(
    'signed-out deep links to module routes bounce to login (TASK-506)',
    (tester) async {
      final router = await _pumpApp(
        tester,
        platform: TargetPlatform.iOS,
        auth: const AuthSignedOut(),
      );
      for (final path in const [
        '/finance',
        '/finance/shortcuts-wizard',
        '/health-habits',
        '/spiritual-relations',
        '/knowledge',
        '/war-room',
      ]) {
        router.go(path);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(LoginScreen), findsOneWidget, reason: path);
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          '/login',
          reason: path,
        );
      }
    },
  );

  testWidgets(
    'signed-in not-yet-onboarded deep links stay on onboarding (TASK-506)',
    (tester) async {
      final router = await _pumpApp(
        tester,
        platform: TargetPlatform.iOS,
        auth: const AuthSignedIn(),
        onboarded: false,
        extraOverrides: [
          onboardingControllerProvider.overrideWith(
            _StubOnboardingController.new,
          ),
        ],
      );
      expect(find.byType(OnboardingScreen), findsOneWidget);
      for (final path in const ['/finance', '/knowledge', '/war-room']) {
        router.go(path);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(OnboardingScreen), findsOneWidget, reason: path);
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          '/onboarding',
          reason: path,
        );
      }
    },
  );
}
