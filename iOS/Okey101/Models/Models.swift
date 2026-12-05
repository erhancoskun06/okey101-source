import Foundation

// MARK: - User
struct User: Codable {
    let id: Int
    var nickname: String
    var token: String?
}

// MARK: - AppGroup
enum GroupMode: String, Codable {
    case team   // Eşli, 4 oyuncu
    case solo3  // Tekli 3 kişi
    case solo4  // Tekli 4 kişi

    var gameMode: GameMode { self == .team ? .team : .solo }
    var defaultPlayersCount: Int {
        switch self { case .team: return 4; case .solo3: return 3; case .solo4: return 4 }
    }
}

struct AppGroup: Codable, Identifiable {
    let id: Int
    let name: String
    let inviteCode: String
    var memberCount: Int?
    var lastGameAt: String?
    var teamAName: String?
    var teamBName: String?
    var groupMode: GroupMode?
    var isOwner: Bool?

    enum CodingKeys: String, CodingKey {
        case id, name
        case groupMode    = "mode"
        case inviteCode   = "invite_code"
        case memberCount  = "member_count"
        case lastGameAt   = "last_game_at"
        case teamAName    = "team_a_name"
        case teamBName    = "team_b_name"
        case isOwner      = "is_owner"
    }
}

// MARK: - GroupMember
struct GroupMember: Codable, Identifiable {
    let id: Int         // user_id (negative for legacy/guest players)
    let nickname: String
    let joinedAt: String
    let isOwner: Bool
    let isLegacy: Bool
    let isGuest: Bool   // explicitly added guest (has no account)

    enum CodingKeys: String, CodingKey {
        case id, nickname
        case joinedAt = "joined_at"
        case isOwner  = "is_owner"
        case isLegacy = "is_legacy"
        case isGuest  = "is_guest"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // Accept either `id` or `user_id` from server
        if let v = try? c.decode(Int.self, forKey: .id) {
            self.id = v
        } else {
            let dyn = try decoder.container(keyedBy: DynamicKey.self)
            self.id = (try? dyn.decode(Int.self, forKey: DynamicKey(stringValue: "user_id")!)) ?? 0
        }
        self.nickname = (try? c.decode(String.self, forKey: .nickname)) ?? ""
        self.joinedAt = (try? c.decode(String.self, forKey: .joinedAt)) ?? ""
        self.isOwner  = (try? c.decode(Bool.self, forKey: .isOwner)) ?? false
        self.isLegacy = (try? c.decode(Bool.self, forKey: .isLegacy)) ?? false
        self.isGuest  = (try? c.decode(Bool.self, forKey: .isGuest)) ?? false
    }
}

private struct DynamicKey: CodingKey {
    var stringValue: String
    init?(stringValue: String) { self.stringValue = stringValue }
    var intValue: Int? { nil }
    init?(intValue: Int) { return nil }
}

// MARK: - GameMode
enum GameMode: String, Codable {
    case team, solo
}

// MARK: - GameStatus
enum GameStatus: String, Codable {
    case open, completed
}

// MARK: - Game
struct Game: Codable, Identifiable {
    let id: Int
    var createdAt: String
    var mode: GameMode
    var playersCount: Int
    var teamAName: String
    var teamBName: String
    var p1: String
    var p2: String
    var p3: String
    var p4: String
    var handLimit: Int
    var dealerStart: Int
    var dealerDir: String?   // "cw" (saat yönü) / "ccw" (ters); nil on older games = ccw
    var status: GameStatus
    var totalA: Int
    var totalB: Int
    var total1: Int
    var total2: Int
    var total3: Int
    var total4: Int
    var winner: String?
    var winnerPlayer: Int?
    var groupId: Int?
    var seatOrderCSV: String?
    var startedTs: Int?   // epoch seconds the game was created (server-computed)
    var photoTs: Int?     // set when a winners' photo exists on the server (file mtime)

    enum CodingKeys: String, CodingKey {
        case id, mode, status, winner
        case createdAt    = "created_at"
        case playersCount = "players_count"
        case teamAName    = "teamA_name"
        case teamBName    = "teamB_name"
        case p1, p2, p3, p4
        case handLimit    = "hand_limit"
        case dealerStart  = "dealer_start"
        case dealerDir    = "dealer_dir"
        case totalA, totalB
        case total1, total2, total3, total4
        case winnerPlayer = "winner_player"
        case groupId      = "group_id"
        case seatOrderCSV = "seat_order"
        case startedTs    = "started_ts"
        case photoTs      = "photo_ts"
    }

    // Computed helpers
    var isClockwise: Bool     { dealerDir == "cw" }
    var isCompleted: Bool     { status == .completed }
    var isTeamMode: Bool      { mode == .team }
    var activePlayerCount: Int { mode == .team ? 4 : playersCount }

    func playerName(at index: Int) -> String {
        switch index {
        case 1: return p1.isEmpty ? "Oyuncu 1" : p1
        case 2: return p2.isEmpty ? "Oyuncu 2" : p2
        case 3: return p3.isEmpty ? "Oyuncu 3" : p3
        case 4: return p4.isEmpty ? "Oyuncu 4" : p4
        default: return "Oyuncu \(index)"
        }
    }

    func totalScore(for player: Int) -> Int {
        switch player {
        case 1:  return total1
        case 2:  return total2
        case 3:  return total3
        case 4:  return total4
        default: return 0
        }
    }

    // Used in GroupDetailView game list rows
    var handsPlayedLabel: String { "" } // resolved via hands array in detail view
}

