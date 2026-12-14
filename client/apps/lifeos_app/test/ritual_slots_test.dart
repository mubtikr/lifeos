import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/rituals/domain/ritual_slots.dart';

void main() {
  final base = DateTime(2026, 12, 12);

  Map<String, DateTime> anchors({
    int fajr = 5,
    int dhuhr = 12,
    int asr = 15,
    int maghrib = 17,
    int isha = 19,
  }) => {
    'fajr': base.add(Duration(hours: fajr)),
    'dhuhr': base.add(Duration(hours: dhuhr)),
    'asr': base.add(Duration(hours: asr)),
    'maghrib': base.add(Duration(hours: maghrib)),
    'isha': base.add(Duration(hours: isha)),
  };

  test('long windows become 90-minute slots starting at the anchor', () {
    final slots = ritualSlotsFor(
      anchors: anchors(),
      sleepAt: base.add(const Duration(hours: 21)),
    );
    expect(slots, isNotEmpty);
    for (final slot in slots) {
      expect(slot.duration, maximumHighlightDuration);
    }
    expect(slots.first.start, base.add(const Duration(hours: 5)));
  });

  test('windows shorter than 60 minutes are skipped', () {
    final slots = ritualSlotsFor(
      anchors: anchors(dhuhr: 5, asr: 6, maghrib: 7, isha: 8),
      sleepAt: base.add(const Duration(hours: 8, minutes: 59)),
    );
    // 5:00→5:00, 5:00→6:00 (60m → kept), 6:00→7:00 (kept),
    // 7:00→8:00 (kept), 8:00→8:59 (59m → skipped).
    expect(slots, hasLength(3));
  });

  test('windows between 60 and 89 minutes use the whole window', () {
    final slots = ritualSlotsFor(
      anchors: anchors(dhuhr: 6, asr: 8, maghrib: 9, isha: 11),
      sleepAt: base.add(const Duration(hours: 12)),
    );
    final sixty = slots.firstWhere(
      (slot) => slot.duration == const Duration(minutes: 60),
    );
    expect(sixty.end.difference(sixty.start).inMinutes, 60);
    expect(
      slots.every((slot) => slot.duration.inMinutes >= 60),
      isTrue,
    );
  });

  test('slots are ordered oldest first', () {
    final slots = ritualSlotsFor(
      anchors: anchors(),
      sleepAt: base.add(const Duration(hours: 21)),
    );
    for (var i = 1; i < slots.length; i += 1) {
      expect(slots[i].start.isAfter(slots[i - 1].start), isTrue);
    }
  });
}
