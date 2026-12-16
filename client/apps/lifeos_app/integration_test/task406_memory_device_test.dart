// Device walkthrough for TASK-406: the AI Memory Inspector rendered from the
// app's own pixels on Android (Genymotion), iOS Simulator and macOS
// (Doc 09 Guard 2) in Dark EN, Light EN and Dark RTL AR — including the five
// states, the Historical scope, provenance pills, the Edit/Delete dialogs and
// the core-budget pin error — plus a real network round-trip of the
// Dio-backed MemoryGateway against a loopback HTTP server capturing actual
// requests/responses (Doc 09 v3.5).
//
// The repository is stubbed through a provider override so the screenshot run
// needs no backend; tokens, fonts, widgets and state switches are the real
// shipped code.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/features/settings/memory_inspector/application/memory_inspector_controller.dart';
import 'package:lifeos_app/features/settings/memory_inspector/data/memory_gateway.dart';
import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/memory_inspector_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

GlobalKey _rootKey = GlobalKey();

class _FixedController extends MemoryInspectorController {
  _FixedController(this.value);

  final MemoryInspectorState value;

  @override
  Future<MemoryInspectorState> build() async => value;
}

class _BudgetController extends _FixedController {
  _BudgetController(super.value);

  @override
  Future<MemoryActionOutcome> togglePin(MemoryFactView fact) async =>
      MemoryActionOutcome.coreBudget;
}

List<MemoryFactView> _facts() => const [
  MemoryFactView(
    id: 'fact-zakat',
    pillarKey: 'finance',
    factText: 'Zakat savings target is 20,000 EGP this year',
    importance: '0.9',
    validFrom: '2026-12-01T08:00:00Z',
    validUntil: null,
    supersededBy: null,
    sourceModality: SourceModality.finance,
    participants: [],
    createdAt: '2026-12-01T08:00:00Z',
    pinnedInCore: true,
    memoryRank: '1.4521',
  ),
  MemoryFactView(
    id: 'fact-fajr',
    pillarKey: 'deen',
    factText: 'Fajr deep work keeps me calm — أحب العمل بعد الفجر',
    importance: '0.85',
    validFrom: '2026-12-02T05:10:00Z',
    validUntil: null,
    supersededBy: null,
    sourceModality: SourceModality.chat,
    participants: ['Ali'],
    createdAt: '2026-12-02T05:10:00Z',
    pinnedInCore: true,
    memoryRank: '1.2204',
  ),
  MemoryFactView(
    id: 'fact-room',
    pillarKey: 'family',
    factText: 'Uncle Samir asked about the Q1 launch plan on the family call',
    importance: '0.7',
    validFrom: '2026-12-05T19:00:00Z',
    validUntil: null,
    supersededBy: null,
    sourceModality: SourceModality.roomMic,
    participants: ['Uncle Samir', 'Mona'],
    createdAt: '2026-12-05T19:00:00Z',
    pinnedInCore: false,
    memoryRank: '0.9801',
  ),
  MemoryFactView(
    id: 'fact-meeting',
    pillarKey: 'career',
    factText: 'Meeting decision: ship the MVP checkout flow before pricing',
    importance: '0.75',
    validFrom: '2026-12-06T11:30:00Z',
    validUntil: null,
    supersededBy: null,
    sourceModality: SourceModality.callAudio,
    participants: ['Mostafa'],
    createdAt: '2026-12-06T11:30:00Z',
    pinnedInCore: false,
    memoryRank: '0.8710',
  ),
  MemoryFactView(
    id: 'fact-chess',
    pillarKey: 'growth',
    factText: 'Chess.com rapid rating climbed to 1420 after endgame drills',
    importance: '0.65',
    validFrom: '2026-12-08T21:00:00Z',
    validUntil: null,
    supersededBy: null,
    sourceModality: SourceModality.mcpTool,
    participants: [],
    createdAt: '2026-12-08T21:00:00Z',
    pinnedInCore: false,
    memoryRank: '0.7321',
  ),
  MemoryFactView(
    id: 'fact-telemetry',
    pillarKey: 'health',
    factText: 'Sleep averaged 6h 10m during the launch week',
    importance: '0.6',
    validFrom: '2026-12-10T06:00:00Z',
    validUntil: null,
    supersededBy: null,
    sourceModality: SourceModality.telemetry,
    participants: [],
    createdAt: '2026-12-10T06:00:00Z',
    pinnedInCore: false,
    memoryRank: '0.4410',
  ),
];

