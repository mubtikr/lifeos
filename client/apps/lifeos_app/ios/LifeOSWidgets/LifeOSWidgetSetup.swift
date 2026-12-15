import Flutter

/// Registers the Pigeon widget/Live Activity host on the app's binary
/// messenger.
///
/// Called from `AppDelegate.didInitializeImplicitFlutterEngine`; keeping the
/// registration out of AppDelegate matches `HealthBridgeSetup` and the
/// project's thin-native-module rule (Doc 06 §3.4).
enum LifeOSWidgetSetup {
  static func register(messenger: FlutterBinaryMessenger) {
    let host = WidgetLiveActivityHost()
    WidgetLiveActivityServiceSetup.setUp(binaryMessenger: messenger, api: host)
  }
}
