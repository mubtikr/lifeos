import Flutter

/// Registers the Pigeon Focus Shield host on the app's binary messenger.
///
/// Called from `AppDelegate.didInitializeImplicitFlutterEngine`; keeping the
/// registration out of AppDelegate matches `HealthBridgeSetup` and
/// `LifeOSWidgetSetup` (Doc 06 §3.4 thin native modules).
enum FocusShieldSetup {
  static func register(messenger: FlutterBinaryMessenger) {
    let host = FocusShieldServiceHost()
    FocusShieldServiceSetup.setUp(binaryMessenger: messenger, api: host)
  }
}