List<MemoryFactView> _historicalFacts() => const [
  MemoryFactView(
    id: 'fact-old-salary',
    pillarKey: 'finance',
    factText: 'Old salary was 10,000 EGP',
    importance: '0.5',
    validFrom: '2026-01-01T08:00:00Z',
    validUntil: '2026-12-01T08:00:00Z',
    supersededBy: 'fact-new-salary-1234',
    sourceModality: SourceModality.chat,
    participants: [],
    createdAt: '2026-01-01T08:00:00Z',
    pinnedInCore: false,
    memoryRank: '0.2101',
  ),
  MemoryFactView(
    id: 'fact-old-gym',
    pillarKey: 'health',
    factText: 'Gym plan was three evening sessions',
    importance: '0.4',
    validFrom: '2026-02-01T08:00:00Z',
    validUntil: '2026-12-02T08:00:00Z',
    supersededBy: 'fact-new-gym-5678',
    sourceModality: SourceModality.roomMic,
    participants: [],
    createdAt: '2026-02-01T08:00:00Z',
    pinnedInCore: false,
    memoryRank: '0.1102',
  ),
];

MemoryInspectorPopulated _populated() => MemoryInspectorPopulated(
  facts: _facts(),
  scope: MemoryScope.current,
  pillarKey: null,
  query: '',
);

MemoryInspectorPopulated _historical() => MemoryInspectorPopulated(
  facts: _historicalFacts(),
  scope: MemoryScope.historical,
  pillarKey: null,
  query: '',
);

MemoryInspectorOffline _offline() => MemoryInspectorOffline(
  facts: _facts(),
  scope: MemoryScope.current,
  pillarKey: null,
  query: '',
);

Widget _app({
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
      home: const MemoryInspectorScreen(),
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
    'TASK406_SCREENSHOT $name ${base64Encode(bytes!.buffer.asUint8List())}',
  );
}

Future<void> _render(
  WidgetTester tester, {
  required String name,
  required MemoryInspectorState state,
  bool budgetController = false,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  String? tapKey,
  String? enterSearch,
}) async {
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      overrides: [
        memoryInspectorControllerProvider.overrideWith(
          () => budgetController
              ? _BudgetController(state)
              : _FixedController(state),
        ),
      ],
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester);
  if (tapKey != null) {
    await tester.tap(find.byKey(ValueKey<String>(tapKey)));
    await _settle(tester, 6);
  }
  if (enterSearch != null) {
    await tester.enterText(
      find.byKey(const ValueKey<String>('memory-search-field')),
      enterSearch,
    );
    await _settle(tester, 6);
  }
  await _capture(name);
}

// ------------------------------------------------------- loopback contract

Map<String, Object?> _factWire({bool pinned = false}) => {
  'id': 'fact-zakat',
  'pillar_key': 'finance',
  'fact_text': 'Zakat savings target is 20,000 EGP this year',
  'importance': '0.9',
  'valid_from': '2026-12-01T08:00:00+00:00',
  'valid_until': null,
  'superseded_by': null,
  'source_modality': 'finance',
  'source_device_id': null,
  'participants': <String>[],
  'raw_media_purged_at': null,
  'created_at': '2026-12-01T08:00:00+00:00',
  'updated_at': '2026-12-01T08:00:00+00:00',
  'pinned_in_core': pinned,
  'memory_rank': '1.4521',
};

