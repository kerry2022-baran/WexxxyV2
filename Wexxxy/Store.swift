import Foundation
import Security

struct Message: Codable {
    let role: String
    let text: String
}

struct Chat: Codable {
    var id = UUID().uuidString
    var title = "new chat"
    var messages: [Message] = []
    var updated = Date()
}

final class ChatStore {
    static let shared = ChatStore()
    private(set) var chats: [Chat] = []
    private let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("chats.json")

    private init() {
        guard let data = try? Data(contentsOf: url) else { return }
        if let saved = try? JSONDecoder().decode([Chat].self, from: data) {
            chats = saved
        } else {
            // Keep an unreadable file instead of overwriting it.
            try? FileManager.default.moveItem(at: url, to: url.appendingPathExtension("bak-\(UUID().uuidString)"))
        }
    }

    func chat(_ id: String) -> Chat? {
        return chats.first { $0.id == id }
    }

    func upsert(_ chat: Chat) {
        chats.removeAll { $0.id == chat.id }
        chats.append(chat)
        chats.sort { $0.updated > $1.updated }
        save()
    }

    func delete(_ id: String) {
        chats.removeAll { $0.id == id }
        save()
    }

    /// Matches titles and message text; returns a preview line for each hit.
    func search(_ query: String) -> [(chat: Chat, preview: String)] {
        return chats.compactMap { chat -> (chat: Chat, preview: String)? in
            let last = chat.messages.last?.text ?? ""
            if query.isEmpty { return (chat, last) }
            if let hit = chat.messages.first(where: { $0.text.localizedCaseInsensitiveContains(query) }),
               let range = hit.text.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) {
                let start = hit.text.index(range.lowerBound, offsetBy: -20, limitedBy: hit.text.startIndex) ?? hit.text.startIndex
                return (chat, String(hit.text[start...].prefix(80)))
            }
            return chat.title.localizedCaseInsensitiveContains(query) ? (chat, last) : nil
        }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(chats) else { return }
        try? data.write(to: url, options: .atomic)
    }
}

enum Settings {
    private static let defaults = UserDefaults.standard

    static var baseURL: String {
        get { return defaults.string(forKey: "baseURL") ?? "https://api.openai.com/v1" }
        set { defaults.set(newValue, forKey: "baseURL") }
    }
    static var model: String {
        get { return defaults.string(forKey: "model") ?? "" }
        set { defaults.set(newValue, forKey: "model") }
    }
    static var persona: String {
        get { return defaults.string(forKey: "persona") ?? "" }
        set { defaults.set(newValue, forKey: "persona") }
    }

    static func toggle(_ key: String) -> Bool { return defaults.bool(forKey: "toggle." + key) }
    static func setToggle(_ key: String, _ on: Bool) { defaults.set(on, forKey: "toggle." + key) }

    // The API key is a secret, so it lives in the Keychain.
    private static let keyQuery: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "wexxxy",
        kSecAttrAccount as String: "apiKey"
    ]

    static var apiKey: String {
        get {
            var query = keyQuery
            query[kSecReturnData as String] = true
            var result: AnyObject?
            guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
                  let data = result as? Data else { return "" }
            return String(data: data, encoding: .utf8) ?? ""
        }
        set {
            SecItemDelete(keyQuery as CFDictionary)
            guard !newValue.isEmpty else { return }
            var item = keyQuery
            item[kSecValueData as String] = Data(newValue.utf8)
            item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            SecItemAdd(item as CFDictionary, nil)
        }
    }
}
