import Foundation
import Security

/// Reads the session credentials Dart stores through `flutter_secure_storage`
/// (Keychain generic-password items keyed by account, first-unlock access).
///
/// This lets the native daemon authenticate its batch flush from app launch
/// without waiting for the popover engine to be created (TASK-106 AC1).
enum KeychainSessionReader {
  /// Access token stored under `lifeos.access_token`.
  static var accessToken: String? {
    value(for: "lifeos.access_token")
  }

  /// Stable device identity stored under `lifeos.device_id`.
  static var deviceId: String? {
    value(for: "lifeos.device_id")
  }

  private static func value(for account: String) -> String? {
    let query: [CFString: Any] = [
      kSecClass: kSecClassGenericPassword,
      kSecAttrAccount: account,
      kSecReturnData: true,
      kSecMatchLimit: kSecMatchLimitOne,
    ]
    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    guard status == errSecSuccess, let data = item as? Data else { return nil }
    return String(data: data, encoding: .utf8)
  }
}