// GameTeam uses synthesized Codable — extra JSON fields like created_at are ignored automatically.

// MARK: - Hand
struct Hand: Codable, Identifiable {
    let id: Int
    let gameId: Int
    let handNo: Int

    var p1Points: Int
    var p2Points: Int
    var p3Points: Int
    var p4Points: Int

    var barajP1: Int
    var barajP2: Int
    var barajP3: Int
    var barajP4: Int

    var finishedP1: Int
    var finishedP2: Int
    var finishedP3: Int
    var finishedP4: Int

    var doubleP1: Int?
    var doubleP2: Int?
    var doubleP3: Int?
    var doubleP4: Int?

    var teamAFinished: Int
    var teamBFinished: Int
    var teamAPoints: Int
    var teamBPoints: Int

    var enteredBy: Int?
    var enteredByName: String?
    var createdAt: String
    var createdTs: Int?   // epoch seconds the hand was saved (server-computed)

    enum CodingKeys: String, CodingKey {
        case id
        case gameId           = "game_id"
        case handNo           = "hand_no"
        case p1Points         = "p1_points"
        case p2Points         = "p2_points"
        case p3Points         = "p3_points"
        case p4Points         = "p4_points"
        case barajP1          = "baraj_p1"
        case barajP2          = "baraj_p2"
        case barajP3          = "baraj_p3"
        case barajP4          = "baraj_p4"
        case finishedP1       = "finished_p1"
        case finishedP2       = "finished_p2"
        case finishedP3       = "finished_p3"
        case finishedP4       = "finished_p4"
        case doubleP1         = "double_p1"
        case doubleP2         = "double_p2"
        case doubleP3         = "double_p3"
        case doubleP4         = "double_p4"
        case teamAFinished    = "teamA_finished"
        case teamBFinished    = "teamB_finished"
        case teamAPoints      = "teamA_points"
        case teamBPoints      = "teamB_points"
        case enteredBy        = "entered_by"
        case enteredByName    = "entered_by_name"
        case createdAt        = "created_at"
        case createdTs        = "created_ts"
    }

    func points(for player: Int) -> Int {
        switch player {
        case 1:  return p1Points
        case 2:  return p2Points
        case 3:  return p3Points
        case 4:  return p4Points
        default: return 0
        }
    }

    func baraj(for player: Int) -> Bool {
        switch player {
        case 1:  return barajP1 == 1
        case 2:  return barajP2 == 1
        case 3:  return barajP3 == 1
        case 4:  return barajP4 == 1
        default: return false
        }
    }

    func isDouble(for player: Int) -> Bool {
        switch player {
        case 1:  return doubleP1 == 1
        case 2:  return doubleP2 == 1
        case 3:  return doubleP3 == 1
        case 4:  return doubleP4 == 1
        default: return false
        }
    }

    func finished(for player: Int) -> Bool {
        switch player {
        case 1:  return finishedP1 == 1
        case 2:  return finishedP2 == 1
        case 3:  return finishedP3 == 1
        case 4:  return finishedP4 == 1
        default: return false
        }
    }
}

// MARK: - GameTeam
struct GameTeam: Codable, Identifiable {
    let id: Int
    let name: String
    let p1: String
    let p2: String
}

// MARK: - Rule
struct Rule: Codable, Identifiable {
    let id: Int
    let text: String
    let sortOrder: Int

    enum CodingKeys: String, CodingKey {
        case id, text
        case sortOrder = "sort_order"
    }
}

// MARK: - TeamPairStat
struct TeamPairStat: Codable, Identifiable {
    var id: String { "\(p1)|\(p2)" }
    let p1: String
    let p2: String
    let games: Int
    let wins: Int
    let winRate: Double
    let lastName: String?

    enum CodingKeys: String, CodingKey {
        case p1, p2, games, wins
        case winRate  = "win_rate"
        case lastName = "last_name"
    }
}

// MARK: - PlayerStat
struct PlayerStat: Codable, Identifiable {
    var id: String { name }
    let name: String
    let gamesTotal: Int
    let gamesCompleted: Int
    let wins: Int
    let winRate: Double
    let handsTotal: Int
    let netPoints: Int
    let avgHandNet: Double
    let barajCount: Int
    let finishedCount: Int
    let teamFinishedHands: Int

    enum CodingKeys: String, CodingKey {
        case name
        case gamesTotal        = "games_total"
        case gamesCompleted    = "games_completed"
        case wins
        case winRate           = "win_rate"
        case handsTotal        = "hands_total"
        case netPoints         = "net_points"
        case avgHandNet        = "avg_hand_net"
        case barajCount        = "baraj_count"
        case finishedCount     = "finished_count"
        case teamFinishedHands = "team_finished_hands"
    }
}

// MARK: - Generic API Wrappers
struct ListResponse<T: Decodable>: Decodable {
    let ok: Bool?
    let data: [T]?
    let error: String?
    let message: String?
}

struct SingleResponse<T: Decodable>: Decodable {
    let ok: Bool?
    let data: T?
    let error: String?
    let message: String?
}

struct MessageResponse: Decodable {
    let ok: Bool?
    let message: String?
    let error: String?
}

struct AuthResponse: Decodable {
    let ok: Bool?
    let token: String?
    let user: User?
    let error: String?
    let message: String?
}

struct GameDetailResponse: Decodable {
    let ok: Bool?
    let game: Game?
    let hands: [Hand]?
    let error: String?
}
