// Device walkthrough for TASK-401: the Deen & Relations Deep View rendered
// from the app's own pixels on Android (Genymotion), iOS Simulator and macOS
// (Doc 09 Guard 2), in Dark EN, Light EN and Dark RTL AR — including the five
// states, sheets, Zakat report and offline face — plus a real network
// round-trip of the Dio-backed SpiritualRelationsGateway against a loopback
// HTTP server capturing actual requests/responses (Doc 09 v3.5).
//
// The repository/platform capabilities are stubbed through provider overrides
// so the screenshot run needs no backend; tokens, fonts, widgets and state
// switches are the real shipped code.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/features/spiritual_relations/application/deen_relations_controller.dart';
import 'package:lifeos_app/features/spiritual_relations/data/spiritual_relations_gateway.dart';
import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/deen_relations_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

GlobalKey _rootKey = GlobalKey();

class _FixedController extends DeenRelationsController {
  _FixedController(this.value);

  final DeenRelationsState value;

  @override
  Future<DeenRelationsState> build() async => value;
}

PrayerAnalyticsView _analytics({bool withCorrelation = true}) =>
    PrayerAnalyticsView(
      from: '2026-12-10',
      to: '2026-12-16',
      heatStrip: const [
        HeatDay(date: '2026-12-10', performed: 5, missed: 0),
        HeatDay(date: '2026-12-11', performed: 4, missed: 1),
        HeatDay(date: '2026-12-12', performed: 3, missed: 0),
        HeatDay(date: '2026-12-13', performed: 5, missed: 0),
        HeatDay(date: '2026-12-14', performed: 2, missed: 1),
        HeatDay(date: '2026-12-15', performed: 4, missed: 0),
        HeatDay(date: '2026-12-16', performed: 2, missed: 1),
      ],
      pairedDays: withCorrelation ? 4 : 0,
      lateBedtimeDays: withCorrelation ? 2 : 0,
      fajrMissedOnLateDays: withCorrelation ? 1 : 0,
      missedRateOnLateDays: withCorrelation ? '50' : null,
      fajrMissedOtherDays: 0,
      missedRateOtherDays: withCorrelation ? '0' : null,
      fajrLoggedDays: withCorrelation ? 4 : 0,
    );

List<CadenceEntry> _cadence() => const [
  CadenceEntry(
    contact: RelativeContact(
      id: 'rel-1',
      name: 'Uncle Tarek',
      ring: Ring.closeKin,
      cadenceDays: 7,
      lastContactAt: null,
      notes: 'Prefers morning calls',
      communicationStyle: 'Phone',
    ),
    status: CadenceStatus.breached,
    daysSinceContact: 10,
    daysOverdue: 3,
  ),
  CadenceEntry(
    contact: RelativeContact(
      id: 'rel-2',
      name: 'Cousin Huda',
      ring: Ring.extendedKin,
      cadenceDays: 14,
      lastContactAt: null,
      notes: null,
      communicationStyle: null,
    ),
    status: CadenceStatus.dueSoon,
    daysSinceContact: 13,
    daysOverdue: 0,
  ),
  CadenceEntry(
    contact: RelativeContact(
      id: 'rel-3',
      name: 'Mama',
      ring: Ring.household,
      cadenceDays: 1,
      lastContactAt: null,
      notes: null,
      communicationStyle: null,
    ),
    status: CadenceStatus.ok,
    daysSinceContact: 0,
    daysOverdue: 0,
  ),
];

List<TinyHabitPreset> _tinyHabits() => const [
  TinyHabitPreset(
    key: 'quran_after_fajr',
    titleEn: '1 page of Quran after Fajr',
    titleAr: 'صفحة من القرآن بعد الفجر',
    anchorEvent: 'after_fajr',
    seedAction: 'Read 1 page of Quran',
  ),
  TinyHabitPreset(
    key: 'morning_adhkar_after_breakfast',
    titleEn: 'Morning Adhkar after breakfast',
    titleAr: 'أذكار الصباح بعد الفطور',
    anchorEvent: 'after_breakfast',
    seedAction: 'Read morning Adhkar',
  ),
];

