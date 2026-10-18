import Foundation
import Combine

/// Local-first moderation: user-side blocking + report submission.
/// Blocked user IDs are persisted in UserDefaults; reports are sent to support
/// via APIClient (best-effort) and a mailto fallback handled by the UI layer.
final class ModerationService: ObservableObject {
    static let shared = ModerationService()
    private init() { load() }

    private let blockedKey = "okey101_blocked_user_ids"

    @Published private(set) var blockedUserIds: Set<Int> = []

    func isBlocked(userId: Int) -> Bool {
        blockedUserIds.contains(userId)
    }

    func block(userId: Int) {
        blockedUserIds.insert(userId)
        save()
    }

    func unblock(userId: Int) {
        blockedUserIds.remove(userId)
        save()
    }

    private func load() {
        let arr = UserDefaults.standard.array(forKey: blockedKey) as? [Int] ?? []
        blockedUserIds = Set(arr)
    }

    private func save() {
        UserDefaults.standard.set(Array(blockedUserIds), forKey: blockedKey)
    }

    /// Best-effort report submission. Returns true if the API accepted it.
    func submitReport(targetUserId: Int?, targetName: String, category: String, details: String) async -> Bool {
        struct Resp: Decodable { let ok: Bool? }
        do {
            let _: Resp = try await APIClient.shared.request(
                "moderation/report",
                method: "POST",
                body: [
                    "target_user_id": targetUserId as Any,
                    "target_name": targetName,
                    "category": category,
                    "details": details
                ]
            )
            return true
        } catch {
            return false
        }
    }
}
