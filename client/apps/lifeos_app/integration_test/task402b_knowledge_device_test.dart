// Device walkthrough for TASK-402B: the Knowledge Library Deep View rendered
// from the app's own pixels on Android (Genymotion), iOS Simulator and macOS
// (Doc 09 Guard 2), in Dark EN, Light EN and Dark RTL AR — including the three
// sub-tabs, the five states, the 4-Tier Acquisition ROI Card, the 5-Day
// Renewal Audit Card and the intake/convert/register sheets — plus a real
// network round-trip of the Dio-backed KnowledgeGateway against a loopback
// HTTP server capturing actual requests/responses (Doc 09 v3.5).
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
import 'package:lifeos_app/features/knowledge/application/knowledge_controller.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_gateway.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_deep_view_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

GlobalKey _rootKey = GlobalKey();

DateTime _today() => DateTime(2026, 12, 16);

class _FixedController extends KnowledgeLibraryController {
  _FixedController(this.value);

  final KnowledgeLibraryState value;

  @override
  Future<KnowledgeLibraryState> build() async => value;
}

List<KnowledgeItemView> _items() => const [
  KnowledgeItemView(
    id: 'item-lean',
    title: 'The Lean Startup',
    itemType: KnowledgeItemType.book,
    topics: ['pricing', 'experiments'],
    progressPct: '40.00',
    goalRelevanceScore: '0.8500',
    primaryCategoryId: null,
    createdAt: '2026-12-01T10:00:00Z',
    updatedAt: '2026-12-12T10:00:00Z',
  ),
  KnowledgeItemView(
    id: 'item-persuasion',
    title: 'Executive Presence & Persuasion',
    itemType: KnowledgeItemType.course,
    topics: ['persuasion', 'presence'],
    progressPct: '10.00',
    goalRelevanceScore: '0.6000',
    primaryCategoryId: null,
    createdAt: '2026-12-02T10:00:00Z',
    updatedAt: '2026-12-14T10:00:00Z',
  ),
  KnowledgeItemView(
    id: 'item-chess',
    title: 'Chess Endgame Patterns',
    itemType: KnowledgeItemType.skill,
    topics: ['chess'],
    progressPct: '0.00',
    goalRelevanceScore: null,
    primaryCategoryId: null,
    createdAt: '2026-12-03T10:00:00Z',
    updatedAt: '2026-12-10T10:00:00Z',
  ),
];

List<KnowledgeSubscriptionView> _subscriptions() => const [
  KnowledgeSubscriptionView(
    id: 'sub-almentor',
    providerName: 'almentor.net',
    billingCycle: BillingCycle.monthly,
    cost: '299.0000',
    currency: 'EGP',
    active: true,
    last30dUsageMin: '0',
    nextRenewalDate: '2026-12-21',
    catalogItemCount: 12,
  ),
  KnowledgeSubscriptionView(
    id: 'sub-coursera',
    providerName: 'Coursera',
    billingCycle: BillingCycle.monthly,
    cost: '45.0000',
    currency: 'USD',
    active: true,
    last30dUsageMin: '240.00',
    nextRenewalDate: '2026-12-20',
    catalogItemCount: 4,
  ),
  KnowledgeSubscriptionView(
    id: 'sub-opencode',
    providerName: 'OpenCode Go',
    billingCycle: BillingCycle.yearly,
    cost: '1200.0000',
    currency: 'USD',
    active: true,
    last30dUsageMin: null,
    nextRenewalDate: '2027-01-10',
    catalogItemCount: 0,
  ),
];

List<KnowledgeExperimentView> _experiments() => const [
  KnowledgeExperimentView(
    id: 'exp-1',
    knowledgeItemId: 'item-lean',
    experimentType: 'seven_day_experiment',
    status: 'active',
    linkedEntityId: null,
  ),
];

KnowledgeLibraryPopulated _populated() => KnowledgeLibraryPopulated(
  items: sortByGoalRelevance(_items()),
  subscriptions: _subscriptions(),
  experiments: _experiments(),
);

KnowledgeLibraryOffline _offline() => KnowledgeLibraryOffline(
  items: sortByGoalRelevance(_items()),
  subscriptions: _subscriptions(),
  experiments: _experiments(),
);

