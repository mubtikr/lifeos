import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/today/data/today_cache_store.dart';
import 'package:lifeos_app/features/today/domain/today_items.dart';

import 'task103b_support.dart';

void main() {
  test('triage rows round-trip through the encrypted cache', () async {
    final store = TodayCacheStore(await memoryScopedStore());

    await store.writeTriage(const [
      TriageItem(title: '2 Finance items to confirm', detail: 'Needs a tag'),
      TriageItem(title: '1 AI suggestion'),
    ]);

    final restored = await store.readTriage();
    expect(restored, hasLength(2));
    expect(restored.first.title, '2 Finance items to confirm');
    expect(restored.first.detail, 'Needs a tag');
    expect(restored.last.title, '1 AI suggestion');
  });

  test('next-up rows round-trip through the encrypted cache', () async {
    final store = TodayCacheStore(await memoryScopedStore());

    await store.writeNextUp(const [
      NextUpItem(title: 'Ship the parser', timeLabel: '16:20'),
    ]);

    final restored = await store.readNextUp();
    expect(restored.single.title, 'Ship the parser');
    expect(restored.single.timeLabel, '16:20');
  });

  test('an empty cache reads as empty lists, never as an error', () async {
    final store = TodayCacheStore(await memoryScopedStore());
    expect(await store.readTriage(), isEmpty);
    expect(await store.readNextUp(), isEmpty);
    expect(await store.readPills(), isEmpty);
    expect(await store.readHighlight(todayDay()), isNull);
  });
}
