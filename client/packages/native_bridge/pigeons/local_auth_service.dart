// Pigeon contract: local biometric app-lock (Doc 07 §3.2-5).
//
// Dart-only bindings for now: the Swift host implementations (Local
// Authentication framework) land with the native tasks (TASK-005/TASK-106),
// which own the iOS/macOS targets and NSFaceIDUsageDescription.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(dartOut: 'lib/src/generated/local_auth_service.g.dart'),
)
/// Face ID / Touch ID availability and authentication (Doc 07 §3.2-5).
@HostApi()
abstract class LocalAuthService {
  /// Whether the device currently has an enrolled biometric.
  bool isBiometricAvailable();

  /// Prompts Face ID / Touch ID with the localized [reason].
  bool authenticateWithBiometrics(String reason);
}
