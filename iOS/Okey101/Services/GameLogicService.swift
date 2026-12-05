import Foundation

// MARK: - GameTotals
struct GameTotals {
    var totalA: Int = 0
    var totalB: Int = 0
    var total1: Int = 0
    var total2: Int = 0
    var total3: Int = 0
    var total4: Int = 0

    /// Convenience: all solo totals indexed 1-4
    func total(for player: Int) -> Int {
        switch player {
        case 1:  return total1
        case 2:  return total2
        case 3:  return total3
        case 4:  return total4
        default: return 0
        }
    }
}

// MARK: - GameResult
enum GameResult {
    case teamWinner(String, String)  // ("A" or "B", team display name)
    case soloWinner(Int, String)     // (1-based playerIndex, playerName)
    case tie                         // equal best totals
}

// MARK: - GameLogicService
struct GameLogicService {

    // MARK: - Score Calculations

    /// Team hand net score: sum of two player raw points minus baraj and bitirdi penalties.
    /// Each baraj or bitirdi (team level) deducts 100 pts.
    static func teamHandScore(
        p1: Int, p2: Int,
        barajP1: Bool, barajP2: Bool,
        teamFinished: Bool
    ) -> Int {
        var score = p1 + p2
        if barajP1     { score -= 100 }
        if barajP2     { score -= 100 }
        if teamFinished { score -= 100 }
        return score
    }

    /// Score multiplier for a player in a team hand (mirrors mob_team_mult on the server).
    /// A "çift" player who did not finish doubles their own points;
    /// if an opponent went "çift" and finished, this player's points are doubled too.
    static func teamMultiplier(player: Int, double: [Bool], finished: [Bool]) -> Int {
        // arrays are indexed 0...3 for players 1...4
        let i = player - 1
        var mult = (double[i] && !finished[i]) ? 2 : 1
        let opponents = i < 2 ? [2, 3] : [0, 1]
        if opponents.contains(where: { double[$0] && finished[$0] }) { mult *= 2 }
        return mult
    }

    /// Solo hand net score for a single player.
    static func soloHandScore(raw: Int, baraj: Bool, finished: Bool) -> Int {
        var score = raw
        if baraj    { score -= 100 }
        if finished { score -= 100 }
        return score
    }

    // MARK: - Total Recomputation

    /// Recompute running totals from scratch from the full hand list.
    static func recomputeTotals(game: Game, hands: [Hand]) -> GameTotals {
        var totals = GameTotals()
        let sorted = hands.sorted { $0.handNo < $1.handNo }

        for hand in sorted {
            if game.mode == .team {
                totals.totalA += hand.teamAPoints
                totals.totalB += hand.teamBPoints
            } else {
                totals.total1 += soloHandScore(
                    raw: hand.p1Points, baraj: hand.barajP1 == 1, finished: hand.finishedP1 == 1)
                totals.total2 += soloHandScore(
                    raw: hand.p2Points, baraj: hand.barajP2 == 1, finished: hand.finishedP2 == 1)
                if game.playersCount >= 3 {
                    totals.total3 += soloHandScore(
                        raw: hand.p3Points, baraj: hand.barajP3 == 1, finished: hand.finishedP3 == 1)
                }
                if game.playersCount >= 4 {
                    totals.total4 += soloHandScore(
                        raw: hand.p4Points, baraj: hand.barajP4 == 1, finished: hand.finishedP4 == 1)
                }
            }
        }
        return totals
    }

    // MARK: - Dealer Rotation

    static func currentDealer(game: Game, handsCount: Int, seats: [Int]) -> Int {
        if game.isTeamMode {
            return nextDealerTeam(seatOrder: seats, handsCount: handsCount,
                                  dealerStart: game.dealerStart, clockwise: game.isClockwise)
        }
        return nextDealerSolo(playersCount: game.playersCount, handsCount: handsCount,
                              dealerStart: game.dealerStart, clockwise: game.isClockwise)
    }

    /// Dealer player index for the (handsCount+1)-th hand in team mode.
    /// Rotation is counter-clockwise around the seated table — i.e. backwards through `seatOrder`.
    static func nextDealerTeam(seatOrder: [Int], handsCount: Int, dealerStart: Int, clockwise: Bool = false) -> Int {
        guard !seatOrder.isEmpty else { return dealerStart }
        let n = seatOrder.count
        let startIdx = seatOrder.firstIndex(of: dealerStart) ?? 0
        let step = clockwise ? handsCount : -handsCount
        let idx = ((startIdx + step) % n + n) % n
        return seatOrder[idx]
    }

    /// Dealer player index for the (handsCount+1)-th hand in solo mode (counter-clockwise).
    static func nextDealerSolo(playersCount: Int, handsCount: Int, dealerStart: Int, clockwise: Bool = false) -> Int {
        guard playersCount > 0 else { return dealerStart }
        let n = playersCount
        let step = clockwise ? handsCount : -handsCount
        let idx = ((dealerStart - 1 + step) % n + n) % n
        return idx + 1
    }

