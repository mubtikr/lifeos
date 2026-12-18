/// Shared fixtures and fakes for the TASK-103B test suites.
///
/// Test-only: no production code imports this file.
library;

import 'dart:typed_data';

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:lifeos_app/features/rituals/application/evening_ritual_controller.dart';
import 'package:lifeos_app/features/rituals/application/morning_ritual_controller.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';
import 'package:lifeos_app/features/today/domain/today_items.dart';

/// The deterministic civil day every fixture uses.
final fixtureDay = DateTime(2026, 12, 12);

/// The fixed clock the Today goldens render around.
final fixtureNow = DateTime(2026, 12, 12, 14);

/// Today's civil day (cache keys and API day fields follow the wall clock).
DateTime todayDay() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// An in-memory encrypted-store stand-in (no SQLCipher needed in tests).
Future<ScopedCacheStore> memoryScopedStore() async {
  final db = LifeOsDatabase(NativeDatabase.memory());
  return ScopedCacheStore(db, () async => 'test-user');
}

/// The Cairo snapshot at [fixtureNow].
PrayerHorizonSnapshot fixtureSnapshot() =>
    const OfflinePrayerTimesSource().build(
      city: cityById('cairo')!,
      now: fixtureNow,
      utcOffsetSeconds: 2 * 3600,
    );

/// A fixed prayer horizon so no preference plugin is touched.
class FixedHorizon extends PrayerHorizon {
  @override
  Future<PrayerHorizonState> build() async =>
      PrayerHorizonPopulated(fixtureSnapshot());
}

/// A Today controller that serves one fixed face.
class FakeTodayHome extends TodayHome {
  /// Creates the fake around [value].
  FakeTodayHome(this.value);

  /// The face to serve.
  final TodayHomeState value;

  @override
  Future<TodayHomeState> build() async => value;
}

/// A Morning ritual controller serving one fixed state.
class FakeMorningRitual extends MorningRitual {
  /// Creates the fake around [value].
  FakeMorningRitual(this.value);

  /// The state to serve.
  final MorningRitualState value;

  @override
  Future<MorningRitualState> build() async => value;
}

/// An Evening ritual controller serving one fixed state.
class FakeEveningRitual extends EveningRitual {
  /// Creates the fake around [value].
  FakeEveningRitual(this.value);

  /// The state to serve.
  final EveningRitualState value;

  @override
  Future<EveningRitualState> build() async => value;
}

/// A filmstrip controller serving one fixed state.
class FakeFilmstrip extends Filmstrip {
  /// Creates the fake around [value].
  FakeFilmstrip(this.value);

  /// The state to serve.
  final FilmstripState value;

  @override
  Future<FilmstripState> build() async => value;
}

/// A Highlight DTO for the given day.
HighlightDto sampleHighlight({
  DateTime? date,
  String title = 'Ship the Today Home',
  String category = 'satisfaction',
  String status = 'locked',
  int version = 1,
  DateTime? scheduledStart,
  DateTime? scheduledEnd,
}) {
  final day = date ?? todayDay();
  return HighlightDto(
    id: '00000000-0000-4000-8000-000000000001',
    date: day,
    title: title,
    category: category,
    status: status,
    version: version,
    scheduledStart: scheduledStart?.toIso8601String(),
    scheduledEnd: scheduledEnd?.toIso8601String(),
    updatedAt: day.toIso8601String(),
  );
}

/// A populated day with no triage rows (three top-level cards).
TodayHomePopulated samplePopulatedDay() => TodayHomePopulated(
  highlight: sampleHighlight(),
  nextUp: const [NextUpItem(title: 'Ship the parser', timeLabel: '16:20')],
  pills: const ['Read 10 pages'],
);

/// A populated day that also shows the triage banner (four cards).
TodayHomePopulated sampleDayWithTriage() => TodayHomePopulated(
  highlight: sampleHighlight(),
  triage: const [
    TriageItem(title: '2 Finance items to confirm', detail: 'Needs a tag'),
  ],
  nextUp: const [NextUpItem(title: 'Ship the parser', timeLabel: '16:20')],
  pills: const ['Read 10 pages'],
);

/// A memory anchor for [day].
MemoryAnchorDto sampleAnchor({
  required DateTime day,
  String sentence = 'A quiet, finished day.',
  int energy = 4,
  int focus = 5,
}) => MemoryAnchorDto(
  id: '00000000-0000-4000-8000-0000000000${day.day}',
  date: day,
  sentence: sentence,
  energyRating: energy,
  focusRating: focus,
  updatedAt: day.toIso8601String(),
  version: 1,
);

