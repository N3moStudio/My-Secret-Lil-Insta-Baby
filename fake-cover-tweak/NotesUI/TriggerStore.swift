import Foundation
import Security

// MARK: - Keychain (phrase) + local / App Group defaults (options)
// The secret phrase only ever lives in the Keychain. It is never written to
// UserDefaults. Trigger options are not secret; they go to the shared App
// Group container when the entitlement exists (group.com.n3mostudio.fakecover)
// and fall back to the app's own defaults on sideloaded builds without it.
enum TriggerStore {
    static let keychainService = "com.n3mostudio.fakecover.trigger"
    static let keychainAccount = "unlockPhrase"
    static let configKey = "triggerConfiguration"
    static let appGroup = "group.com.n3mostudio.fakecover"

    /// One defaults provider for the whole cover: the shared App Group when
    /// the entitlement exists, otherwise the app's own defaults.
    static var sharedDefaults: UserDefaults {
        if FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) != nil,
           let group = UserDefaults(suiteName: appGroup) {
            return group
        }
        return .standard
    }

    static func loadConfiguration() -> TriggerConfiguration {
        guard let data = sharedDefaults.data(forKey: configKey),
              let config = try? JSONDecoder().decode(TriggerConfiguration.self, from: data) else {
            return TriggerConfiguration()
        }
        return config
    }

    static func saveConfiguration(_ config: TriggerConfiguration) {
        guard let data = try? JSONEncoder().encode(config) else { return }
        sharedDefaults.set(data, forKey: configKey)
    }

    static func loadPhrase() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let phrase = String(data: data, encoding: .utf8) else { return "" }
        return phrase
    }

    static func savePhrase(_ phrase: String) {
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        _ = SecItemDelete(base as CFDictionary)
        guard !phrase.isEmpty, let data = phrase.data(using: .utf8) else { return }
        var add = base
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        _ = SecItemAdd(add as CFDictionary, nil)
    }
}

// MARK: - Folder names the owner created without writing a note yet
enum FolderStore {
    static let key = "FakeCover.extraFolders"

    static func load() -> [String] {
        TriggerStore.sharedDefaults.stringArray(forKey: key) ?? []
    }

    static func add(_ name: String) {
        var all = load()
        guard !all.contains(name) else { return }
        all.append(name)
        TriggerStore.sharedDefaults.set(all, forKey: key)
    }
}
