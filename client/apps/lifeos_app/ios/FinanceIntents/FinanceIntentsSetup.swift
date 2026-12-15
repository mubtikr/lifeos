import Flutter

/// Registers the Pigeon finance-capture host on the app's binary messenger.
///
/// Called from `AppDelegate.didInitializeImplicitFlutterEngine`; keeping the
/// registration out of AppDelegate matches the project's thin-native-module
/// rule (Doc 06 §3.4).
enum FinanceIntentsSetup {
  static func register(messenger: FlutterBinaryMessenger) {
    let host = FinanceCaptureServiceHost()
    FinanceCaptureServiceSetup.setUp(binaryMessenger: messenger, api: host)
  }
}
