import Foundation

/// Dependency container for the capture intents and the Pigeon host
/// (TASK-204A). Tests replace `current` with isolated fakes; production uses
/// the App Group SQLite queue, the Keychain reader and the URLSession transport.
struct FinanceCaptureRuntime: @unchecked Sendable {
  let queue: FinanceCaptureQueue
  let transport: any FinanceCaptureTransport
  let keychain: any FinanceKeychainReading
  let notifier: any FinanceReviewNotifying
  let baseUrl: URL
  let templatesBundle: Bundle

  var coordinator: FinanceCaptureCoordinator {
    FinanceCaptureCoordinator(
      queue: queue,
      transport: transport,
      keychain: keychain,
      notifier: notifier,
      baseUrl: baseUrl
    )
  }

  static var defaultBaseUrl: URL {
    URL(string: "http://localhost:8080") ?? URL(fileURLWithPath: "/")
  }

  /// Shared App Group defaults key a Dart bootstrap (TASK-204B) writes the
  /// resolved `--dart-define=LIFEOS_API_BASE_URL` origin into so native
  /// AppIntents target the exact same API origin as the Flutter client.
  static let appGroupBaseUrlKey = "lifeos.api.baseUrl"
  /// Build-time Info.plist key (`LIFEOS_API_BASE_URL` xcconfig variable).
  static let infoPlistBaseUrlKey = "LifeOSApiBaseUrl"

  /// Mutable so Swift tests can inject an isolated runtime.
  static var current: FinanceCaptureRuntime = makeDefault()

  /// Resolves the API base URL, highest priority first: App Group override
  /// written by Dart, build-time Info.plist value, process environment (Xcode
  /// scheme / simulator dev), then the local development default. Unresolved
  /// xcconfig placeholders like `$(LIFEOS_API_BASE_URL)` are ignored.
  static func resolvedBaseUrl(
    environment: [String: String] = ProcessInfo.processInfo.environment,
    appGroupDefaults: UserDefaults? = UserDefaults(suiteName: FinanceCaptureQueue.groupIdentifier),
    bundle: Bundle = .main
  ) -> URL {
    let candidates: [String?] = [
      appGroupDefaults?.string(forKey: appGroupBaseUrlKey),
      bundle.object(forInfoDictionaryKey: infoPlistBaseUrlKey) as? String,
      environment["LIFEOS_API_BASE_URL"],
    ]
    for candidate in candidates {
      guard let raw = candidate?.trimmingCharacters(in: .whitespacesAndNewlines),
        !raw.isEmpty, !raw.hasPrefix("$("),
        let url = URL(string: raw),
        let scheme = url.scheme?.lowercased(),
        scheme == "http" || scheme == "https"
      else {
        continue
      }
      return url
    }
    return defaultBaseUrl
  }

  static func makeDefault() -> FinanceCaptureRuntime {
    let queue = FinanceCaptureQueue.bestEffortDefault()
    return FinanceCaptureRuntime(
      queue: queue,
      transport: URLSessionFinanceCaptureTransport(),
      keychain: FinanceKeychainReader(),
      notifier: FinanceReviewNotifier.shared,
      baseUrl: resolvedBaseUrl(),
      templatesBundle: .main
    )
  }
}
