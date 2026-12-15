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

  /// Called at app launch: registers the interactive review category + action
  /// handler and requests notification authorization so a Personal Automation
  /// capture presents the 1-tap Confirm/Edit notification even before the Dart
  /// layer calls `registerAppIntents()`.
  static func bootstrap(notifier: any FinanceReviewNotifying = FinanceReviewNotifier.shared) {
    notifier.registerReviewCategory()
    Task {
      _ = await notifier.requestAuthorization()
    }
  }
}
