/// Thin Dart seam over the Pigeon `FocusShieldService` host (TASK-105).
///
/// Off iOS (Android fast loop, widget tests, goldens) the Pigeon channel is
/// absent: every call degrades to a safe no-op / `false` so the feature
/// renders identically everywhere (Doc 01 §5 cross-platform parity) — the
/// same graceful-degrade pattern as `native_widget_host.dart`.
library;

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:native_bridge/native_bridge.dart';

/// The Focus Shield capabilities the feature needs.
abstract interface class FocusShieldHost {
  /// Requests FamilyControls `.individual` authorization.
  Future<bool> requestAuthorization();

  /// Shields the selected applications and web domains for [mode].
  Future<bool> applyShield({
    required List<String> bundleIds,
    required List<String> domains,
    required String mode,
  });

  /// Removes the shield.
  Future<bool> clearShield();

  /// Clears the shield for [minutes] and auto-reapplies it on expiry.
  Future<bool> grantEmergencyPass({
    required int minutes,
    required String reason,
  });

  /// Returns and clears the bypass requests recorded by the shield action
  /// extension.
  Future<List<String>> drainPendingBypassRequests();

  /// Presents the system app/domain picker and persists the selection.
  Future<bool> presentShieldSelectionPicker();
}

/// Production host backed by the generated Pigeon bindings.
class PigeonFocusShieldHost implements FocusShieldHost {
  /// Creates the Pigeon-backed host.
  const PigeonFocusShieldHost();

  FocusShieldService get _service => FocusShieldService();

  @override
  Future<bool> requestAuthorization() async {
    try {
      return await _service.requestAuthorization();
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> applyShield({
    required List<String> bundleIds,
    required List<String> domains,
    required String mode,
  }) async {
    try {
      await _service.applyShield(bundleIds, domains, mode);
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> clearShield() async {
    try {
      await _service.clearShield();
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> grantEmergencyPass({
    required int minutes,
    required String reason,
  }) async {
    try {
      await _service.grantEmergencyPass(minutes, reason);
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<List<String>> drainPendingBypassRequests() async {
    try {
      return await _service.drainPendingBypassRequests();
    } on Object {
      return const [];
    }
  }

  @override
  Future<bool> presentShieldSelectionPicker() async {
    try {
      return await _service.presentShieldSelectionPicker();
    } on Object {
      return false;
    }
  }
}

/// Whether the Screen Time shield exists on this platform (iOS only —
/// Android parity arrives post-V1, Doc 02 §2.2).
final focusShieldSupportedProvider = Provider<bool>(
  (ref) => Platform.isIOS,
);

/// The Focus Shield host injected into the controllers.
final focusShieldHostProvider = Provider<FocusShieldHost>(
  (ref) => const PigeonFocusShieldHost(),
);
