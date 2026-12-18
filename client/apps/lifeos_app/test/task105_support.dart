/// Shared fakes for the TASK-105 Focus Shield suites.
///
/// Test-only: no production code imports this file.
library;

import 'dart:io';

import 'package:lifeos_app/features/focus_shield/application/bypass_controller.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_events_gateway.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_outbox_store.dart';
import 'package:lifeos_app/features/focus_shield/data/drift_events_gateway.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass_flow_state.dart';
import 'package:lifeos_app/features/focus_shield/domain/focus_shield_state.dart';

/// Records every Focus Shield host call with canned results.
class FakeFocusShieldHost implements FocusShieldHost {
  /// Recorded `applyShield` calls.
  final appliedShields =
      <({List<String> bundleIds, List<String> domains, String mode})>[];

  /// Recorded `grantEmergencyPass` calls.
  final emergencyPasses = <({int minutes, String reason})>[];

  /// Number of `clearShield` calls.
  int clearCalls = 0;

  /// Number of `requestAuthorization` calls.
  int authorizationCalls = 0;

  /// Number of `presentShieldSelectionPicker` calls.
  int pickerCalls = 0;

  /// Number of `drainPendingBypassRequests` calls.
  int drainCalls = 0;

  /// Result served by `requestAuthorization`.
  bool authorized = true;

  /// Result served by `applyShield`.
  bool applyResult = true;

  /// Result served by `clearShield`.
  bool clearResult = true;

  /// Result served by `grantEmergencyPass`.
  bool grantResult = true;

  /// Queued requests returned by `drainPendingBypassRequests`.
  List<String> pendingBypassRequests = [];

  @override
  Future<bool> requestAuthorization() async {
    authorizationCalls += 1;
    return authorized;
  }

  @override
  Future<bool> applyShield({
    required List<String> bundleIds,
    required List<String> domains,
    required String mode,
  }) async {
    appliedShields.add((
      bundleIds: List<String>.from(bundleIds),
      domains: List<String>.from(domains),
      mode: mode,
    ));
    return applyResult;
  }

  @override
  Future<bool> clearShield() async {
    clearCalls += 1;
    return clearResult;
  }

  @override
  Future<bool> grantEmergencyPass({
    required int minutes,
    required String reason,
  }) async {
    emergencyPasses.add((minutes: minutes, reason: reason));
    return grantResult;
  }

  @override
  Future<List<String>> drainPendingBypassRequests() async {
    drainCalls += 1;
    final result = List<String>.from(pendingBypassRequests);
    pendingBypassRequests.clear();
    return result;
  }

  @override
  Future<bool> presentShieldSelectionPicker() async {
    pickerCalls += 1;
    return true;
  }
}

/// A file-backed outbox in a fresh system temp directory.
BypassOutboxStore tempOutboxStore() {
  final dir = Directory.systemTemp.createTempSync('lifeos_t105_outbox_');
  return BypassOutboxStore(File('${dir.path}/bypass_outbox.json'));
}

/// An in-memory outbox that works inside widget tests' fake-async zone.
class MemoryBypassOutbox implements BypassOutbox {
  /// Creates the outbox with optional initial [entries].
  MemoryBypassOutbox([List<BypassOutboxEntry> entries = const []])
    : _entries = [...entries];

  final List<BypassOutboxEntry> _entries;

  @override
  Future<List<BypassOutboxEntry>> read() async =>
      List<BypassOutboxEntry>.unmodifiable(_entries);

  @override
  Future<void> append(BypassOutboxEntry entry) async {
    _entries.add(entry);
  }

  @override
  Future<List<BypassOutboxEntry>> drain() async {
    final drained = List<BypassOutboxEntry>.from(_entries);
    _entries.clear();
    return drained;
  }

  @override
  Future<void> writeAll(List<BypassOutboxEntry> entries) async {
    _entries
      ..clear()
      ..addAll(entries);
  }
}

/// A bypass events gateway that records sends and can fail on demand.
class FakeBypassEventsGateway implements BypassEventsGateway {
  /// Successfully sent entries (in order).
  final sent = <BypassOutboxEntry>[];

  /// How many of the next sends should fail before succeeding again.
  int failuresRemaining = 0;

  /// 1-based attempt numbers that should fail even when [failuresRemaining]
  /// is zero (lets tests fail the Nth send of a drain).
  final Set<int> failAttempts = {};

  /// Total send attempts made so far.
  int attempts = 0;

  @override
  Future<void> send(BypassOutboxEntry entry) async {
    attempts += 1;
    if (failuresRemaining > 0) {
      failuresRemaining -= 1;
      throw Exception('offline');
    }
    if (failAttempts.contains(attempts)) {
      throw Exception('offline');
    }
    sent.add(entry);
  }
}

/// A drift events gateway that records every event in memory.
class FakeDriftEventsGateway implements DriftEventsGateway {
  /// Recorded events (in order).
  final events = <({DriftEventType type, int? driftMinutes, String? domain})>[];

  @override
  Future<void> record({
    required DriftEventType type,
    int? driftMinutes,
    String? domain,
  }) async {
    events.add((type: type, driftMinutes: driftMinutes, domain: domain));
  }
}

/// A shield controller pinned to one state (goldens / widget tests).
class FixedFocusShieldController extends FocusShieldController {
  /// Creates the fixed controller.
  FixedFocusShieldController(this.value);

  /// The state to serve.
  final FocusShieldState value;

  @override
  FocusShieldState build() => value;
}

/// A bypass controller pinned to one step (goldens / widget tests).
class FixedBypassController extends BypassController {
  /// Creates the fixed controller.
  FixedBypassController(this.value);

  /// The step to serve.
  final BypassFlowState value;

  @override
  BypassFlowState build() => value;
}