AcquisitionRoiView _roi() => const AcquisitionRoiView(
  queryTopic: 'persuasion and pricing',
  recommendationId: 'rec-1',
  tierResolved: 'tier_4_cheapest_paid',
  ownedHits: [
    OwnedHitView(
      item: KnowledgeItemView(
        id: 'item-lean',
        title: 'The Lean Startup',
        itemType: KnowledgeItemType.book,
        topics: ['pricing'],
        progressPct: '40.00',
        goalRelevanceScore: '0.8500',
        primaryCategoryId: null,
        createdAt: '2026-12-01T10:00:00Z',
        updatedAt: '2026-12-12T10:00:00Z',
      ),
      snippet: 'Chapter 4 covers validated pricing experiments.',
    ),
  ],
  subscriptionHits: [
    CatalogHitView(
      providerName: 'almentor.net',
      cost: '299.0000',
      currency: 'EGP',
      courseTitle: 'Executive Presence & Persuasion',
      topics: ['persuasion'],
      url: 'https://almentor.net/courses/persuasion',
    ),
  ],
  freeOption: FreeOptionView(
    title: 'Free pricing guide',
    url: 'https://example.org/pricing-guide',
    snippet: 'A structured free curriculum with worked examples.',
  ),
  paidOption: PaidOptionView(
    title: 'Pricing Strategy Course',
    url: 'https://example.com/pricing-strategy',
    price: 'EGP 1,200',
    snippet: 'Cheapest quality option with regional pricing.',
  ),
  budgetRemaining: '3500.0000',
  budgetCurrency: 'EGP',
  budgetOk: true,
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
      home: const KnowledgeDeepViewScreen(),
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
    'TASK402B_SCREENSHOT $name ${base64Encode(bytes!.buffer.asUint8List())}',
  );
}

Future<void> _render(
  WidgetTester tester, {
  required String name,
  required KnowledgeLibraryState state,
  AcquireSearchState search = const AcquireSearchIdle(),
  KnowledgeTab? tab,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  String? scrollTarget,
  String? tapText,
}) async {
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      overrides: [
        knowledgeLibraryControllerProvider.overrideWith(
          () => _FixedController(state),
        ),
        acquireSearchControllerProvider.overrideWithValue(search),
        knowledgeNowProvider.overrideWithValue(_today()),
      ],
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester);
  if (tab != null) {
    await tester.tap(
      find.byKey(ValueKey<String>('knowledge-tab-${tab.name}')),
    );
    await _settle(tester, 6);
  }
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

Map<String, Object?> _itemWire() => {
  'id': 'item-lean',
  'primary_category_id': null,
  'item_type': 'book',
  'title': 'The Lean Startup',
  'topics': ['pricing', 'experiments'],
  'progress_pct': '40.00',
  'goal_relevance_score': '0.8500',
  'created_at': '2026-12-01T10:00:00Z',
  'updated_at': '2026-12-12T10:00:00Z',
};

Map<String, Object?> _subscriptionWire() => {
  'id': 'sub-almentor',
  'primary_category_id': null,
  'provider_name': 'almentor.net',
  'billing_cycle': 'monthly',
  'cost': '299.0000',
  'currency': 'EGP',
  'active': true,
  'last_30d_usage_min': '0.00',
  'next_renewal_date': '2026-12-21',
  'created_at': '2026-12-01T10:00:00Z',
  'updated_at': '2026-12-01T10:00:00Z',
};

Map<String, Object?> _experimentWire() => {
  'id': 'exp-1',
  'knowledge_item_id': 'item-lean',
  'experiment_type': 'seven_day_experiment',
  'status': 'active',
  'linked_entity_id': null,
  'created_at': '2026-12-15T10:00:00Z',
  'updated_at': '2026-12-15T10:00:00Z',
};

