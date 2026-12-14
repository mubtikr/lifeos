import FlutterMacOS

/// Registers the Pigeon `MacTelemetryService` host (TASK-106; mirrors the
/// iOS `HealthBridgeSetup` precedent).
enum MacTelemetrySetup {
  private static var host: MacTelemetryServiceHost?

  /// Hangs the telemetry host off the main engine's messenger.
  static func register(messenger: FlutterBinaryMessenger) {
    let host = MacTelemetryServiceHost()
    MacTelemetryServiceSetup.setUp(binaryMessenger: messenger, api: host)
    self.host = host
    // Unprivileged LaunchAgent semantics (TASK-106 D7): launch at login once.
    if !LoginService.isEnabled {
      try? LoginService.setEnabled(true)
    }
  }
}
