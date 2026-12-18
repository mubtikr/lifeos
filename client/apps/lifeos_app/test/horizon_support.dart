/// Shared fakes and fixtures for the T-P4-02 / T-W6-01 Horizon suites.
///
/// Test-only: no production code imports this file.
library;

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/horizon/application/horizon_controller.dart';
import 'package:lifeos_app/features/horizon/data/calendar_write_host.dart';
import 'package:lifeos_app/features/horizon/data/external_url_launcher.dart';
import 'package:lifeos_app/features/horizon/data/horizon_gateway.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/features/horizon/presentation/horizon_screen.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:native_bridge/native_bridge.dart';

import 'golden_shared.dart';

/// Fixed clock the Horizon fixtures render around (Saturday 12 Dec 2026, 2 PM).
final horizonDay = DateTime(2026, 12, 12, 14);

/// Cairo prayer snapshot at [horizonDay] with a fixed UTC+02:00 offset so
/// golden clocks never depend on the render machine's timezone.
PrayerHorizonSnapshot horizonPrayerSnapshot() =>
    const OfflinePrayerTimesSource().build(
      city: cityById('cairo')!,
      now: horizonDay,
      utcOffsetSeconds: 2 * 3600,
    );

/// A populated timeline fixture: owned + external events, busy block, tasks,
/// Highlight and telemetry.
HorizonTimeline sampleHorizonTimeline({
  bool fullQueues = false,
  bool withTelemetry = true,
  HorizonGoogleStatus? googleStatus,
}) {
  DateTime at(int hour, [int minute = 0]) =>
      DateTime(2026, 12, 12, hour, minute);
  return HorizonTimeline(
    highlightTitle: 'Ship the Horizon timeline',
    highlightStart: at(11),
    highlightEnd: at(12),
    googleStatus:
        googleStatus ??
        const HorizonGoogleStatus(
          connected: true,
          email: 'founder@lifeos.test',
        ),
    events: [
      HorizonCalendarEvent(
        title: 'Coworker sync',
        start: at(9),
        end: at(9, 30),
        isOwned: false,
        providerEventId: 'coworker-meeting',
        location: 'Studio',
        notes: 'Weekly alignment',
      ),
      HorizonCalendarEvent(
        title: 'LifeOS deep work block',
        start: at(11),
        end: at(12),
        isOwned: true,
        lifeosEventId: 'lifeos:11111111-1111-4111-8111-111111111111',
      ),
      if (fullQueues)
        HorizonCalendarEvent(
          title: 'Design review',
          start: at(15),
          end: at(16),
          isOwned: false,
          providerEventId: 'design-review',
        ),
    ],
    busy: [HorizonBusyBlock(start: at(13), end: at(13, 30))],
    tasks: [
      HorizonQueueTask(
        title: 'Ship invoice',
        status: 'open',
        pillarKey: 'career',
        workspaceTag: 'career_income',
        id: 'task-work-1',
        listName: 'Finance',
        dueAt: at(10),
      ),
      const HorizonQueueTask(
        title: 'Design venture landing page',
        status: 'open',
        pillarKey: 'business',
        workspaceTag: 'business_mission',
        id: 'task-private-1',
      ),
      if (fullQueues) ...[
        const HorizonQueueTask(
          title: 'Quarterly report',
          status: 'done',
          pillarKey: 'career',
          workspaceTag: 'career_income',
          id: 'task-work-done',
        ),
        const HorizonQueueTask(
          title: 'Sketch pricing tiers',
          status: 'open',
          pillarKey: 'business',
          workspaceTag: 'business_mission',
          id: 'task-private-2',
        ),
      ],
    ],
    telemetry: withTelemetry
        ? const HorizonTelemetry(
            deepWorkSeconds: 5400,
            maintenanceSeconds: 1800,
            driftSeconds: 900,
            focusScore: 82,
          )
        : null,
    cachedAt: DateTime(2026, 12, 12, 13, 45),
  );
}

/// Fixed controller serving one [HorizonState] face.
class FixedHorizonController extends HorizonController {
  /// Creates the controller around [value].
  FixedHorizonController(this.value);

  /// The face to serve.
  HorizonState value;

  int refreshCalls = 0;

  @override
  Future<HorizonState> build() async => value;

  @override
  Future<void> refresh() async {
    refreshCalls += 1;
  }
}

/// Controller for tests where a face never resolves (loading skeleton).
class PendingHorizonController extends HorizonController {
  @override
  Future<HorizonState> build() => Completer<HorizonState>().future;
}

/// Fixed prayer controller serving one snapshot; never touches preferences.
class FixedPrayerHorizon extends PrayerHorizon {
  /// Creates the fixed prayer horizon.
  FixedPrayerHorizon(this.value);

  /// The state to serve.
  final PrayerHorizonState value;

