import Foundation
import Security

// MARK: - AuthService
final class AuthService: ObservableObject {
    static let shared = AuthService()
    private init() {
        // Restore session from Keychain/UserDefaults synchronously so the root
        // view doesn't flash OnboardingView before checkAuth runs.
        checkAuth()
#if DEBUG
        // UI testing with the fake backend (`-UIMock -UIMockLogin`): start signed in
        if !isLoggedIn, MockFlags.has("-UIMockLogin") {
            KeychainHelper.save(key: "okey101_token", value: "mock-token")
            UserDefaults.standard.set("1", forKey: "okey101_user_id")
            UserDefaults.standard.set("Ali", forKey: "okey101_nickname")
            checkAuth()
        }
#endif
    }

    @Published var isLoggedIn: Bool = false
    @Published var currentUser: User?

    private let tokenKey    = "okey101_token"
    private let userIdKey   = "okey101_user_id"
    private let nicknameKey = "okey101_nickname"

    // MARK: - Public Accessors
    /// In-memory copy so a momentarily unreadable Keychain (device locked, background launch) never drops the session.
    private var cachedToken: String?

    var token: String? {
        if let t = KeychainHelper.read(key: tokenKey), !t.isEmpty {
            cachedToken = t
            return t
        }
        return cachedToken
    }

    var userId: Int? {
        guard let s = UserDefaults.standard.string(forKey: userIdKey) else { return nil }
        return Int(s)
    }

    var nickname: String? {
        UserDefaults.standard.string(forKey: nicknameKey)
    }

    // MARK: - Auth Lifecycle
    func login(user: User, token: String) {
        cachedToken = token
        KeychainHelper.save(key: tokenKey, value: token)
        UserDefaults.standard.set(String(user.id), forKey: userIdKey)
        UserDefaults.standard.set(user.nickname, forKey: nicknameKey)
        currentUser   = user
        isLoggedIn    = true
        PushService.shared.start()
    }

    func logout() {
        PushService.shared.unregisterFromServer()
        cachedToken = nil
        KeychainHelper.delete(key: tokenKey)
        UserDefaults.standard.removeObject(forKey: userIdKey)
        UserDefaults.standard.removeObject(forKey: nicknameKey)
        currentUser = nil
        isLoggedIn  = false
    }

    func updateNickname(_ name: String) {
        UserDefaults.standard.set(name, forKey: nicknameKey)
        currentUser?.nickname = name
    }

    /// Restores the session. Once logged in this never signs the user out: only `logout()` (explicit
    /// logout or account deletion) does. A token that is temporarily unreadable does not count.
    func checkAuth() {
        if isLoggedIn { return }
        guard
            let nickname = nickname, !nickname.isEmpty,
            let userId   = userId
        else {
            isLoggedIn = false
            return
        }
        // A saved user id + nickname means the person logged in on this device. The token may be
        // momentarily unreadable (e.g. launched while locked), so do not require it here.
        currentUser = User(id: userId, nickname: nickname)
        isLoggedIn  = true
        if let token = token, !token.isEmpty {
            // Migrate items saved with the old (WhenUnlocked) accessibility
            KeychainHelper.save(key: tokenKey, value: token)
        }
    }
}

// MARK: - KeychainHelper
struct KeychainHelper {

    static func save(key: String, value: String) {
        guard let data = value.data(using: .utf8) else { return }
        let query: [String: Any] = [
            kSecClass       as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData   as String: data,
            // Readable after the first unlock so launches while the phone is locked don't lose the session
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        // Remove existing item first to avoid errSecDuplicateItem
        SecItemDelete(query as CFDictionary)
        let status = SecItemAdd(query as CFDictionary, nil)
        if status != errSecSuccess {
#if DEBUG
            print("[Keychain] Save failed for key '\(key)': \(status)")
#endif
        }
    }

    static func read(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass       as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData  as String: true,
            kSecMatchLimit  as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(key: String) {
        let query: [String: Any] = [
            kSecClass       as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
    }
}
