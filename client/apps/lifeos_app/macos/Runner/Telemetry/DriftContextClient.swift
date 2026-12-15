import Foundation

/// The context the macOS Drift Interceptor banner depends on (TASK-107).
struct DriftContextPayload: Equatable {
  let highlightTitle: String?
  let highlightIncomplete: Bool
  let antiVisionExcerpt: String?

  /// Parses `GET /api/v1/laser/drift-context`; nil when malformed.
  static func from(jsonData: Data) -> DriftContextPayload? {
    guard let object = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
      return nil
    }
    guard let incomplete = object["highlight_incomplete"] as? Bool else { return nil }
    return DriftContextPayload(
      highlightTitle: object["highlight_title"] as? String,
      highlightIncomplete: incomplete,
      antiVisionExcerpt: object["anti_vision_excerpt"] as? String
    )
  }

  /// Doc 01 §6B: the banner triggers only while today's Highlight is
  /// incomplete; absent context or a completed Highlight never shows it.
  static func allowsBanner(_ payload: DriftContextPayload?) -> Bool {
    payload?.highlightIncomplete == true
  }
}

/// Fetches `GET /api/v1/laser/drift-context` for the daemon's banner gate.
final class DriftContextClient: @unchecked Sendable {
  private let baseURL: URL
  private let session: URLSession

  init(
    baseURL: URL = BatchFlusher.defaultBaseURL(),
    sessionConfiguration: URLSessionConfiguration? = nil
  ) {
    self.baseURL = baseURL
    let config = sessionConfiguration ?? URLSessionConfiguration.default
    config.timeoutIntervalForRequest = 8
    self.session = URLSession(configuration: config)
  }

  /// Fetches today's Highlight + Anti-Vision excerpt with the given JWT.
  func fetchContext(token: String) async -> DriftContextPayload? {
    var request = URLRequest(
      url: baseURL.appendingPathComponent("api/v1/laser/drift-context")
    )
    request.httpMethod = "GET"
    request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    guard
      let (data, response) = try? await session.data(for: request),
      let http = response as? HTTPURLResponse,
      http.statusCode == 200
    else { return nil }
    return DriftContextPayload.from(jsonData: data)
  }
}
