import Foundation
import Combine

// MARK: - SinceResponse
struct SinceResponse: Decodable {
    let ok: Bool?
    let changed: Bool
    let game: Game?
    let hands: [Hand]?
}

// MARK: - SyncService
final class SyncService: ObservableObject {
    static let shared = SyncService()
    private init() {}

    // MARK: - State
    @Published private(set) var isPolling: Bool = false

    private var timer: Timer?
    private var gameId: Int?
    private var lastSince: String = ""
    private var pollInterval: TimeInterval = 5.0
    private var consecutiveErrors: Int = 0
    private let maxConsecutiveErrors = 5

    // MARK: - Callbacks
    /// Called on MainActor when the server reports changes.
    var onUpdate: ((Game, [Hand]) -> Void)?
    /// Called on MainActor when the game is marked as completed by server.
    var onGameCompleted: (() -> Void)?
    /// Called on MainActor when polling encounters an error.
    var onError: ((Error) -> Void)?

    // MARK: - Control

    func startPolling(gameId: Int, interval: TimeInterval = 5.0) {
        guard self.gameId != gameId || !isPolling else { return }
        stopPolling()

        self.gameId       = gameId
        self.pollInterval = interval
        self.lastSince    = ISO8601DateFormatter().string(from: Date())
        self.consecutiveErrors = 0
        isPolling = true

        scheduleTimer()
    }

    func stopPolling() {
        timer?.invalidate()
        timer    = nil
        gameId   = nil
        isPolling = false
        consecutiveErrors = 0
    }

    func forceRefresh() {
        guard let gameId else { return }
        Task { await poll(gameId: gameId) }
    }

    // MARK: - Internal

    private func scheduleTimer() {
        timer = Timer.scheduledTimer(
            withTimeInterval: pollInterval,
            repeats: true
        ) { [weak self] _ in
            guard let self, let gid = self.gameId else { return }
            Task { await self.poll(gameId: gid) }
        }
        RunLoop.main.add(timer!, forMode: .common)
    }

    private func poll(gameId: Int) async {
        do {
            let since = lastSince
            let response: SinceResponse = try await APIClient.shared.get(
                "games/since",
                params: [
                    "game_id": String(gameId),
                    "since":   since
                ]
            )

            // Advance the cursor only on success
            lastSince = ISO8601DateFormatter().string(from: Date())
            consecutiveErrors = 0

            guard response.changed else { return }

            await MainActor.run {
                if let game = response.game, let hands = response.hands {
                    self.onUpdate?(game, hands)
                    if game.isCompleted {
                        self.onGameCompleted?()
                    }
                }
            }

        } catch {
            consecutiveErrors += 1
            await MainActor.run { self.onError?(error) }

            // Back off after repeated failures to save battery
            if consecutiveErrors >= maxConsecutiveErrors {
                stopPolling()
#if DEBUG
                print("[SyncService] Stopped polling after \(maxConsecutiveErrors) consecutive errors.")
#endif
            }
        }
    }
}
