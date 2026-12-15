import Foundation
import Security

/// The auth context the capture intents need to call the Rust API
/// (Doc 06 §2.4-7, Doc 07 §3.1-3).
struct FinanceAuthContext: Equatable, Sendable {
  var accessToken: String
  var deviceId: String
}

protocol FinanceKeychainReading: Sendable {
  func readAuthContext() -> FinanceAuthContext?
}

/// Reads the JWT access token and device id from the Keychain items written
/// by `flutter_secure_storage` in `lib/core/auth/auth_session.dart`
/// (service `flutter_secure_storage_service`, generic-password items keyed by
/// the Dart storage key, accessibility AfterFirstUnlock).
struct FinanceKeychainReader: FinanceKeychainReading {
  static let defaultService = "flutter_secure_storage_service"
  static let accessTokenAccount = "lifeos.access_token"
  static let deviceIdAccount = "lifeos.device_id"

  var service: String = FinanceKeychainReader.defaultService

  func read(account: String) -> String? {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
      kSecReturnData as String: true,
      kSecMatchLimit as String: kSecMatchLimitOne,
    ]
    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    guard status == errSecSuccess, let data = item as? Data else { return nil }
    return String(data: data, encoding: .utf8)
  }

  func readAuthContext() -> FinanceAuthContext? {
    guard
      let token = read(account: Self.accessTokenAccount), !token.isEmpty,
      let deviceId = read(account: Self.deviceIdAccount), !deviceId.isEmpty
    else {
      return nil
    }
    return FinanceAuthContext(accessToken: token, deviceId: deviceId)
  }
}