ZakatHawlReport _zakat({bool due = true}) => ZakatHawlReport(
  anchorDate: '2025-11-01',
  asOf: '2026-12-16',
  completionDate: '2026-10-21',
  hawlComplete: true,
  daysRemaining: 0,
  liquidCash: '350000.0000',
  semiLiquid: '120000.5000',
  netZakatable: '470000.5000',
  nisabEgp: '100000.0000',
  zakatDue: due ? '11750.0125' : null,
  zakatRate: '0.025',
);

DeenRelationsData _populated({ZakatHawlReport? zakatReport}) =>
    DeenRelationsPopulated(
      analytics: _analytics(),
      cadence: _cadence(),
      tinyHabits: _tinyHabits(),
      zakatReport: zakatReport,
    );

Widget _app({
  required Widget home,
  required List<Object> overrides,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
}) => ProviderScope(
  key: UniqueKey(),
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
    'TASK401_SCREENSHOT $name ${base64Encode(bytes!.buffer.asUint8List())}',
  );
}

Future<void> _render(
  WidgetTester tester, {
  required String name,
  required DeenRelationsState state,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  String? scrollTarget,
  String? tapText,
}) async {
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: const DeenRelationsScreen(),
      overrides: [
        deenRelationsControllerProvider.overrideWith(
          () => _FixedController(state),
        ),
      ],
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester);
  if (scrollTarget != null) {
    await tester.scrollUntilVisible(
      find.text(scrollTarget).first,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _settle(tester, 6);
  }
  if (tapText != null) {
    await tester.tap(find.text(tapText).first);
    await _settle(tester, 6);
  }
  await _capture(name);
}

// ------------------------------------------------------- loopback contract

Map<String, Object?> _analyticsWire() => {
  'from': '2026-12-10',
  'to': '2026-12-16',
  'heat_strip': [
    {'date': '2026-12-15', 'performed': 5, 'missed': 0},
    {'date': '2026-12-16', 'performed': 0, 'missed': 1},
  ],
  'correlation': {
    'paired_days': 2,
    'late_bedtime_days': 1,
    'fajr_missed_on_late_days': 1,
    'fajr_missed_rate_on_late_days': '100',
    'fajr_missed_other_days': 0,
    'fajr_missed_rate_other_days': '0',
  },
  'fajr_logged_days': 2,
};

Map<String, Object?> _relationshipWire() => {
  'id': 'rel-1',
  'name': 'Aunt Huda',
  'ring': 'extended_kin',
  'cadence_days': 14,
  'last_contact_at': null,
  'notes': 'loves roses',
  'communication_style': 'Visit',
  'created_at': '2026-12-16T10:00:00Z',
  'updated_at': '2026-12-16T10:00:00Z',
};

Map<String, Object?> _cadenceWire() => {
  'relationship': {
    ..._relationshipWire(),
    'id': 'rel-1',
    'name': 'Uncle Tarek',
  },
  'status': 'breached',
  'days_since_contact': 10,
  'days_overdue': 3,
};

