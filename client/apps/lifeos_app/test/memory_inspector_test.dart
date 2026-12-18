import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/settings/memory_inspector/application/memory_inspector_controller.dart';
import 'package:lifeos_app/features/settings/memory_inspector/data/memory_gateway.dart';
import 'package:lifeos_app/features/settings/memory_inspector/data/memory_repository.dart';
import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/memory_inspector_screen.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/widgets/provenance_pill.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'memory_inspector/memory_support.dart';

ProviderContainer _container(
  FakeMemoryRepository repo, {
  List<Object> extra = const [],
}) {
  final container = ProviderContainer(
    overrides: [
      memoryRepositoryProvider.overrideWith((ref) async => repo),
      ...extra.cast(),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<MemoryInspectorState> _firstState(ProviderContainer container) =>
    container.read(memoryInspectorControllerProvider.future);

Widget _wrap(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    theme: LifeOsTheme.build(Brightness.dark),
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
}

Widget _screen(
  FakeMemoryRepository repo, {
  Locale locale = const Locale('en'),
  List<Override> overrides = const [],
}) => ProviderScope(
  key: UniqueKey(),
  overrides: [
    memoryRepositoryProvider.overrideWith((ref) async => repo),
    ...overrides,
  ],
  child: _wrap(const MemoryInspectorScreen(), locale: locale),
);

Finder _listScrollable() => find.descendant(
  of: find.byKey(const ValueKey<String>('memory-list')),
  matching: find.byType(Scrollable),
);

Future<void> _scrollListTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 160, scrollable: _listScrollable());
  await tester.pumpAndSettle();
}

void main() {
  test('loads populated, offline and error faces', () async {
    final populated = await _firstState(
      _container(FakeMemoryRepository()),
    );
    expect(populated, isA<MemoryInspectorPopulated>());
    expect((populated as MemoryInspectorPopulated).facts, hasLength(7));

    final offlineRepo = FakeMemoryRepository(offline: true);
    final offline = await _firstState(_container(offlineRepo));
    expect(offline, isA<MemoryInspectorOffline>());

    final errorRepo = FakeMemoryRepository(
      loadFailure: const MemoryFailure(
        'offline down',
        kind: MemoryFailureKind.offline,
      ),
    );
    final error = await _firstState(_container(errorRepo));
    expect(error, isA<MemoryInspectorError>());
  });

  test('search debounces then forwards scope and pillar filters', () async {
    final repo = FakeMemoryRepository();
    final container = _container(repo);
    await _firstState(container);
    expect(repo.loadCount, 1);

    final notifier = container.read(
      memoryInspectorControllerProvider.notifier,
    )..search('fajr');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(repo.loadCount, 1, reason: 'search must debounce 400ms');

    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(repo.loadCount, 2);
    expect(repo.loadQueries.last, 'current:all:fajr');

    await notifier.setScope(MemoryScope.historical);
    expect(repo.loadQueries.last, 'historical:all:fajr');

    await notifier.setPillar('finance');
    expect(repo.loadQueries.last, 'historical:finance:fajr');
    final state = container.read(memoryInspectorControllerProvider).value;
    expect(state, isA<MemoryInspectorPopulated>());
    final data = state! as MemoryInspectorPopulated;
    expect(data.scope, MemoryScope.historical);
    expect(data.pillarKey, 'finance');
  });

  test('togglePin maps core-budget 422 to coreBudget outcome', () async {
    final repo = FakeMemoryRepository(coreBudgetOnPin: true);
    final container = _container(repo);
    await _firstState(container);
    final notifier = container.read(memoryInspectorControllerProvider.notifier);
    final unpinned = sampleFacts().lastWhere((fact) => !fact.pinnedInCore);
    final outcome = await notifier.togglePin(unpinned);
    expect(outcome, MemoryActionOutcome.coreBudget);
    expect(repo.pinCalls, ['pin:${unpinned.id}']);

    repo.coreBudgetOnPin = false;
    final ok = await notifier.togglePin(unpinned);
    expect(ok, MemoryActionOutcome.ok);
    final state =
        container.read(memoryInspectorControllerProvider).value!
            as MemoryInspectorPopulated;
    expect(
      state.facts.firstWhere((fact) => fact.id == unpinned.id).pinnedInCore,
      isTrue,
    );
  });

  test('edit and delete delegate and reload the snapshot', () async {
    final repo = FakeMemoryRepository();
    final container = _container(repo);
    await _firstState(container);
    final notifier = container.read(memoryInspectorControllerProvider.notifier);
    final fact = sampleFacts().first;
    final edited = await notifier.editMemory(
      fact: fact,
      text: 'Zakat target is 25,000 EGP',
      pillarKey: 'finance',
      importance: '0.95',
    );
    expect(edited, MemoryActionOutcome.ok);
    expect(repo.editCalls.single['fact_text'], 'Zakat target is 25,000 EGP');
    final deleted = await notifier.deleteMemory(fact.id);
    expect(deleted, MemoryActionOutcome.ok);
    expect(repo.deleteCalls, [fact.id]);

    repo.deleteFailure = const MemoryFailure('nope');
    expect(await notifier.deleteMemory(fact.id), MemoryActionOutcome.failed);
  });

  test('provenance pill maps every modality to its icon', () {
    const icons = {
      SourceModality.chat: Icons.chat_bubble_outline,
      SourceModality.roomMic: Icons.mic_none,
      SourceModality.callAudio: Icons.call_outlined,
      SourceModality.smartGlasses: Icons.visibility_outlined,
      SourceModality.mcpTool: Icons.extension_outlined,
      SourceModality.telemetry: Icons.monitor_heart_outlined,
      SourceModality.finance: Icons.payments_outlined,
    };
    for (final entry in icons.entries) {
      expect(ProvenancePill.iconFor(entry.key), entry.value);
    }
    expect(
      ProvenancePill.accentFor(SourceModality.mcpTool),
      LifeOSTokens.pillarKnowledge,
    );
    expect(
      ProvenancePill.accentFor(SourceModality.finance),
      LifeOSTokens.pillarFinance,
    );
    expect(ProvenancePill.accentFor(SourceModality.chat), isNull);
  });

  testWidgets('populated screen renders facts, pills and 48dp targets', (
    tester,
  ) async {
    await tester.pumpWidget(_screen(FakeMemoryRepository()));
    await tester.pumpAndSettle();
    expect(find.text('Memory'), findsOneWidget);
    expect(find.textContaining('Zakat savings target'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('Finance'), findsWidgets);

    for (final id in ['fact-zakat', 'fact-fajr']) {
      for (final prefix in ['memory-pin', 'memory-edit', 'memory-delete']) {
        final size = tester.getSize(
          find.byKey(ValueKey<String>('$prefix-$id')),
        );
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
    }
  });

  testWidgets('empty, no-results and error faces show exact copy', (
    tester,
  ) async {
    await tester.pumpWidget(_screen(FakeMemoryRepository(facts: const [])));
    await tester.pumpAndSettle();
    expect(find.text('No memories yet.'), findsOneWidget);
    expect(
      find.text(
        "Laya remembers facts as you use LifeOS — they'll appear here.",
      ),
      findsOneWidget,
    );
    expect(find.text('Refresh'), findsOneWidget);

    final repo = FakeMemoryRepository(facts: const []);
    await tester.pumpWidget(_screen(repo));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('memory-search-field')),
      'zzz',
    );
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(find.text('No results for "\u2066zzz\u2069".'), findsOneWidget);
    expect(
      find.text('Try a different pillar or a shorter word.'),
      findsOneWidget,
    );

    final errorRepo = FakeMemoryRepository(
      loadFailure: const MemoryFailure('down'),
    );
    await tester.pumpWidget(_screen(errorRepo));
    await tester.pumpAndSettle();
    expect(find.text("We couldn't load your memory."), findsOneWidget);
    expect(find.text('Check your connection and try again.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('edit dialog tolerates a custom pillar key', (tester) async {
    const custom = MemoryFactView(
      id: 'fact-custom',
      pillarKey: 'legacy_custom',
      factText: 'Custom pillar fact',
      importance: '0.5',
      validFrom: '2026-12-01T08:00:00Z',
      validUntil: null,
      supersededBy: null,
      sourceModality: SourceModality.chat,
      participants: [],
      createdAt: '2026-12-01T08:00:00Z',
      pinnedInCore: false,
    );
    final repo = FakeMemoryRepository(facts: const [custom]);
    await tester.pumpWidget(_screen(repo));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('memory-edit-fact-custom')),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('legacy_custom'), findsWidgets);
  });

  testWidgets('offline face shows banner and cached facts', (tester) async {
    await tester.pumpWidget(_screen(FakeMemoryRepository(offline: true)));
    await tester.pumpAndSettle();
    expect(
      find.text(
        "You're offline — showing your cached memory. "
        'It syncs when you reconnect.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Zakat savings target'), findsOneWidget);
  });

  testWidgets('Arabic RTL renders without overflow', (tester) async {
    await tester.pumpWidget(
      _screen(FakeMemoryRepository(), locale: const Locale('ar')),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('الذاكرة'), findsOneWidget);
    expect(find.text('الحالية'), findsOneWidget);
    expect(find.textContaining('Zakat savings target'), findsOneWidget);
  });

  testWidgets(
    'cached repository falls back to the encrypted cache when offline',
    (
      tester,
    ) async {
      final gateway = FakeMemoryGateway();
      final cache = MemoryMemoryCache();
      final repository = CachedMemoryRepository(gateway: gateway, cache: cache);
      final online = await repository.loadSnapshot(scope: MemoryScope.current);
      expect(online.offline, isFalse);
      expect(online.facts, hasLength(7));
      expect(cache.values.keys, contains('snapshot:current:all:'));

      gateway.readFailure = const MemoryFailure(
        'offline',
        kind: MemoryFailureKind.offline,
      );
      final offline = await repository.loadSnapshot(scope: MemoryScope.current);
      expect(offline.offline, isTrue);
      expect(offline.facts, hasLength(7));
      expect(
        offline.facts.first.factText,
        'Zakat savings target is 20,000 EGP this year',
      );

      // Without a cached entry the offline failure surfaces (Error face path).
      final emptyCache = MemoryMemoryCache();
      final uncached = CachedMemoryRepository(
        gateway: gateway,
        cache: emptyCache,
      );
      await expectLater(
        uncached.loadSnapshot(scope: MemoryScope.current),
        throwsA(isA<MemoryFailure>()),
      );

      // A best-effort cache write failure never breaks an online load.
      final throwing = CachedMemoryRepository(
        gateway: FakeMemoryGateway(),
        cache: ThrowingMemoryCache(),
      );
      final stillOnline = await throwing.loadSnapshot(
        scope: MemoryScope.current,
      );
      expect(stillOnline.offline, isFalse);
    },
  );

  testWidgets('load more paginates with cursors until the last page', (
    tester,
  ) async {
    final repo = FakeMemoryRepository()..paginationPageSize = 3;
    await tester.pumpWidget(_screen(repo));
    await tester.pumpAndSettle();
    expect(repo.loadCursors, [null]);
    expect(find.textContaining('Zakat savings target'), findsOneWidget);
    final loadMore = find.byKey(const ValueKey<String>('memory-load-more'));

    await _scrollListTo(tester, loadMore);
    await tester.tap(loadMore);
    await tester.pumpAndSettle();
    expect(repo.loadCursors, [null, '3']);

    await _scrollListTo(tester, loadMore);
    await tester.tap(loadMore);
    await tester.pumpAndSettle();
    expect(repo.loadCursors, [null, '3', '6']);
    expect(loadMore, findsNothing);
  });

  testWidgets('delete confirms, offers Undo and restores the fact', (
    tester,
  ) async {
    final repo = FakeMemoryRepository();
    await tester.pumpWidget(_screen(repo));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('memory-delete-fact-zakat')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Forget this memory?'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('memory-delete-confirm')),
    );
    await tester.pumpAndSettle();
    expect(repo.deleteCalls, ['fact-zakat']);
    expect(find.text('Memory forgotten'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(repo.restoreCalls, ['fact-zakat']);
    expect(find.text('Memory restored'), findsOneWidget);
    expect(find.textContaining('Zakat savings target'), findsOneWidget);
  });

  testWidgets('pin core-budget 422 shows calm localized companion copy', (
    tester,
  ) async {
    final repo = FakeMemoryRepository(coreBudgetOnPin: true);
    await tester.pumpWidget(_screen(repo));
    await tester.pumpAndSettle();
    final pin = find.byKey(const ValueKey<String>('memory-pin-fact-room'));
    await _scrollListTo(tester, pin);
    await tester.tap(pin);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Your pinned core memory is full (800 tokens). Unpin a fact first.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('edit dialog parses Arabic-Indic percentages and rejects 150', (
    tester,
  ) async {
    final repo = FakeMemoryRepository();
    await tester.pumpWidget(_screen(repo));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('memory-edit-fact-zakat')),
    );
    await tester.pumpAndSettle();
    final importance = find.byKey(
      const ValueKey<String>('memory-edit-importance'),
    );
    await tester.enterText(importance, '150');
    await tester.tap(
      find.byKey(const ValueKey<String>('memory-edit-save')),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Enter an importance between 0 and 100%.'),
      findsOneWidget,
    );
    expect(repo.editCalls, isEmpty);

    await tester.enterText(importance, '٩٥');
    await tester.tap(
      find.byKey(const ValueKey<String>('memory-edit-save')),
    );
    await tester.pumpAndSettle();
    expect(repo.editCalls, hasLength(1));
    expect(repo.editCalls.single['importance'], '0.95');
    expect(find.text('Changes saved'), findsOneWidget);
  });

  testWidgets('edit 422 validation code maps to calm localized copy', (
    tester,
  ) async {
    final repo = FakeMemoryRepository()
      ..editFailure = const MemoryFailure(
        'unprocessable',
        kind: MemoryFailureKind.validation,
        validation: true,
        code: 'fact_text_too_long',
        serverDetail: 'fact_text must be at most 280 chars',
      );
    await tester.pumpWidget(_screen(repo));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('memory-edit-fact-zakat')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('memory-edit-save')),
    );
    await tester.pumpAndSettle();
    expect(find.text('The fact text is too long.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('memory-edit-error')),
      findsOneWidget,
    );
  });

  testWidgets('opening a fact loads its supersession history chain', (
    tester,
  ) async {
    final repo = FakeMemoryRepository();
    repo.histories['fact-zakat'] = const MemoryHistory(
      chain: [
        MemoryHistoryEntry(
          id: 'fact-old-zakat',
          factText: 'Zakat savings target was 15,000 EGP',
          relation: 'supersedes',
        ),
        MemoryHistoryEntry(
          id: 'fact-zakat',
          factText: 'Zakat savings target is 20,000 EGP this year',
          relation: 'current',
        ),
      ],
    );
    await tester.pumpWidget(_screen(repo));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('memory-card-body-fact-zakat')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('memory-detail-fact-zakat')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('memory-history-fact-old-zakat')),
      findsOneWidget,
    );
    expect(find.text('Zakat savings target was 15,000 EGP'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
  });

  testWidgets('history failure shows calm unavailable line', (tester) async {
    final repo = FakeMemoryRepository()
      ..historyFailure = const MemoryFailure('missing', statusCode: 404);
    await tester.pumpWidget(_screen(repo));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('memory-card-body-fact-zakat')),
    );
    await tester.pumpAndSettle();
    expect(
      find.text("History isn't available right now."),
      findsOneWidget,
    );
  });

  testWidgets('desktop bulk mode pins and deletes selected facts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = FakeMemoryRepository();
    await tester.pumpWidget(
      _screen(
        repo,
        overrides: [
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities(platform: TargetPlatform.macOS),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('memory-detail-empty')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('memory-bulk-toggle')),
    );
    await tester.pumpAndSettle();
    final check = find.byKey(
      const ValueKey<String>('memory-bulk-check-fact-room'),
    );
    await _scrollListTo(tester, check);
    await tester.tap(check);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('memory-bulk-count')),
      findsOneWidget,
    );
    expect(find.text('1 selected'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('memory-bulk-delete')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('memory-bulk-delete-confirm')),
    );
    await tester.pumpAndSettle();
    expect(repo.bulkCalls, ['delete:fact-room']);
    expect(find.text('1 facts updated'), findsOneWidget);
  });
}