/// A seven-slot week where the first three days have memories.
FilmstripResponse sampleWeek() {
  const sentences = [
    'Morning light on the balcony.',
    'Finished the parser.',
    'Tea with family.',
  ];
  return FilmstripResponse(
    range: 'week',
    from: DateTime(2026, 12, 7),
    to: DateTime(2026, 12, 13),
    slots: [
      for (var index = 0; index < 7; index += 1)
        FilmstripSlotDto(
          date: DateTime(2026, 12, 7 + index),
          anchor: index < sentences.length
              ? sampleAnchor(
                  day: DateTime(2026, 12, 7 + index),
                  sentence: sentences[index],
                )
              : null,
        ),
    ],
  );
}

/// A gateway fake that records calls and can fail on demand.
class FakeGateway extends TimeFocusGateway {
  /// Creates the fake (the Dio is never used).
  FakeGateway() : super(Dio());

  /// Recorded lock calls.
  final lockCalls = <({LockHighlightRequest request, String key})>[];

  /// Recorded update calls.
  final updateCalls = <({UpdateHighlightRequest request, String key})>[];

  /// Recorded anchor calls.
  final anchorCalls = <({UpsertAnchorRequest request, String key})>[];

  /// Recorded presign calls.
  final presignCalls = <PhotoUploadRequest>[];

  /// Recorded photo uploads.
  final uploadCalls = <({String url, int byteLength, String contentType})>[];

  /// Number of filmstrip fetches.
  int filmstripCalls = 0;

  /// Number of month filmstrip fetches.
  int monthFilmstripCalls = 0;

  /// Failure thrown by [lockHighlight].
  GatewayFailure? lockFailure;

  /// Failure thrown by [updateHighlight].
  GatewayFailure? updateFailure;

  /// Failure thrown by [upsertAnchor].
  GatewayFailure? anchorFailure;

  /// Failure thrown by [presignPhoto] / [putPhotoBytes].
  GatewayFailure? photoFailure;

  /// Failure thrown by [weeklyFilmstrip].
  GatewayFailure? filmstripFailure;

  /// The Highlight returned by mutations.
  HighlightDto highlight = sampleHighlight();

  /// The week returned by [weeklyFilmstrip].
  FilmstripResponse week = sampleWeek();

  /// The month returned by [monthlyFilmstrip]; defaults to [week].
  FilmstripResponse? month;

  @override
  Future<HighlightResponse> lockHighlight(
    LockHighlightRequest request, {
    required String idempotencyKey,
  }) async {
    lockCalls.add((request: request, key: idempotencyKey));
    final failure = lockFailure;
    if (failure != null) throw failure;
    return HighlightResponse(highlight: highlight, replayed: false);
  }

  @override
  Future<HighlightDto> updateHighlight(
    UpdateHighlightRequest request, {
    required String idempotencyKey,
  }) async {
    updateCalls.add((request: request, key: idempotencyKey));
    final failure = updateFailure;
    if (failure != null) throw failure;
    return HighlightDto(
      id: highlight.id,
      date: highlight.date,
      title: highlight.title,
      category: highlight.category,
      status: request.status ?? highlight.status,
      version: highlight.version + 1,
      updatedAt: fixtureDay.toIso8601String(),
    );
  }

  @override
  Future<AnchorResponse> upsertAnchor(
    UpsertAnchorRequest request, {
    required String idempotencyKey,
  }) async {
    anchorCalls.add((request: request, key: idempotencyKey));
    final failure = anchorFailure;
    if (failure != null) throw failure;
    return AnchorResponse(
      anchor: sampleAnchor(day: request.date ?? fixtureDay),
      replayed: false,
    );
  }

  @override
  Future<FilmstripResponse> weeklyFilmstrip() async {
    filmstripCalls += 1;
    final failure = filmstripFailure;
    if (failure != null) throw failure;
    return week;
  }

  @override
  Future<FilmstripResponse> monthlyFilmstrip({DateTime? date}) async {
    monthFilmstripCalls += 1;
    final failure = filmstripFailure;
    if (failure != null) throw failure;
    return month ?? week;
  }

  @override
  Future<PhotoUploadResponse> presignPhoto({
    required int byteLength,
    required String contentType,
    DateTime? date,
  }) async {
    presignCalls.add(
      PhotoUploadRequest(
        byteLength: byteLength,
        contentType: contentType,
        date: date,
      ),
    );
    final failure = photoFailure;
    if (failure != null) throw failure;
    return PhotoUploadResponse(
      uploadUrl: 'https://objects.test/upload',
      photoR2Key: 'daily/2026-12-12/photo.jpg',
      expiresAt: '2026-12-12T15:00:00Z',
    );
  }

  @override
  Future<void> putPhotoBytes(
    String uploadUrl,
    Uint8List bytes,
    String contentType,
  ) async {
    uploadCalls.add(
      (url: uploadUrl, byteLength: bytes.length, contentType: contentType),
    );
    final failure = photoFailure;
    if (failure != null) throw failure;
  }
}
