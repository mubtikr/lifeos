import Foundation
import Security
import Testing
@testable import Runner

struct FinanceKeychainReaderTests {
  private func deleteItems(service: String, accounts: [String]) {
    for account in accounts {
      let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: service,
        kSecAttrAccount as String: account,
      ]
      SecItemDelete(query as CFDictionary)
    }
  }

  private func writeItem(service: String, account: String, value: String) -> OSStatus {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
      kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
      kSecValueData as String: Data(value.utf8),
    ]
    return SecItemAdd(query as CFDictionary, nil)
  }

  @Test func readsAuthContextFromKeychainItemsWrittenByFlutterSecureStorageConvention() throws {
    let service = "lifeos.tests.\(UUID().uuidString)"
    let accounts = [
      FinanceKeychainReader.accessTokenAccount,
      FinanceKeychainReader.deviceIdAccount,
    ]
    defer { deleteItems(service: service, accounts: accounts) }

    let tokenStatus = writeItem(
      service: service,
      account: FinanceKeychainReader.accessTokenAccount,
      value: "jwt-abc"
    )
    let deviceStatus = writeItem(
      service: service,
      account: FinanceKeychainReader.deviceIdAccount,
      value: "device-42"
    )
    #expect(tokenStatus == errSecSuccess)
    #expect(deviceStatus == errSecSuccess)

    let reader = FinanceKeychainReader(service: service)
    #expect(
      reader.readAuthContext()
        == FinanceAuthContext(accessToken: "jwt-abc", deviceId: "device-42")
    )
  }

  @Test func returnsNilWhenSignedOut() {
    let service = "lifeos.tests.\(UUID().uuidString)"
    let reader = FinanceKeychainReader(service: service)
    #expect(reader.readAuthContext() == nil)
  }

  @Test func defaultServiceMatchesFlutterSecureStorage() {
    #expect(FinanceKeychainReader().service == "flutter_secure_storage_service")
  }
}