Map<String, Object?> _roiWire() => {
  'query_topic': 'persuasion and pricing',
  'recommendation_id': 'rec-1',
  'tier_resolved': 'tier_4_cheapest_paid',
  'owned_hits': [
    {
      'item': _itemWire(),
      'lex_rank': '0.91',
      'snippet': 'Chapter 4 covers validated pricing experiments.',
    },
  ],
  'subscription_hits': [
    {
      'provider_name': 'almentor.net',
      'cost': '299.0000',
      'currency': 'EGP',
      'item': {
        'id': 'cat-1',
        'subscription_id': 'sub-almentor',
        'course_title': 'Executive Presence & Persuasion',
        'url': 'https://almentor.net/courses/persuasion',
        'topics': ['persuasion'],
        'created_at': '2026-12-10T10:00:00Z',
      },
    },
  ],
  'free_option': {
    'title': 'Free pricing guide',
    'url': 'https://example.org/pricing-guide',
    'snippet': 'A structured free curriculum with worked examples.',
  },
  'paid_option': {
    'title': 'Pricing Strategy Course',
    'url': 'https://example.com/pricing-strategy',
    'price': 'EGP 1,200',
    'snippet': 'Cheapest quality option with regional pricing.',
  },
  'budget': {'currency': 'EGP', 'remaining': '3500.0000'},
  'budget_ok': true,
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
    if (method == 'GET' && path == '/api/v1/knowledge/items') {
      status = 200;
      responseBody = jsonEncode([_itemWire()]);
    } else if (method == 'GET' && path == '/api/v1/knowledge/subscriptions') {
      status = 200;
      responseBody = jsonEncode([
        {'subscription': _subscriptionWire(), 'catalog_items': 12},
      ]);
    } else if (method == 'GET' && path == '/api/v1/knowledge/experiments') {
      status = 200;
      responseBody = jsonEncode([_experimentWire()]);
    } else if (method == 'GET' &&
        path == '/api/v1/knowledge/subscriptions/sub-almentor/catalog') {
      status = 200;
      responseBody = jsonEncode([
        {
          'id': 'cat-1',
          'subscription_id': 'sub-almentor',
          'course_title': 'Executive Presence & Persuasion',
          'url': 'https://almentor.net/courses/persuasion',
          'topics': ['persuasion'],
          'created_at': '2026-12-10T10:00:00Z',
        },
      ]);
    } else if (method == 'POST' &&
        path == '/api/v1/knowledge/acquire-research') {
      status = 200;
      responseBody = jsonEncode(_roiWire());
    } else if (method == 'POST' && path == '/api/v1/knowledge/items') {
      status = 201;
      responseBody = jsonEncode({
        ..._itemWire(),
        'id': 'item-new-1',
        'title': 'Atomic Habits',
        'item_type': 'book',
        'topics': ['habits'],
        'progress_pct': '0.00',
        'goal_relevance_score': '0.4500',
      });
    } else if (method == 'POST' && path == '/api/v1/knowledge/experiments') {
      status = 201;
      responseBody = jsonEncode({
        'experiment': {
          ..._experimentWire(),
          'id': 'exp-new-1',
          'experiment_type': 'micro_habit',
          'linked_entity_id': 'habit-1',
        },
        'linked_entity_id': 'habit-1',
      });
    } else if (method == 'POST' && path == '/api/v1/knowledge/subscriptions') {
      status = 201;
      responseBody = jsonEncode({
        ..._subscriptionWire(),
        'id': 'sub-new-1',
        'provider_name': 'Udemy',
        'billing_cycle': 'monthly',
        'cost': '19.9900',
        'last_30d_usage_min': null,
        'next_renewal_date': '2027-01-05',
      });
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
  final gateway = DioKnowledgeGateway(dio);
  await gateway.listItems();
  await gateway.listSubscriptions();
  await gateway.listExperiments();
  await gateway.subscriptionCatalog('sub-almentor');
  await gateway.acquireResearch('persuasion and pricing');
  await gateway.createItem(
    title: 'Atomic Habits',
    itemType: KnowledgeItemType.book,
    topics: const ['habits'],
  );
  await gateway.convertExperiment(
    knowledgeItemId: 'item-lean',
    target: ConvertTarget.microHabit,
    title: 'The Lean Startup',
  );
  await gateway.registerSubscription(
    providerName: 'Udemy',
    billingCycle: BillingCycle.monthly,
    cost: '19.9900',
    currency: 'EGP',
    nextRenewalDate: '2027-01-05',
  );
  await subscription.cancel();
  await server.close(force: true);
  print('TASK402B_NETWORK ${jsonEncode(records)}');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'TASK-402B Knowledge Library: three sub-tabs + states + ROI/audit cards '
    '(device pixels)',
    (tester) async {
      await _render(
        tester,
        name: '01-owned_populated_dark_en',
        state: _populated(),
      );
      await _render(
        tester,
        name: '02-owned_populated_light_en',
        state: _populated(),
        brightness: Brightness.light,
      );
      await _render(
        tester,
        name: '03-owned_populated_dark_rtl_ar',
        state: _populated(),
        locale: const Locale('ar'),
      );
      await _render(
        tester,
        name: '04-owned_loading_dark_en',
        state: const KnowledgeLibraryLoading(),
      );
      await _render(
        tester,
        name: '05-owned_empty_dark_en',
        state: const KnowledgeLibraryPopulated(
          items: [],
          subscriptions: [],
          experiments: [],
        ),
      );
      await _render(
        tester,
        name: '06-subs_populated_dark_en',
        state: _populated(),
        tab: KnowledgeTab.activeSubscriptions,
      );
      await _render(
        tester,
        name: '07-subs_populated_light_en',
        state: _populated(),
        tab: KnowledgeTab.activeSubscriptions,
        brightness: Brightness.light,
      );
      await _render(
        tester,
        name: '08-subs_populated_dark_rtl_ar',
        state: _populated(),
        tab: KnowledgeTab.activeSubscriptions,
        locale: const Locale('ar'),
      );
      await _render(
        tester,
        name: '09-subs_empty_dark_en',
        state: const KnowledgeLibraryPopulated(
          items: [],
          subscriptions: [],
          experiments: [],
        ),
        tab: KnowledgeTab.activeSubscriptions,
      );
      await _render(
        tester,
        name: '10-value_idle_dark_en',
        state: _populated(),
        tab: KnowledgeTab.valueSearch,
      );
      await _render(
        tester,
        name: '11-value_searching_dark_en',
        state: _populated(),
        tab: KnowledgeTab.valueSearch,
        search: const AcquireSearchLoading(),
      );
      await _render(
        tester,
        name: '12-value_populated_dark_en',
        state: _populated(),
        tab: KnowledgeTab.valueSearch,
        search: AcquireSearchReady(_roi()),
      );
      await _render(
        tester,
        name: '13-value_populated_light_en',
        state: _populated(),
        tab: KnowledgeTab.valueSearch,
        search: AcquireSearchReady(_roi()),
        brightness: Brightness.light,
      );
      await _render(
        tester,
        name: '14-value_populated_dark_rtl_ar',
        state: _populated(),
        tab: KnowledgeTab.valueSearch,
        search: AcquireSearchReady(_roi()),
        locale: const Locale('ar'),
      );
      await _render(
        tester,
        name: '15-value_error_dark_en',
        state: _populated(),
        tab: KnowledgeTab.valueSearch,
        search: const AcquireSearchError(),
      );
      await _render(
        tester,
        name: '16-shell_error_dark_en',
        state: const KnowledgeLibraryError(),
      );
      await _render(
        tester,
        name: '17-offline_dark_en',
        state: _offline(),
      );
      await _render(
        tester,
        name: '18-intake_sheet_dark_en',
        state: _populated(),
        tapText: 'Add a book or course',
      );
      await _render(
        tester,
        name: '19-convert_sheet_dark_en',
        state: _populated(),
        scrollTarget: 'Convert to action',
        tapText: 'Convert to action',
      );
      await _render(
        tester,
        name: '20-register_sheet_dark_en',
        state: const KnowledgeLibraryPopulated(
          items: [],
          subscriptions: [],
          experiments: [],
        ),
        tab: KnowledgeTab.activeSubscriptions,
        tapText: 'Register a subscription',
      );
      await _render(
        tester,
        name: '21-convert_sheet_dark_rtl_ar',
        state: _populated(),
        locale: const Locale('ar'),
        scrollTarget: 'حوّل إلى إجراء',
        tapText: 'حوّل إلى إجراء',
      );
      await _render(
        tester,
        name: '22-value_roi_bottom_dark_en',
        state: _populated(),
        tab: KnowledgeTab.valueSearch,
        search: AcquireSearchReady(_roi()),
        scrollTarget: 'Self-Growth budget remaining: 3,500.00 EGP',
      );
      await _render(
        tester,
        name: '23-subs_audit_top_dark_en',
        state: _populated(),
        tab: KnowledgeTab.activeSubscriptions,
      );
      await _render(
        tester,
        name: '24-subs_list_bottom_dark_en',
        state: _populated(),
        tab: KnowledgeTab.activeSubscriptions,
        scrollTarget: 'Register a subscription',
      );
    },
  );

  testWidgets('TASK-402B gateway network round-trip (loopback HTTP)', (
    tester,
  ) async {
    await _runGatewayNetworkCapture();
  });
}
