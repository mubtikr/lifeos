/// Seam over the Pigeon `BiometricHealthService` (Doc 07 §3.2-8, TASK-303B
/// plan D4).
///
/// The sparkline trends and the wearable status card talk to the native
/// HealthKit host through this interface so widget tests and goldens run on
/// every platform without a native plugin channel (same seam pattern as
/// `finance_capture_host.dart`, TASK-204A).
library;

import 'package:native_bridge/native_bridge.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'biometric_health_host.g.dart';

/// Native biometric capabilities consumed by the Health & Habits feature.
abstract interface class BiometricHealthHost {
  /// Requests HealthKit read authorization for the Module 3 metric set.
  Future<bool> requestPermissions();

  /// Returns normalised samples recorded at or after [sinceIso].
  ///
  /// Each map carries `clientEventId`, `recordedAtIso`, `metricType`,
  /// `value` (decimal string), `unit` and optional `source`.
  Future<List<Map<String, Object?>>> fetchRecentSamples(String sinceIso);
}

/// Pigeon-backed host implementation (iOS HealthBridge host, TASK-303B E9).
class PigeonBiometricHealthHost implements BiometricHealthHost {
  /// Creates the host wrapper.
  PigeonBiometricHealthHost([BiometricHealthService? service])
    : _service = service ?? BiometricHealthService();

  final BiometricHealthService _service;

  @override
  Future<bool> requestPermissions() => _service.requestPermissions();

  @override
  Future<List<Map<String, Object?>>> fetchRecentSamples(String sinceIso) =>
      _service.fetchRecentSamples(sinceIso);
}

/// The host seam provider.
@Riverpod(keepAlive: true)
BiometricHealthHost biometricHealthHost(Ref ref) => PigeonBiometricHealthHost();
