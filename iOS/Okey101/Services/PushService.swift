import UIKit
import UserNotifications

// MARK: - Deep link from a tapped notification

struct GameLink: Identifiable, Equatable {
    let gameId: Int
    let groupId: Int
    var id: Int { gameId }
}

final class NotificationRouter: ObservableObject {
    static let shared = NotificationRouter()
    @Published var game: GameLink?
}

// MARK: - AppDelegate (push callbacks)

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        PushService.shared.didReceiveDeviceToken(deviceToken)
    }

    func application(_ application: UIApplication,
                     didFailToRegisterForRemoteNotificationsWithError error: Error) {
#if DEBUG
        print("[Push] register failed: \(error)")
#endif
    }

    // Tapped notification -> open that game
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
#if DEBUG
        print("[Push] didReceive userInfo=\(info)")
#endif
        if let gameId = info["game_id"] as? Int, let groupId = info["group_id"] as? Int {
            DispatchQueue.main.async { NotificationRouter.shared.game = GameLink(gameId: gameId, groupId: groupId) }
        }
        completionHandler()
    }

    // Show the banner even while the app is open
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }
}

// MARK: - PushService

/// Asks for notification permission, registers with APNs and keeps the device token on the server
/// so other group members are notified when someone finishes a hand.
final class PushService {
    static let shared = PushService()
    private init() {}

    private let tokenKey = "okey101_push_token"
    private let enabledKey = "okey101_push_enabled"

    /// User switch in Profile (default on). When off this device is removed from the server.
    var isEnabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }

    /// Returns false when the system permission is denied so the UI can point to Settings.
    @MainActor
    func setEnabled(_ on: Bool) async -> Bool {
        UserDefaults.standard.set(on, forKey: enabledKey)
        if !on {
            unregisterFromServer()
            return true
        }
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        if settings.authorizationStatus == .denied { return false }
        start()
        return true
    }

#if DEBUG
    private let environment = "sandbox"
#else
    private let environment = "production"
#endif

    private var deviceToken: String? {
        get { UserDefaults.standard.string(forKey: tokenKey) }
        set { UserDefaults.standard.set(newValue, forKey: tokenKey) }
    }

    /// Call when the user is logged in (app launch or right after login).
    func start() {
        guard isEnabled else { return }
#if DEBUG
        if MockFlags.has("-UIMock") { return }   // no permission prompt while UI testing with the fake backend
#endif
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            DispatchQueue.main.async { UIApplication.shared.registerForRemoteNotifications() }
        }
        // Re-send the known token in case it was not delivered before
        Task { await sendTokenToServer() }
    }

    func didReceiveDeviceToken(_ data: Data) {
        deviceToken = data.map { String(format: "%02x", $0) }.joined()
        Task { await sendTokenToServer() }
    }

    private func sendTokenToServer() async {
        guard isEnabled, AuthService.shared.isLoggedIn, let token = deviceToken else { return }
        let _: MessageResponse? = try? await APIClient.shared.request(
            "push/register", method: "POST",
            body: ["token": token, "env": environment])
    }

    /// Stop notifications for this device (called on logout). Captures the auth token synchronously
    /// because the session is cleared right after.
    func unregisterFromServer() {
        guard let token = deviceToken, let auth = AuthService.shared.token,
              var comps = URLComponents(string: APIClient.shared.baseURL) else { return }
        comps.queryItems = [URLQueryItem(name: "r", value: "push/unregister")]
        guard let url = comps.url else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(auth)", forHTTPHeaderField: "Authorization")
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["token": token])
        URLSession.shared.dataTask(with: req).resume()
    }
}
