import ActivityKit
import Foundation

@available(iOS 16.2, *)
struct GameActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var players: [String]
        var seats: [Int]
        var dealer: Int
        var difference: Int
        var remainingHands: Int
        var completed: Bool
    }

    var gameID: Int
    var groupID: Int
    var isTeam: Bool

    var gameURL: URL? {
        URL(string: "okey101://game/\(groupID)/\(gameID)")
    }
}