  @override
  Future<PrayerHorizonState> build() async => value;
}

/// Empty prayer horizon (no city chosen yet).
class EmptyPrayerHorizon extends PrayerHorizon {
  @override
  Future<PrayerHorizonState> build() async => const PrayerHorizonEmpty();
}

/// Unused-parameter stand-in for a prayer state that stays loading.
class PendingPrayerHorizon extends PrayerHorizon {
  @override
  Future<PrayerHorizonState> build() => Completer<PrayerHorizonState>().future;
}

/// Gateway fake with configurable responses and call recording.
class FakeHorizonGateway extends HorizonGateway {
  /// Creates the fake (the Dio is never used).
  FakeHorizonGateway({
    HorizonWindowResult? window,
    this.tasks = const [],
    this.status = const HorizonGoogleStatus(),
    this.fail = false,
  }) : window = window ?? const HorizonWindowResult(events: [], busy: []),
       super(Dio());

  /// Window returned by `fetchWindow`.
  HorizonWindowResult window;

  /// Tasks returned by `fetchExternalTasks`.
  List<HorizonQueueTask> tasks;

  /// Status returned by `googleStatus`.
  HorizonGoogleStatus status;

  /// When true every read throws [HorizonNetworkFailure].
  bool fail;

  /// When true `fetchWindow` answers 409 `calendar_not_connected`.
  bool windowNotConnected = false;

  /// Dashboard override (null → legacy per-source path).
  HorizonDashboardResult? dashboard;

  /// Telemetry returned by `fetchTelemetry`.
  HorizonTelemetry? telemetry;

  /// OAuth consent session returned by `googleAuthorizeSession`.
  HorizonGoogleAuthSession? session;

  /// Failure thrown by `googleAuthorizeSession`.
  HorizonGatewayFailure? sessionError;

  /// Auto-rules returned by `fetchAutoRules`.
  List<HorizonAutoRule> rules = const [];

  /// HTTP status thrown by `fetchAutoRules` (404/405/501 → unavailable).
  int? rulesErrorStatus;

  /// When true `fetchAutoRules` throws [HorizonNetworkFailure].
  bool rulesNetworkFail = false;

  /// Rule echoed by `putAutoRule` (null keeps the optimistic value).
  HorizonAutoRule? putEcho;

  /// When true `putAutoRule` throws [HorizonNetworkFailure].
  bool putFails = false;

  /// When true `disconnectGoogle` throws [HorizonNetworkFailure].
  bool disconnectFails = false;

  /// When true `completeTask` throws [HorizonNetworkFailure].
  bool completeFails = false;

  /// When true `logTaskFocus` throws [HorizonNetworkFailure].
  bool focusFails = false;

  int windowCalls = 0;
  int taskCalls = 0;
  int statusCalls = 0;
  int sessionCalls = 0;
  int disconnectCalls = 0;
  int completeCalls = 0;
  int fetchRulesCalls = 0;
  int putRulesCalls = 0;

  /// Payloads sent through `putAutoRule`.
  final List<HorizonAutoRule> putPayloads = [];

  /// Task ids passed to `completeTask`.
  final List<String> completedIds = [];

  /// Focus sessions passed to `logTaskFocus`.
  final List<({String taskId, int durationSeconds})> focusLogs = [];

  @override
  Future<HorizonWindowResult> fetchWindow({
    required DateTime start,
    required DateTime end,
  }) async {
    windowCalls += 1;
    if (fail) throw const HorizonNetworkFailure();
    if (windowNotConnected) throw const HorizonServerFailure(409);
    return window;
  }

  @override
  Future<List<HorizonQueueTask>> fetchExternalTasks() async {
    taskCalls += 1;
    if (fail) throw const HorizonNetworkFailure();
    return tasks;
  }

  @override
  Future<HorizonGoogleStatus> googleStatus() async {
    statusCalls += 1;
    if (fail) throw const HorizonNetworkFailure();
    return status;
  }

  @override
  Future<bool> googleConnected() async => (await googleStatus()).connected;

  @override
  Future<HorizonGoogleAuthSession> googleAuthorizeSession() async {
    sessionCalls += 1;
    final error = sessionError;
    if (error != null) throw error;
    return session ??
        const HorizonGoogleAuthSession(
          url: 'https://accounts.google.test/o/oauth2/auth?state=state-1',
          state: 'state-1',
        );
  }

  @override
  Future<String> googleAuthorizeUrl() async =>
      (await googleAuthorizeSession()).url;

  @override
  Future<void> disconnectGoogle() async {
    disconnectCalls += 1;
    if (fail || disconnectFails) throw const HorizonNetworkFailure();
    status = const HorizonGoogleStatus();
  }

  @override
  Future<void> completeTask(String taskId) async {
    completeCalls += 1;
    completedIds.add(taskId);
    if (fail || completeFails) throw const HorizonNetworkFailure();
  }