Future<void> _runGatewayNetworkCapture() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final records = <Map<String, Object?>>[];
  final subscription = server.listen((request) async {
    final bodyText = await utf8.decoder.bind(request).join();
    final path = request.uri.path;
    final method = request.method;
    var responseBody = '';
    int status;
    if (method == 'GET' && path == '/api/v1/memory/facts') {
      status = 200;
      responseBody = jsonEncode([_factWire()]);
    } else if (method == 'POST' &&
        path == '/api/v1/memory/facts/fact-zakat/pin') {
      status = 200;
      responseBody = jsonEncode(_factWire(pinned: true));
    } else if (method == 'DELETE' &&
        path == '/api/v1/memory/facts/fact-zakat/pin') {
      status = 200;
      responseBody = jsonEncode(_factWire());
    } else if (method == 'PATCH' && path == '/api/v1/memory/facts/fact-zakat') {
      status = 200;
      responseBody = jsonEncode({
        ..._factWire(),
        'fact_text': 'Zakat savings target is 25,000 EGP',
        'importance': '0.95',
      });
    } else if (method == 'DELETE' &&
        path == '/api/v1/memory/facts/fact-zakat') {
      status = 204;
    } else if (method == 'POST' && path == '/api/v1/memory/facts') {
      status = 422;
      responseBody = jsonEncode({
        'type': 'about:blank',
        'title': 'Unprocessable Entity',
        'status': 422,
        'detail': 'core persona block budget exceeded',
        'instance': '/api/v1/memory/facts',
        'code': 'memory_core_budget',
      });
      request.response.headers.contentType = ContentType(
        'application',
        'problem+json',
      );
      request.response.statusCode = status;
      request.response.write(responseBody);
      await request.response.close();
      records.add({
        'method': method,
        'path': path,
        'requestBody': bodyText.isEmpty ? null : bodyText,
        'status': status,
        'responseBody': responseBody,
      });
      return;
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
  final gateway = DioMemoryGateway(dio);
  await gateway.fetchFacts(scope: MemoryScope.current, query: 'zakat');
  await gateway.fetchFacts(scope: MemoryScope.historical);
  await gateway.pinFact('fact-zakat');
  await gateway.unpinFact('fact-zakat');
  await gateway.editFact(
    id: 'fact-zakat',
    factText: 'Zakat savings target is 25,000 EGP',
    importance: '0.95',
  );
  await gateway.deleteFact('fact-zakat');
  await subscription.cancel();
  await server.close(force: true);
  print('TASK406_NETWORK ${jsonEncode(records)}');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'TASK-406 AI Memory Inspector: states + historical + dialogs '
    '(device pixels)',
    (tester) async {
      await _render(
        tester,
        name: '01-populated_dark_en',
        state: _populated(),
      );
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
        state: const MemoryInspectorLoading(),
      );
      await _render(
        tester,
        name: '05-empty_dark_en',
        state: const MemoryInspectorPopulated(
          facts: [],
          scope: MemoryScope.current,
          pillarKey: null,
          query: '',
        ),
      );
      await _render(
        tester,
        name: '06-search_empty_dark_en',
        state: const MemoryInspectorPopulated(
          facts: [],
          scope: MemoryScope.current,
          pillarKey: null,
          query: 'zakat 2020',
        ),
      );
      await _render(
        tester,
        name: '07-error_dark_en',
        state: const MemoryInspectorError(),
      );
      await _render(
        tester,
        name: '08-offline_dark_en',
        state: _offline(),
      );
      await _render(
        tester,
        name: '09-offline_light_en',
        state: _offline(),
        brightness: Brightness.light,
      );
      await _render(
        tester,
        name: '10-historical_dark_en',
        state: _historical(),
      );
      await _render(
        tester,
        name: '11-historical_dark_rtl_ar',
        state: _historical(),
        locale: const Locale('ar'),
      );
      await _render(
        tester,
        name: '12-edit_dialog_dark_en',
        state: _populated(),
        tapKey: 'memory-edit-fact-zakat',
      );
      await _render(
        tester,
        name: '13-delete_dialog_dark_en',
        state: _populated(),
        tapKey: 'memory-delete-fact-zakat',
      );
      await _render(
        tester,
        name: '14-pin_budget_snackbar_dark_en',
        state: _populated(),
        budgetController: true,
        tapKey: 'memory-pin-fact-zakat',
      );
    },
  );

  testWidgets('TASK-406 MemoryGateway loopback network capture', (
    tester,
  ) async {
    await _runGatewayNetworkCapture();
  });
}
