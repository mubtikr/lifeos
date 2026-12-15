import Flutter

/// Registers the Pigeon EventKit calendar host on the app's binary messenger.
///
/// Called from `AppDelegate.didInitializeImplicitFlutterEngine`; keeping the
/// registration out of AppDelegate matches the project's thin-native-module
/// rule (Doc 06 §3.4).
enum CalendarBridgeSetup {
  static func register(messenger: FlutterBinaryMessenger) {
    let host = CalendarWriteServiceHost()
    CalendarWriteServiceSetup.setUp(binaryMessenger: messenger, api: host)
  }
}
