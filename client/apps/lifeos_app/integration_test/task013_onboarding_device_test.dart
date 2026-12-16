// Device walkthrough for TASK-013: server-backed onboarding completion +
// login-first entry (Doc 09 Guard 2 evidence for Android/Genymotion, iOS and
// macOS).
//
// Runs against a live local backend at http://localhost:8080
// (`docker compose up -d && cargo run` in backend/). On Android (Genymotion)
// run `adb reverse tcp:8080 tcp:8080` first.
//
// Covers the real acceptance flows against the real backend + real Dio +
// real Keychain/Drift stores:
//   - fresh account: onboarding-status false (wizard) — AC2/AC4
//   - stages persisted then POST onboarding/complete: 200 + stamp, replay keeps
//     the stamp — AC2
//   - reinstall simulation (prefs + DB wiped, Keychain tokens only): gate lands
//     on Today AND the saved answers hydrate from the backend — AC1
//   - second account on the same device: gate false, no stale flag — AC3
//   - server unreachable + cached complete: calm fallback to Today — AC5
// Prints every identity request/response (`TASK013_NETWORK ...`) and renders
// the touched UI surfaces from the app's own pixels (`TASK013_SCREENSHOT ...`).
// Tokens are never printed.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:ui' as ui;

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/core/api/dio_client.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/login_screen.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_draft.dart';
import 'package:lifeos_app/features/onboarding/data/identity_answers_cache.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_gateway.dart';
import 'package:lifeos_app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _password = 'correct horse battery';

/// Records the identity traffic (endpoint, method, status, body). Never logs
/// authorization headers or token responses.
class _IdentityNetworkLog extends Interceptor {
  final entries = <String>[];

  void _record(
    String method,
    String path,
    int? status,
    Object? body,
  ) {
    if (!path.startsWith('/api/v1/identity')) return;
    final rendered = body is Map || body is List
        ? jsonEncode(body)
        : (body?.toString() ?? '');
    final line = '$method $path -> $status $rendered';
    entries.add(line);
    print('TASK013_NETWORK $line');
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _record(
      response.requestOptions.method,
      response.requestOptions.path,
      response.statusCode,
      response.data,
    );
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException error, ErrorInterceptorHandler handler) {
    _record(
      error.requestOptions.method,
      error.requestOptions.path,
      error.response?.statusCode,
      error.response?.data,
    );
    super.onError(error, handler);
  }
}

class _SignedOutController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedOut();
}

class _CompletionFailingController extends OnboardingController {
  @override
  Future<OnboardingState> build() async =>
      OnboardingReady(draft: _completedDraft(), stage: 2);

  @override
  Future<OnboardingFailure?> complete() async =>
      const CompletionFailedFailure(UnknownOnboardingFailure());
}

OnboardingDraft _completedDraft() {
  final fight = OnboardingBossFight(
    id: newUuid(),
    pillar: 'health',
    title: 'Run 100 km',
  );
  return OnboardingDraft(
    started: true,
    stage: 2,
    antiVision:
        'The unlived Tuesday at 41: scrolling while the work stays unshipped.',
    vision: {
      for (final pillar in onboardingPillars)
        pillar: 'An ordinary Tuesday that honours $pillar',
    },
    statements: const ['I ship verified code before feeds'],
    sleepHours: '49',
    jobHours: '45',
    commuteHours: '5',
    baselineHours: '21',
    nonNegotiablesHours: '6',
    healthBaseline: 'No chronic conditions',
    fixedJobSchedule: 'Sun-Thu 09:00-18:00',
    nonNegotiables: const ['Fajr in jamaa'],
    floors: const {'health': '10', 'deen': '8.5'},
    seasonName: 'Seed Capitalisation Sprint',
    bossFights: [fight],
    dailyLevers: [
      OnboardingDailyLever(
        id: newUuid(),
        parentId: fight.id,
        title: '10-minute walk after Dhuhr',
      ),
    ],
  );
}

Future<void> _settle(WidgetTester tester, [int frames = 10]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _capture(String name) async {
  final boundary =
      _rootKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 1.5);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  print(
    'TASK013_SCREENSHOT $name ${base64Encode(bytes!.buffer.asUint8List())}',
  );
}

GlobalKey _rootKey = GlobalKey();

Widget _uiApp({
  required Widget home,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  List<Object> overrides = const [],
}) => ProviderScope(
  overrides: overrides.cast(),
  child: RepaintBoundary(
    key: _rootKey,
    child: MaterialApp(
      theme: LifeOsTheme.build(brightness),
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
      debugShowCheckedModeBanner: false,
    ),
  ),
);