    // MARK: - Winner Determination

    /// Determine the winner based on current totals (lowest score wins).
    static func determineWinner(game: Game, hands: [Hand]) -> GameResult {
        let totals = recomputeTotals(game: game, hands: hands)

        if game.mode == .team {
            if totals.totalA == totals.totalB {
                return .tie
            } else if totals.totalA < totals.totalB {
                return .teamWinner("A", game.teamAName)
            } else {
                return .teamWinner("B", game.teamBName)
            }
        } else {
            var scores: [(player: Int, score: Int)] = [
                (1, totals.total1),
                (2, totals.total2)
            ]
            if game.playersCount >= 3 { scores.append((3, totals.total3)) }
            if game.playersCount >= 4 { scores.append((4, totals.total4)) }

            guard let winner = scores.min(by: { $0.score < $1.score }) else {
                return .soloWinner(1, game.playerName(at: 1))
            }
            if scores.filter({ $0.score == winner.score }).count > 1 { return .tie }
            return .soloWinner(winner.player, game.playerName(at: winner.player))
        }
    }

    // MARK: - Game Completion

    static func isGameComplete(handsCount: Int, handLimit: Int) -> Bool {
        return handsCount >= handLimit
    }

    // MARK: - Score Difference

    /// Spread between leader and trailer (team mode: A vs B; solo: max minus min).
    static func scoreDifference(game: Game, hands: [Hand]) -> Int {
        let t = recomputeTotals(game: game, hands: hands)
        if game.mode == .team {
            return abs(t.totalA - t.totalB)
        } else {
            var scores = [t.total1, t.total2]
            if game.playersCount >= 3 { scores.append(t.total3) }
            if game.playersCount >= 4 { scores.append(t.total4) }
            guard let maxScore = scores.max(), let minScore = scores.min() else { return 0 }
            return maxScore - minScore
        }
    }

    // MARK: - Current Leader

    /// Returns the currently leading team or player identifier ("A", "B", or "1"..."4").
    static func currentLeader(game: Game, hands: [Hand]) -> String {
        let t = recomputeTotals(game: game, hands: hands)
        if game.mode == .team {
            return t.totalA <= t.totalB ? "A" : "B"
        } else {
            var scores: [(String, Int)] = [("1", t.total1), ("2", t.total2)]
            if game.playersCount >= 3 { scores.append(("3", t.total3)) }
            if game.playersCount >= 4 { scores.append(("4", t.total4)) }
            return scores.min(by: { $0.1 < $1.1 })?.0 ?? "1"
        }
    }

    // MARK: - Hand Display Helpers

    /// Human-readable summary of a hand for display in history rows.
    static func handSummary(hand: Hand, game: Game) -> String {
        if game.mode == .team {
            return "A: \(hand.teamAPoints) — B: \(hand.teamBPoints)"
        } else {
            let parts = (1...game.playersCount).map { "\(game.playerName(at: $0)): \(hand.points(for: $0))" }
            return parts.joined(separator: " · ")
        }
    }

    /// Returns the seat rotation for team mode: [dealerStart, partner, left, right].
    static func teamSeatOrder(dealerStart: Int) -> [Int] {
        // Standard Okey seating: 1-2 and 3-4 are partners;
        // dealer goes first, then opposite partner, then left, then right.
        switch dealerStart {
        case 1: return [1, 3, 2, 4]
        case 2: return [2, 4, 1, 3]
        case 3: return [3, 1, 4, 2]
        case 4: return [4, 2, 3, 1]
        default: return [1, 3, 2, 4]
        }
    }

    // MARK: - Durations

    /// Seconds each hand took: from the previous hand's save (hand 1: from game start) to its own save.
    /// Keyed by hand id. Hands without usable timestamps are left out.
    static func handDurations(game: Game, hands: [Hand]) -> [Int: Int] {
        var result: [Int: Int] = [:]
        var previous = game.startedTs
        for hand in hands.sorted(by: { $0.handNo < $1.handNo }) {
            guard let end = hand.createdTs else { continue }
            if let start = previous, end >= start { result[hand.id] = end - start }
            previous = end
        }
        return result
    }

    /// Gross game time: game start until the last hand was saved (completed) or until now (in progress).
    static func gameDuration(game: Game, hands: [Hand]) -> Int? {
        guard let start = game.startedTs else { return nil }
        let end: Int
        if game.isCompleted, let last = hands.compactMap(\.createdTs).max() {
            end = last
        } else if game.isCompleted {
            return nil
        } else {
            end = Int(Date().timeIntervalSince1970)
        }
        return end >= start ? end - start : nil
    }

    /// "1 sa 12 dk", "45 dk", "1 dk'dan az"
    static func formatDuration(_ seconds: Int) -> String {
        let minutes = seconds / 60
        if minutes < 1 { return "1 dk'dan az" }
        let h = minutes / 60, m = minutes % 60
        if h == 0 { return "\(m) dk" }
        return m == 0 ? "\(h) sa" : "\(h) sa \(m) dk"
    }
}
