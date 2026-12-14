// Pigeon contract: HealthKit / Health Connect biometric bridge
// (Doc 07 §3.2-8, Doc 03 §3.2-1/3).
//
// Dart-only bindings: the Swift host (HKObserverQuery + background delivery)
// lives in client/apps/lifeos_app/ios/HealthBridge/, matching the
// LocalAuthService precedent. Android Google Health Connect will implement the
// same host API when the Android app launches.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/generated/biometric_health_service.g.dart',
    swiftOut: '../../apps/lifeos_app/ios/HealthBridge/Generated/BiometricHealthService.g.swift',
  ),
)
/// Native biometric bridge (Doc 07 §3.2-8).
@HostApi()
abstract class BiometricHealthService {
  /// Requests HealthKit read authorization for the Module 3 metric set.
  @async
  bool requestPermissions();

  /// Returns normalised samples recorded at or after [sinceIso].
  ///
  /// Each map carries `clientEventId`, `recordedAtIso`, `metricType`,
  /// `value` (decimal string), `unit` and optional `source`.
  @async
  List<Map<String, Object?>> fetchRecentSamples(String sinceIso);

  /// Registers the HKObserverQuery and enables background delivery.
  @async
  bool enableBackgroundObserver();
}