  @override
  Future<void> logTaskFocus(
    String taskId, {
    required int durationSeconds,
    DateTime? startedAt,
  }) async {
    focusLogs.add((taskId: taskId, durationSeconds: durationSeconds));
    if (fail || focusFails) throw const HorizonNetworkFailure();
  }

  @override
  Future<HorizonDashboardResult?> fetchDashboard({
    required DateTime date,
    int? tzOffsetMinutes,
  }) async => dashboard;

  @override
  Future<HorizonHighlightSummary?> fetchTodayHighlight({
    required DateTime date,
  }) async => null;

  @override
  Future<HorizonTelemetry?> fetchTelemetry({required DateTime date}) async =>
      telemetry;

  @override
  Future<List<HorizonAutoRule>> fetchAutoRules() async {
    fetchRulesCalls += 1;
    if (rulesNetworkFail) throw const HorizonNetworkFailure();
    final status = rulesErrorStatus;
    if (status != null) throw HorizonServerFailure(status);
    return rules;
  }

  @override
  Future<HorizonAutoRule?> putAutoRule(HorizonAutoRule rule) async {
    putRulesCalls += 1;
    putPayloads.add(rule);
    if (putFails) throw const HorizonNetworkFailure();
    return putEcho;
  }
}

/// External URL launcher fake recording every launched URI.
class FakeExternalUrlLauncher implements ExternalUrlLauncher {
  /// URIs passed to [launchExternal].
  final List<Uri> launched = [];

  /// Result returned by [launchExternal].
  bool launchResult = true;

  /// Number of [openAppSettings] calls.
  int openSettingsCalls = 0;

  @override
  Future<bool> launchExternal(Uri url) async {
    launched.add(url);
    return launchResult;
  }

  @override
  Future<bool> openAppSettings() async {
    openSettingsCalls += 1;
    return true;
  }
}

/// EventKit calendar host fake.
class FakeCalendarWriteHost implements CalendarWriteHost {
  /// Result returned by [requestCalendarAccess].
  bool grantResult = true;

  /// Number of permission requests.
  int requestCalls = 0;

  /// Busy intervals returned by [listBusyIntervals].
  List<CalendarBusyIntervalDto> intervals = const [];

  @override
  Future<bool> requestCalendarAccess() async {
    requestCalls += 1;
    return grantResult;
  }

  @override
  Future<List<CalendarBusyIntervalDto>> listBusyIntervals(
    String startIso,
    String endIso,
  ) async => intervals;

  @override
  Future<CalendarEventDto?> upsertLifeOsEvent(CalendarEventDto event) async =>
      event;

  @override
  Future<bool> deleteLifeOsEvent(String lifeosEventId) async => false;
}

/// Provider overrides wiring the real controller to [gateway], [launcher],
/// [host] and the in-memory [store].
List<Object> horizonOverrides({
  required ScopedCacheStore store,
  required FakeHorizonGateway gateway,
  FakeExternalUrlLauncher? launcher,
  FakeCalendarWriteHost? host,
}) => [
  scopedCacheStoreProvider.overrideWith((ref) async => store),
  horizonGatewayProvider.overrideWithValue(gateway),
  externalUrlLauncherProvider.overrideWithValue(
    launcher ?? FakeExternalUrlLauncher(),
  ),
  calendarWriteHostProvider.overrideWithValue(host ?? FakeCalendarWriteHost()),
];

/// App shell for Horizon widget tests with real localization delegates.
Widget horizonTestApp({
  required Widget home,
  List<Object> overrides = const [],
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    overrides: overrides.cast(),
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
  );
}

/// Wraps [HorizonScreen] in a Scaffold with the standard overrides.
Widget horizonScreenApp({
  required HorizonState state,
  DateTime? now,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  List<Object> extraOverrides = const [],
}) {
  return horizonTestApp(
    brightness: brightness,
    locale: locale,
    overrides: [
      horizonControllerProvider.overrideWith(
        () => FixedHorizonController(state),
      ),
      prayerHorizonProvider.overrideWith(
        () => FixedPrayerHorizon(
          PrayerHorizonPopulated(horizonPrayerSnapshot()),
        ),
      ),
      ...extraOverrides,
    ],
    home: Scaffold(body: HorizonScreen(now: now ?? horizonDay)),
  );
}

/// Lets pending microtasks/timers scheduled by controllers settle in tests.
Future<void> settleHorizon(WidgetTester tester, {int frames = 4}) async {
  for (var i = 0; i < frames; i += 1) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Variant helper mirroring `goldenVariants.first` for widget tests that need
/// the app fonts loaded.
void useHorizonSurface(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) {
  applyVariant(tester, goldenVariants.first, surface: size);
}
