import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/today/data/highlight_snapshot.dart';

import 'task103b_support.dart';

void main() {
  test('snapshot is stable for identical inputs', () {
    final first = buildHighlightSnapshotJson(
      now: fixtureNow,
      highlight: sampleHighlight(title: 'Ship the widgets'),
      dayRemainingPercent: 62.5,
      nextPrayer: (
        name: 'Asr',
        startsAt: DateTime.utc(2026, 12, 12, 15, 5),
      ),
    );
    final second = buildHighlightSnapshotJson(
      now: fixtureNow,
      highlight: sampleHighlight(title: 'Ship the widgets'),
      dayRemainingPercent: 62.5,
      nextPrayer: (
        name: 'Asr',
        startsAt: DateTime.utc(2026, 12, 12, 15, 5),
      ),
    );
    expect(first, second);
  });

  test('empty highlight produces the guidance snapshot variant', () {
    final json = buildHighlightSnapshotJson(now: fixtureNow);
    final decoded = jsonDecode(json) as Map<String, dynamic>;
    expect(decoded['schemaVersion'], 1);
    expect(decoded.containsKey('highlight'), isFalse);
    expect(decoded.containsKey('laser'), isFalse);
    expect(decoded.containsKey('pendingIntents'), isFalse);
  });

  test(
    'pending intents and laser state serialize to the shared wire shape',
    () {
      final json = buildHighlightSnapshotJson(
        now: fixtureNow,
        highlight: sampleHighlight(title: 'Ship the widgets'),
        laser: LaserSnapshot(
          title: 'Ship the widgets',
          startedAt: DateTime.utc(2026, 12, 12, 14),
          endsAt: DateTime.utc(2026, 12, 12, 15, 30),
          paused: true,
        ),
        pendingIntents: const [
          PendingWidgetIntent(
            action: 'pause',
            atIso: '2026-12-12T14:04:00.000Z',
          ),
        ],
      );
      final decoded = jsonDecode(json) as Map<String, dynamic>;
      final laser = decoded['laser'] as Map<String, dynamic>;
      expect(laser['paused'], isTrue);
      expect(laser['endsAtIso'], '2026-12-12T15:30:00.000Z');
      final pending = decoded['pendingIntents'] as List<dynamic>;
      expect((pending.single as Map<String, dynamic>)['action'], 'pause');
    },
  );

  test('day remaining percent spans Fajr to sleep and clamps at the edges', () {
    final clockTimes = {
      'fajr': DateTime.utc(2026, 12, 12, 5),
    };
    final sleepAt = DateTime.utc(2026, 12, 12, 21);
    expect(
      computeDayRemainingPercent(
        now: DateTime.utc(2026, 12, 12, 5),
        clockTimes: clockTimes,
        sleepAt: sleepAt,
      ),
      100,
    );
    expect(
      computeDayRemainingPercent(
        now: DateTime.utc(2026, 12, 12, 13),
        clockTimes: clockTimes,
        sleepAt: sleepAt,
      ),
      50,
    );
    expect(
      computeDayRemainingPercent(
        now: DateTime.utc(2026, 12, 12, 22),
        clockTimes: clockTimes,
        sleepAt: sleepAt,
      ),
      0,
    );
    expect(
      computeDayRemainingPercent(
        now: DateTime.utc(2026, 12, 12, 13),
        clockTimes: const {},
        sleepAt: sleepAt,
      ),
      isNull,
    );
  });

  test('next prayer entry picks the first anchor after now', () {
    final clockTimes = {
      'fajr': DateTime.utc(2026, 12, 12, 5),
      'dhuhr': DateTime.utc(2026, 12, 12, 12),
      'asr': DateTime.utc(2026, 12, 12, 15, 5),
    };
    final next = nextPrayerEntry(
      now: DateTime.utc(2026, 12, 12, 13),
      clockTimes: clockTimes,
    );
    expect(next?.key, 'asr');
    expect(prayerDisplayName('asr'), 'Asr');
    expect(
      nextPrayerEntry(
        now: DateTime.utc(2026, 12, 12, 23),
        clockTimes: clockTimes,
      ),
      isNull,
    );
  });
}
