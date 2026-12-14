import Flutter

/// Registers the Pigeon biometric host on the app's binary messenger.
///
/// Called from `AppDelegate.didInitializeImplicitFlutterEngine`; keeping the
/// registration out of AppDelegate matches the project's thin-native-module
/// rule (Doc 06 §3.4).
enum HealthBridgeSetup {
  static func register(messenger: FlutterBinaryMessenger) {
    let host = BiometricHealthServiceHost()
    BiometricHealthServiceSetup.setUp(binaryMessenger: messenger, api: host)
  }
}
