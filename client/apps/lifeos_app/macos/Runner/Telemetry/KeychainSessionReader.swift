import Foundation
import Security

/// Reads the session credentials Dart stores through `flutter_secure_storage`
/// (Data Protection Keychain generic-password items, service
/// `flutter_secure_storage_service`, keyed by account, first-unlock access).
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

  private static let service = "flutter_secure_storage_service"

  /// Signed builds carry the `keychain-access-groups` entitlement and store
  /// items in the Data Protection Keychain (TASK-012). Ad-hoc/unsigned builds
  /// have the restricted entitlement stripped and fall back to the legacy
  /// login Keychain, so probe once with a throwaway item to pick the query.
  private static let usesDataProtectionKeychain: Bool = {
    let probe: [CFString: Any] = [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: service,
      kSecAttrAccount: "lifeos.keychain_probe",
      kSecUseDataProtectionKeychain: true,
      kSecValueData: Data("1".utf8),
    ]
    let status = SecItemAdd(probe as CFDictionary, nil)
    if status == errSecSuccess || status == errSecDuplicateItem {
      var delete = probe
      delete.removeValue(forKey: kSecValueData)
      SecItemDelete(delete as CFDictionary)
      return true
    }
    return false
  }()

  private static func value(for account: String) -> String? {
    var query: [CFString: Any] = [
      kSecClass: kSecClassGenericPassword,
      kSecAttrAccount: account,
      kSecReturnData: true,
      kSecMatchLimit: kSecMatchLimitOne,
    ]
    if usesDataProtectionKeychain {
      query[kSecAttrService] = service
      query[kSecUseDataProtectionKeychain] = true
    }
    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    guard status == errSecSuccess, let data = item as? Data else { return nil }
    return String(data: data, encoding: .utf8)
  }
}
