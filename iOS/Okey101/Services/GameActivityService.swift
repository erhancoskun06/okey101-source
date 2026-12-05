import ActivityKit
import Foundation

@available(iOS 16.2, *)
@MainActor
final class GameActivityService: ObservableObject {
    static let shared = GameActivityService()

    @Published private(set) var gameID: Int?
    private var tokenTask: Task<Void, Never>?
    private var stateTask: Task<Void, Never>?
    private var observedID: String?

    var isEnabled: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }

    func restore() {
        guard let activity = Activity<GameActivityAttributes>.activities.first(where: {
            $0.activityState == .active || $0.activityState == .stale
        }) else { return }
        observe(activity)
    }

    func start(game: Game, groupID: Int, hands: [Hand], seats: [Int]) async throws {
        await stop()
        let attributes = GameActivityAttributes(gameID: game.id, groupID: groupID, isTeam: game.isTeamMode)
        let content = makeContent(game: game, hands: hands, seats: seats)
#if targetEnvironment(simulator)
        let pushType: PushType? = nil
#else
        let pushType: PushType? = .token
#endif
        let activity = try Activity.request(attributes: attributes, content: content, pushType: pushType)
        observe(activity)
    }

    func refresh(game: Game, hands: [Hand], seats: [Int]) async {
        guard let activity = Activity<GameActivityAttributes>.activities.first(where: {
            $0.attributes.gameID == game.id
        }) else { return }
        let content = makeContent(game: game, hands: hands, seats: seats)
        if game.isCompleted {
            await activity.end(content, dismissalPolicy: .after(.now.addingTimeInterval(600)))
            clearObservation(for: activity.id)
        } else if activity.content.state != content.state || activity.activityState == .stale {
            await activity.update(content)
        }
    }

    func stop(gameID: Int? = nil) async {
        let activities = Activity<GameActivityAttributes>.activities.filter {
            gameID == nil || $0.attributes.gameID == gameID
        }
        for activity in activities {
            let token = activity.pushToken
            clearObservation(for: activity.id)
            await activity.end(nil, dismissalPolicy: .immediate)
            if let token {
                let _: MessageResponse? = try? await APIClient.shared.request(
                    "live-activity/unregister", body: ["token": token.hexString]
                )
            }
        }
    }

    private func makeContent(game: Game, hands: [Hand], seats: [Int]) -> ActivityContent<GameActivityAttributes.ContentState> {
        let state = GameActivityAttributes.ContentState(
            players: (1...game.activePlayerCount).map { String(game.playerName(at: $0).prefix(80)) },
            seats: Array(seats.prefix(game.activePlayerCount)),
            dealer: game.isCompleted ? 0 : GameLogicService.currentDealer(game: game, handsCount: hands.count, seats: seats),
            difference: GameLogicService.scoreDifference(game: game, hands: hands),
            remainingHands: max(0, game.handLimit - hands.count),
            completed: game.isCompleted
        )
        return ActivityContent(state: state, staleDate: .now.addingTimeInterval(3600))
    }

    private func observe(_ activity: Activity<GameActivityAttributes>) {
        guard observedID != activity.id else { return }
        tokenTask?.cancel()
        stateTask?.cancel()
        observedID = activity.id
        gameID = activity.attributes.gameID
        tokenTask = Task {
            if let token = activity.pushToken {
                await register(token, for: activity)
            }
            for await token in activity.pushTokenUpdates {
                await register(token, for: activity)
            }
        }
        stateTask = Task {
            for await state in activity.activityStateUpdates {
                if state == .ended || state == .dismissed {
                    clearObservation(for: activity.id)
                    break
                }
            }
        }
    }

    private func register(_ token: Data, for activity: Activity<GameActivityAttributes>) async {
#if DEBUG
        let environment = "sandbox"
#else
        let environment = "production"
#endif
        while !Task.isCancelled && AuthService.shared.isLoggedIn {
            do {
                let _: MessageResponse = try await APIClient.shared.request("live-activity/register", body: [
                    "activity_id": activity.id,
                    "game_id": activity.attributes.gameID,
                    "token": token.hexString,
                    "env": environment,
                    "seats": activity.content.state.seats
                ])
                return
            } catch APIError.notFound {
                await activity.end(nil, dismissalPolicy: .immediate)
                clearObservation(for: activity.id)
                return
            } catch APIError.forbidden {
                await activity.end(nil, dismissalPolicy: .immediate)
                clearObservation(for: activity.id)
                return
            } catch {
                try? await Task.sleep(nanoseconds: 10_000_000_000)
            }
        }
    }

    private func clearObservation(for activityID: String) {
        guard observedID == activityID else { return }
        observedID = nil
        gameID = nil
        tokenTask?.cancel()
        stateTask?.cancel()
    }
}

private extension Data {
    var hexString: String { map { String(format: "%02x", $0) }.joined() }
}