Future<void> _runGatewayNetworkCapture() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final records = <Map<String, Object?>>[];
  final subscription = server.listen((request) async {
    final bodyText = await utf8.decoder.bind(request).join();
    final path = request.uri.path;
    final method = request.method;
    String responseBody;
    int status;
    if (method == 'GET' && path == '/api/v1/spiritual/prayer-analytics') {
      status = 200;
      responseBody = jsonEncode(_analyticsWire());
    } else if (method == 'GET' &&
        path == '/api/v1/spiritual/relationships/cadence') {
      status = 200;
      responseBody = jsonEncode([_cadenceWire()]);
    } else if (method == 'GET' &&
        path == '/api/v1/spiritual/deen/tiny-habits') {
      status = 200;
      responseBody = jsonEncode([
        {
          'key': 'quran_after_fajr',
          'title_en': '1 page of Quran after Fajr',
          'title_ar': 'صفحة من القرآن بعد الفجر',
          'anchor_event': 'after_fajr',
          'seed_action': 'Read 1 page of Quran',
        },
      ]);
    } else if (method == 'POST' && path == '/api/v1/spiritual/prayer-logs') {
      status = 201;
      responseBody = jsonEncode({
        'log': {
          'id': 'log-1',
          'date': '2026-12-16',
          'prayer_name': 'fajr',
          'status': 'congregation',
          'created_at': '2026-12-16T04:30:00Z',
        },
        'persisted': true,
      });
    } else if (method == 'GET' && path == '/api/v1/spiritual/prayer-logs') {
      status = 200;
      responseBody = jsonEncode([
        {
          'id': 'log-1',
          'date': '2026-12-16',
          'prayer_name': 'fajr',
          'status': 'congregation',
          'created_at': '2026-12-16T04:30:00Z',
        },
      ]);
    } else if (method == 'POST' && path == '/api/v1/spiritual/relationships') {
      status = 201;
      responseBody = jsonEncode(_relationshipWire());
    } else if (method == 'PATCH' &&
        path.startsWith('/api/v1/spiritual/relationships/')) {
      // Mirrors the real endpoint's PATCH semantics: omitted fields are
      // untouched, an empty notes string clears notes, null cadence clears it.
      final patch = bodyText.isEmpty
          ? const <String, Object?>{}
          : (jsonDecode(bodyText) as Map).cast<String, Object?>();
      final updated = <String, Object?>{..._relationshipWire()};
      if (patch.containsKey('name')) updated['name'] = patch['name'];
      if (patch.containsKey('ring')) updated['ring'] = patch['ring'];
      if (patch.containsKey('cadence_days')) {
        updated['cadence_days'] = patch['cadence_days'];
      }
      if (patch.containsKey('notes')) {
        final notes = patch['notes'];
        updated['notes'] = notes is String && notes.trim().isEmpty
            ? null
            : notes;
      }
      if (patch.containsKey('communication_style')) {
        final style = patch['communication_style'];
        updated['communication_style'] = style is String && style.trim().isEmpty
            ? null
            : style;
      }
      updated['updated_at'] = '2026-12-16T10:00:01Z';
      status = 200;
      responseBody = jsonEncode(updated);
    } else if (method == 'POST' && path.endsWith('/interactions')) {
      status = 201;
      responseBody = jsonEncode({
        'id': 'int-1',
        'relationship_id': 'rel-1',
        'interaction_type': 'call',
        'occurred_at': '2026-12-16T09:30:00Z',
        'summary': 'asked about her knee',
        'created_at': '2026-12-16T09:30:01Z',
      });
    } else if (method == 'GET' && path == '/api/v1/spiritual/zakat/hawl') {
      status = 200;
      responseBody = jsonEncode({
        'anchor_date': '2025-11-01',
        'as_of': '2026-12-16',
        'completion_date': '2026-10-21',
        'hawl_complete': true,
        'days_remaining': 0,
        'zakatable': {
          'liquid_cash': '350000.0000',
          'semi_liquid': '120000.5000',
        },
        'net_zakatable': '470000.5000',
        'nisab_egp': '100000.0000',
        'zakat_due': '11750.0125',
        'zakat_rate': '0.025',
      });
    } else if (method == 'DELETE' &&
        path.startsWith('/api/v1/spiritual/relationships/')) {
      status = 204;
      responseBody = '';
    } else {
      status = 404;
      responseBody = jsonEncode({'error': 'not found'});
    }
    request.response.statusCode = status;
    if (responseBody.isNotEmpty) {
      request.response.headers.contentType = ContentType.json;
      request.response.write(responseBody);
    }
    await request.response.close();
    records.add({
      'method': method,
      'path':
          request.uri.path +
          (request.uri.query.isEmpty ? '' : '?${request.uri.query}'),
      'requestContentType': request.headers.contentType?.mimeType,
      'requestBody': bodyText.isEmpty ? null : bodyText,
      'status': status,
      'responseBody': responseBody,
    });
  });
  final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'));
  final gateway = DioSpiritualRelationsGateway(dio);
  await gateway.prayerAnalytics();
  await gateway.cadenceBoard();
  await gateway.listTinyHabits();
  await gateway.logPrayer(
    date: '2026-12-16',
    prayer: PrayerName.fajr,
    status: PrayerLogStatus.congregation,
    clientEventId: 'prayer-evt-1',
  );
  await gateway.listPrayerLogs(from: '2026-12-15', to: '2026-12-16');
  await gateway.createRelationship(
    name: 'Aunt Huda',
    ring: Ring.extendedKin,
    cadenceDays: 14,
    notes: 'loves roses',
    communicationStyle: 'Visit',
  );
  await gateway.updateRelationship('rel-1', clearCadence: true, notes: '');
  await gateway.logInteraction(
    relationshipId: 'rel-1',
    type: InteractionType.call,
    occurredAt: DateTime.utc(2026, 12, 16, 9, 30),
    summary: 'asked about her knee',
  );
  await gateway.zakatHawl(
    anchorDate: '2025-11-01',
    nisabEgp: '100000.0000',
  );
  await gateway.deleteRelationship('rel-1');
  await subscription.cancel();
  await server.close(force: true);
  print('TASK401_NETWORK ${jsonEncode(records)}');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'TASK-401 Deen & Relations: three variants + states + sheets + zakat '
    '(device pixels)',
    (tester) async {
      await _render(tester, name: '01-populated_dark_en', state: _populated());
      await _render(
        tester,
        name: '02-populated_light_en',
        state: _populated(),
        brightness: Brightness.light,
      );
      await _render(
        tester,
        name: '03-populated_dark_rtl_ar',
        state: _populated(),
        locale: const Locale('ar'),
      );
      await _render(
        tester,
        name: '04-loading_dark_en',
        state: const DeenRelationsLoading(),
      );
      await _render(
        tester,
        name: '05-empty_dark_en',
        state: const DeenRelationsEmpty(),
      );
      await _render(
        tester,
        name: '06-error_dark_en',
        state: const DeenRelationsError(),
      );
      await _render(
        tester,
        name: '07-zakat_report_dark_en',
        state: _populated(zakatReport: _zakat()),
        scrollTarget: 'Zakat Hawl',
      );
      await _render(
        tester,
        name: '08-offline_dark_en',
        state: DeenRelationsOffline(
          analytics: _analytics(),
          cadence: _cadence(),
          tinyHabits: _tinyHabits(),
        ),
      );
      await _render(
        tester,
        name: '09-relatives_dark_rtl_ar',
        state: _populated(),
        locale: const Locale('ar'),
        scrollTarget: 'دائرة الأقارب (صلة الرحم)',
      );
      await _render(
        tester,
        name: '10-zakat_invalid_dark_en',
        state: _populated(),
        scrollTarget: 'Calculate Zakat',
        tapText: 'Calculate Zakat',
      );
      await _render(
        tester,
        name: '11-prayer_sheet_dark_en',
        state: _populated(),
        tapText: 'Log',
      );
      await _render(
        tester,
        name: '12-interaction_sheet_dark_rtl_ar',
        state: _populated(),
        locale: const Locale('ar'),
        scrollTarget: 'دائرة الأقارب (صلة الرحم)',
        tapText: 'سجّل تواصلًا',
      );
      await _render(
        tester,
        name: '13-add_relative_sheet_dark_en',
        state: _populated(),
        scrollTarget: 'Add relative',
        tapText: 'Add relative',
      );
    },
  );

  testWidgets('TASK-401 gateway network round-trip (loopback HTTP)', (
    tester,
  ) async {
    await _runGatewayNetworkCapture();
  });
}
