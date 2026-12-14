/// Shared fakes for the TASK-104 Laser Live Activity suites.
///
/// Test-only: no production code imports this file.
library;

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:lifeos_app/features/today/data/native_widget_host.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';

import 'task103b_support.dart';

/// Records every widget-host call and serves queued AppIntent flags.
class FakeWidgetHost implements NativeWidgetHost {
  /// Snapshot JSON payloads passed to [updateHighlightSnapshot], in order.
  final snapshots = <String>[];

  /// `startLaserLiveActivity` calls in order.
  final starts = <({String title, String endsAtIso})>[];

  /// Number of `endLaserLiveActivity` calls.
  int endCalls = 0;

  /// Queued AppIntent actions returned once by [drainPendingIntents].
  List<String> pending = [];

  @override
  Future<void> updateHighlightSnapshot(String snapshotJson) async {
    snapshots.add(snapshotJson);
  }

  @override
  Future<void> startLaserLiveActivity(String title, String endsAtIso) async {
    starts.add((title: title, endsAtIso: endsAtIso));
  }

  @override
  Future<void> endLaserLiveActivity() async {
    endCalls += 1;
  }

  @override
  Future<List<String>> drainPendingIntents() async {
    final result = List<String>.from(pending);
    pending.clear();
    return result;
  }
}

/// Records the Laser toggle / highlight update calls with canned responses.
class FakeLaserGateway extends TimeFocusGateway {
  /// Creates the fake (the Dio is never used).
  FakeLaserGateway() : super(Dio());

  /// Recorded `toggleLaser` idempotency keys.
  final toggleCalls = <String>[];

  /// Recorded `updateHighlight` calls.
  final updateCalls = <({UpdateHighlightRequest request, String key})>[];

  /// Response served by [toggleLaser].
  LaserToggleResponse toggleResponse = LaserToggleResponse(
    active: true,
    replayed: false,
    session: LaserSessionDto(
      id: '00000000-0000-4000-8000-0000000000aa',
      mode: 'laser',
      startedAt: '2026-12-12T14:00:00.000Z',
    ),
  );

  /// Failure thrown by [toggleLaser].
  GatewayFailure? toggleFailure;

  /// Failure thrown by [updateHighlight].
  GatewayFailure? updateFailure;

  /// The Highlight the server holds.
  HighlightDto highlight = sampleHighlight();

  @override
  Future<LaserToggleResponse> toggleLaser({
    required String idempotencyKey,
  }) async {
    toggleCalls.add(idempotencyKey);
    final failure = toggleFailure;
    if (failure != null) throw failure;
    return toggleResponse;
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
}
