#if DEBUG
import UIKit

/// Launch flags (`-UIMock`, `-UIMockLogin`, ...) are remembered so a cold start from a notification tap behaves the same.
enum MockFlags {
    static func has(_ flag: String) -> Bool {
        let key = "mockflag_" + flag
        if ProcessInfo.processInfo.arguments.contains(flag) {
            UserDefaults.standard.set(true, forKey: key)
            return true
        }
        return UserDefaults.standard.bool(forKey: key)
    }
    /// `-UIMockReset` clears remembered flags
    static func resetIfRequested() {
        if ProcessInfo.processInfo.arguments.contains("-UIMockReset") {
            for f in ["-UIMock", "-UIMockLogin", "-UIMockSeed", "-UIMockDone", "-UIMockHands", "-UIMockNoPhoto"] {
                UserDefaults.standard.removeObject(forKey: "mockflag_" + f)
            }
        }
    }
}

// DEBUG-only fake backend used for UI testing in the simulator (launch argument `-UIMock`).
// It is compiled out of Release builds.

final class MockURLProtocol: URLProtocol {
    static var enabled: Bool { MockFlags.resetIfRequested(); return MockFlags.has("-UIMock") }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let (status, data, type) = MockServer.shared.handle(request)
        let resp = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: "HTTP/1.1",
                                   headerFields: ["Content-Type": type])!
        client?.urlProtocol(self, didReceive: resp, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

final class MockServer {
    static let shared = MockServer()

    private var games: [[String: Any]] = []
    private var hands: [Int: [[String: Any]]] = [:]   // game id -> hands
    private var nextGameId = 500
    private var nextHandId = 9000
    private var photoGames: Set<Int> = []
    private let now = Int(Date().timeIntervalSince1970)

    private let members = ["Ali", "Hasan", "Ahmet", "Hüseyin"]

    init() {
        // `-UIMockSeed`: start with one open team game (Ali & Ahmet vs Hasan & Hüseyin)
        if MockFlags.has("-UIMockSeed") {
            _ = createGame(["mode": "team", "teamA_name": "Dene1", "teamB_name": "Dene2",
                            "p1": "Ali", "p2": "Ahmet", "p3": "Hasan", "p4": "Hüseyin",
                            "dealer_start": 1, "dealer_dir": "cw"])
            // `-UIMockHands`: one hand already played (game stays open)
            if MockFlags.has("-UIMockHands") {
                _ = saveHand(["game_id": nextGameId, "hand_no": 1, "finished_p1": 1, "p2_points": 35, "p3_points": 60, "p4_points": 30, "baraj_p3": 1], update: false)
            }
            // `-UIMockDone`: the seeded game is already completed (2 hands) and has a winners' photo
            if MockFlags.has("-UIMockDone") {
                _ = saveHand(["game_id": nextGameId, "hand_no": 1, "finished_p1": 1, "p3_points": 60, "p4_points": 30], update: false)
                _ = saveHand(["game_id": nextGameId, "hand_no": 2, "finished_p3": 1, "p1_points": 20], update: false)
            }
        }
    }

    // MARK: Routing
    func handle(_ req: URLRequest) -> (Int, Data, String) {
        let comps = URLComponents(url: req.url!, resolvingAgainstBaseURL: false)
        let q = Dictionary(uniqueKeysWithValues: (comps?.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        let route = q["r"] ?? ""
        let body = bodyJSON(req)

        switch route {
        case "users/login", "users/verify-code":
            return ok(["ok": true, "user_id": 1, "token": "mock-token", "nickname": "Ali"])
        case "groups/list":
            return ok(["ok": true, "groups": [[
                "id": 1, "name": "Deneme", "invite_code": "IT865OG2", "member_count": 4,
                "team_a_name": "Dene1", "team_b_name": "Dene2", "mode": "team", "is_owner": true]]])
        case "groups/members":
            let ms = members.enumerated().map { (i, n) -> [String: Any] in
                ["id": i + 1, "nickname": n, "joined_at": "2026-09-01 10:00:00", "is_owner": i == 0,
                 "is_legacy": false, "is_guest": false] }
            return ok(["ok": true, "members": ms])
        case "games/list":
            return ok(["ok": true, "games": games.map(publicGame)])
        case "games/get", "games/since":
            let id = Int(q["id"] ?? q["game_id"] ?? "") ?? 0
            guard let g = games.first(where: { ($0["id"] as? Int) == id }) else { return fail(404, "not_found") }
            return ok(["ok": true, "game": publicGame(g), "hands": hands[id] ?? []])
        case "games/create":
            return createGame(body)
        case "hands/create", "hands/update":
            return saveHand(body, update: route == "hands/update")
        case "hands/delete":
            let gid = body["game_id"] as? Int ?? 0, hid = body["id"] as? Int ?? 0
            hands[gid]?.removeAll { ($0["id"] as? Int) == hid }
            recompute(gid)
            return ok(["ok": true])
        case "games/photo":
            let gid = body["game_id"] as? Int ?? 0
            photoGames.insert(gid)
            return ok(["ok": true, "photo_ts": Int(Date().timeIntervalSince1970)])
        case "games/photo-delete":
            photoGames.remove(body["game_id"] as? Int ?? 0)
            return ok(["ok": true])
        case "games/photo-get":
            return (200, samplePhoto(), "image/jpeg")
        case "games/delete":
            let gid = body["id"] as? Int ?? 0
            games.removeAll { ($0["id"] as? Int) == gid }
            return ok(["ok": true])
        case "teams/list":
            return ok(["ok": true, "data": []])
        case "rules/list":
            return ok(["ok": true, "rules": [["id": 1, "text": "Örnek kural", "sort_order": 1]]])
        case "stats/players":
            return ok(["ok": true, "stats": [], "team_pairs": [], "total_games": games.count, "completed_games": 0])
        case "users/stats":
            return ok(["ok": true, "group_count": 1, "game_count": games.count, "win_count": 0])
        default:
            return ok(["ok": true])
        }
    }

    // MARK: Games
    private func createGame(_ b: [String: Any]) -> (Int, Data, String) {
        nextGameId += 1
        let mode = b["mode"] as? String ?? "team"
        let g: [String: Any] = [
            "id": nextGameId, "created_at": "2026-09-30 21:00:00", "mode": mode,
            "players_count": mode == "team" ? 4 : (b["players_count"] as? Int ?? 3),
            "teamA_name": b["teamA_name"] as? String ?? "Dene1",
            "teamB_name": b["teamB_name"] as? String ?? "Dene2",
            "p1": b["p1"] as? String ?? "", "p2": b["p2"] as? String ?? "",
            "p3": b["p3"] as? String ?? "", "p4": b["p4"] as? String ?? "",
            "hand_limit": 2,                       // short games so completion is easy to test
            "dealer_start": b["dealer_start"] as? Int ?? 1,
            "dealer_dir": b["dealer_dir"] as? String ?? "ccw",
            "status": "open", "totalA": 0, "totalB": 0, "total1": 0, "total2": 0, "total3": 0, "total4": 0,
            "group_id": 1, "started_ts": now - 3000,
        ]
        games.insert(g, at: 0)
        hands[nextGameId] = []
        return ok(["ok": true, "id": nextGameId])
    }

    private func publicGame(_ g: [String: Any]) -> [String: Any] {
        var g = g
        if photoGames.contains(g["id"] as? Int ?? 0) { g["photo_ts"] = now } else { g["photo_ts"] = NSNull() }
        return g
    }

    // MARK: Hands (mirrors mob_team_points / mob_recompute_game on the server)
    private func saveHand(_ b: [String: Any], update: Bool) -> (Int, Data, String) {
        let gid = b["game_id"] as? Int ?? 0
        guard let gi = games.firstIndex(where: { ($0["id"] as? Int) == gid }) else { return fail(404, "not_found") }
        let team = (games[gi]["mode"] as? String) == "team"
        let n = { (k: String) -> Int in (b[k] as? Int) ?? 0 }

        var h: [String: Any] = ["game_id": gid, "hand_no": n("hand_no")]
        for i in 1...4 {
            h["p\(i)_points"] = n("p\(i)_points"); h["baraj_p\(i)"] = n("baraj_p\(i)")
            h["finished_p\(i)"] = n("finished_p\(i)"); h["double_p\(i)"] = n("double_p\(i)")
        }
        var fa = n("teamA_finished"), fb = n("teamB_finished")
        if team {
            fa = (fa == 1 || n("finished_p1") == 1 || n("finished_p2") == 1) ? 1 : 0
            fb = (fb == 1 || n("finished_p3") == 1 || n("finished_p4") == 1) ? 1 : 0
        }
        func mult(_ i: Int) -> Int {
            var m = (n("double_p\(i)") == 1 && n("finished_p\(i)") == 0) ? 2 : 1
            let opp = i <= 2 ? [3, 4] : [1, 2]
            if opp.contains(where: { n("double_p\($0)") == 1 && n("finished_p\($0)") == 1 }) { m *= 2 }
            return m
        }
        let pts = (1...4).map { n("p\($0)_points") * (team ? mult($0) : 1) }
        h["teamA_finished"] = fa; h["teamB_finished"] = fb
        h["teamA_points"] = pts[0] + pts[1] - 100 * (n("baraj_p1") + n("baraj_p2")) - 100 * fa
        h["teamB_points"] = pts[2] + pts[3] - 100 * (n("baraj_p3") + n("baraj_p4")) - 100 * fb
        h["entered_by"] = 1; h["entered_by_name"] = "Ali"

        let startedTs = games[gi]["started_ts"] as? Int ?? now
        if update, let hid = b["id"] as? Int, let idx = hands[gid]?.firstIndex(where: { ($0["id"] as? Int) == hid }) {
            var old = hands[gid]![idx]
            for (k, v) in h { old[k] = v }
            hands[gid]![idx] = old
        } else {
            nextHandId += 1
            h["id"] = nextHandId
            let no = n("hand_no")
            h["created_ts"] = startedTs + 600 * no + 120     // pretend each hand took ~10 min
            h["created_at"] = String(format: "2026-09-30 21:%02d:00", min(no * 10, 59))
            hands[gid, default: []].append(h)
        }
        recompute(gid)
        return ok(["ok": true, "id": nextHandId])
    }

    private func recompute(_ gid: Int) {
        guard let gi = games.firstIndex(where: { ($0["id"] as? Int) == gid }) else { return }
        let hs = hands[gid] ?? []
        let team = (games[gi]["mode"] as? String) == "team"
        var a = 0, b = 0
        var t = [0, 0, 0, 0]
        for h in hs {
            a += h["teamA_points"] as? Int ?? 0; b += h["teamB_points"] as? Int ?? 0
            for i in 1...4 {
                t[i - 1] += (h["p\(i)_points"] as? Int ?? 0) - 100 * (h["baraj_p\(i)"] as? Int ?? 0)
                    - 100 * (h["finished_p\(i)"] as? Int ?? 0)
            }
        }
        games[gi]["totalA"] = a; games[gi]["totalB"] = b
        for i in 1...4 { games[gi]["total\(i)"] = t[i - 1] }
        let done = hs.count >= (games[gi]["hand_limit"] as? Int ?? 11)
        games[gi]["status"] = done ? "completed" : "open"
        games[gi]["winner"] = done && team ? (a == b ? NSNull() : (a < b ? "A" : "B")) : NSNull()
        if done && !MockFlags.has("-UIMockNoPhoto") { photoGames.insert(gid) }   // simulator has no camera: pretend the group photo exists
    }

    // MARK: Helpers
    private func bodyJSON(_ req: URLRequest) -> [String: Any] {
        var data = req.httpBody
        if data == nil, let s = req.httpBodyStream {
            s.open(); var d = Data()
            let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: 4096)
            while s.hasBytesAvailable { let c = s.read(buf, maxLength: 4096); if c <= 0 { break }; d.append(buf, count: c) }
            buf.deallocate(); s.close(); data = d
        }
        guard let data, let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [:] }
        return obj
    }

    private func ok(_ obj: [String: Any]) -> (Int, Data, String) {
        (200, (try? JSONSerialization.data(withJSONObject: obj)) ?? Data(), "application/json")
    }

    private func fail(_ code: Int, _ err: String) -> (Int, Data, String) {
        (code, (try? JSONSerialization.data(withJSONObject: ["error": err])) ?? Data(), "application/json")
    }

    private func samplePhoto() -> Data {
        let size = CGSize(width: 800, height: 800)
        let img = UIGraphicsImageRenderer(size: size).image { ctx in
            UIColor(red: 0.12, green: 0.45, blue: 0.35, alpha: 1).setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            UIColor.systemYellow.setFill()
            ctx.cgContext.fillEllipse(in: CGRect(x: 250, y: 200, width: 300, height: 300))
            UIColor.white.setFill()
            ctx.cgContext.fillEllipse(in: CGRect(x: 150, y: 520, width: 500, height: 400))
        }
        return img.jpegData(compressionQuality: 0.8) ?? Data()
    }
}
#endif