Future<void> _render(
  WidgetTester tester, {
  required String name,
  required Widget home,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  List<Object> overrides = const [],
  Future<void> Function(WidgetTester)? drive,
}) async {
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _uiApp(
      home: home,
      brightness: brightness,
      locale: locale,
      overrides: overrides,
    ),
  );
  await _settle(tester);
  if (drive != null) {
    await drive(tester);
    await _settle(tester);
  }
  await _capture(name);
  await tester.pumpWidget(const SizedBox.shrink());
  await _settle(tester, 4);
}

Future<TokenResponse> _register(String email) async {
  final api = AuthApi(ApiClient(basePath: lifeosApiBaseUrl));
  final token = await api.authRegister(
    RegisterRequest(
      email: email,
      password: _password,
      displayName: 'Task 013',
    ),
  );
  return token!;
}

Future<void> _clearReinstallState() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  final container = ProviderContainer();
  addTearDown(container.dispose);
  final db = await container.read(lifeOsDatabaseProvider.future);
  await db.clearAll();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('TASK-013 server-backed onboarding completion (real backend)', (
    tester,
  ) async {
    final session = AuthSession();
    await session.clear();
    await _clearReinstallState();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final emailA = 'task013+a$stamp@lifeos.test';
    final emailB = 'task013+b$stamp@lifeos.test';
    final tokenA = await _register(emailA);
    final tokenB = await _register(emailB);

    // Account A: fresh account is not onboarded → gate false (AC2/AC4).
    await session.save(
      AuthTokens(
        accessToken: tokenA.accessToken,
        refreshToken: tokenA.refreshToken,
      ),
    );
    final log = _IdentityNetworkLog();
    final container = ProviderContainer();
    container.read(dioProvider).interceptors.add(log);
    expect(
      (await container.read(authControllerProvider.future)).isSignedIn,
      isTrue,
    );
    expect(await container.read(onboardingCompleteProvider.future), isFalse);
    expect(
      log.entries.any(
        (line) => line.startsWith(
          'GET /api/v1/identity/onboarding-status -> 200 '
          '{"completed":false',
        ),
      ),
      isTrue,
      reason: 'the gate asks the server first',
    );

    // The real gateway persists the three stages then stamps completion (AC2).
    final gateway = container.read(onboardingGatewayProvider);
    final draft = _completedDraft();
    await gateway.putProfile(profileBody(draft, withSeason: true));
    await gateway.putPillars(floorBody(draft));
    await gateway.putGoals(
      bossFights: bossFightBody(draft),
      dailyLevers: dailyLeverBody(draft),
    );
    // All three stage artefacts now exist, so the status derives complete even
    // before the explicit stamp (the same rule that backfills legacy accounts).
    final derived = await gateway.fetchOnboardingStatus();
    expect(derived.completed, isTrue);
    expect(derived.completedAt, isNull, reason: 'derived, not yet stamped');
    final completed = await gateway.completeOnboarding();
    expect(completed.completed, isTrue);
    expect(completed.completedAt, isNotNull);
    final replay = await gateway.completeOnboarding();
    expect(replay.completedAt, completed.completedAt, reason: 'idempotent');
    final stamped = await gateway.fetchOnboardingStatus();
    expect(stamped.completed, isTrue);
    expect(stamped.completedAt, completed.completedAt);
    container.dispose();

    // AC1: reinstall simulation — prefs + local DB wiped, only the Keychain
    // tokens survive. The gate must land on Today AND hydrate the answers.
    await _clearReinstallState();
    final reinstalled = ProviderContainer();
    reinstalled.read(dioProvider).interceptors.add(log);
    expect(
      (await reinstalled.read(authControllerProvider.future)).isSignedIn,
      isTrue,
    );
    expect(
      await reinstalled.read(onboardingCompleteProvider.future),
      isTrue,
      reason: 'a completed account never replays onboarding after reinstall',
    );
    final cache = await reinstalled.read(identityAnswersCacheProvider.future);
    // Hydration runs off the router-gate path; wait for it to land in cache.
    IdentityAnswers? answers;
    for (var i = 0; i < 100 && answers == null; i++) {
      answers = await cache.read();
      if (answers == null) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }
    expect(answers, isNotNull);
    expect(
      answers!.profile?['active_season_name'],
      'Seed Capitalisation Sprint',
    );
    expect(answers.pillars, isNotEmpty);
    expect(answers.goals, isNotEmpty);
    reinstalled.dispose();

    // AC3: account B signed in on the same device (not onboarded) sees the
    // wizard (gate false) and never inherits A's completed flag. The device
    // prefs are NOT cleared: A's cached completed flag stays present and B
    // must still get the wizard.
    await session.save(
      AuthTokens(
        accessToken: tokenB.accessToken,
        refreshToken: tokenB.refreshToken,
      ),
    );
    final prefs = await SharedPreferences.getInstance();
    final subA = userIdFromAccessToken(tokenA.accessToken)!;
    final subB = userIdFromAccessToken(tokenB.accessToken)!;
    expect(
      prefs.getBool('onboarding.complete.$subA'),
      isTrue,
      reason: "A's cached completed flag is still on the device",
    );
    expect(
      prefs.getBool('onboarding.complete.$subB'),
      isNot(isTrue),
      reason: 'B never had a cached flag',
    );
    final containerB = ProviderContainer();
    containerB.read(dioProvider).interceptors.add(log);
    expect(
      (await containerB.read(authControllerProvider.future)).isSignedIn,
      isTrue,
    );
    expect(await containerB.read(onboardingCompleteProvider.future), isFalse);
    expect(
      prefs.getBool('onboarding.complete.$subA'),
      isTrue,
      reason: "B's sign-in never overwrites A's per-user flag",
    );
    expect(
      prefs.getBool('onboarding.complete.$subB'),
      isFalse,
      reason: 'the server said B is incomplete',
    );
    // B has no stages yet: stamping is refused calmly (409).
    final gatewayB = containerB.read(onboardingGatewayProvider);
    await expectLater(
      gatewayB.completeOnboarding(),
      throwsA(isA<OnboardingApiException>()),
    );
    expect(
      log.entries.any(
        (line) =>
            line.startsWith('POST /api/v1/identity/onboarding/complete -> 409'),
      ),
      isTrue,
    );
    containerB.dispose();

    // AC5: server unreachable while local cache says complete → calm fallback.
    await session.save(
      AuthTokens(
        accessToken: tokenA.accessToken,
        refreshToken: tokenA.refreshToken,
      ),
    );
    await prefs.setBool('onboarding.complete.$subA', true);
    final offlineDio = Dio(lifeosRequestOptions(baseUrl: 'http://127.0.0.1:1'));
    final offlineLog = _IdentityNetworkLog();
    offlineDio.interceptors.add(offlineLog);
    final offline = ProviderContainer(
      overrides: [dioProvider.overrideWithValue(offlineDio)],
    );
    expect(
      (await offline.read(authControllerProvider.future)).isSignedIn,
      isTrue,
    );
    expect(
      await offline.read(onboardingCompleteProvider.future),
      isTrue,
      reason: 'cached complete falls back to Today on a network error',
    );
    offline.dispose();

    await session.clear();
  });

  testWidgets(
    'TASK-013 touched UI surfaces (login-first + completion failure)',
    (
      tester,
    ) async {
      // Login-first entry: Sign in + Create account affordances (AC4).
      await _render(
        tester,
        name: 'task013_login_signin_dark_en',
        home: const LoginScreen(),
        overrides: [
          authControllerProvider.overrideWith(_SignedOutController.new),
        ],
      );
      await _render(
        tester,
        name: 'task013_login_signup_dark_en',
        home: const LoginScreen(),
        overrides: [
          authControllerProvider.overrideWith(_SignedOutController.new),
        ],
        drive: (tester) async {
          await tester.tap(find.text('Create a new account'));
        },
      );
      await _render(
        tester,
        name: 'task013_login_signin_dark_ar',
        home: const LoginScreen(),
        locale: const Locale('ar'),
        overrides: [
          authControllerProvider.overrideWith(_SignedOutController.new),
        ],
      );

      // Stage 3 completion failure face (EN + AR): answers saved, stamp failed,
      // draft intact, primary CTA retries (TASK-013 AC2).
      await _render(
        tester,
        name: 'task013_stage3_complete_failed_dark_en',
        home: const OnboardingScreen(),
        overrides: [
          onboardingControllerProvider.overrideWith(
            _CompletionFailingController.new,
          ),
        ],
        drive: (tester) async {
          final finish = find.text('Enter my season');
          await tester.ensureVisible(finish);
          await tester.tap(finish);
          await _settle(tester, 4);
        },
      );
      await _render(
        tester,
        name: 'task013_stage3_complete_failed_dark_ar',
        home: const OnboardingScreen(),
        locale: const Locale('ar'),
        overrides: [
          onboardingControllerProvider.overrideWith(
            _CompletionFailingController.new,
          ),
        ],
        drive: (tester) async {
          final finish = find.text('ادخل موسمي');
          await tester.ensureVisible(finish);
          await tester.tap(finish);
          await _settle(tester, 4);
        },
      );
    },
  );
}
