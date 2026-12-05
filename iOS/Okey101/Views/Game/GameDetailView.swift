import SwiftUI

// MARK: - GameDetailView

struct GameDetailView: View {
    let gameId: Int
    let groupId: Int
    @StateObject private var vm: GameDetailViewModel
    @State private var showHandForm = false
    @State private var editingHand: Hand?
    @State private var showDeleteConfirm = false
    @Environment(\.dismiss) private var dismiss

    init(gameId: Int, groupId: Int) {
        self.gameId = gameId
        self.groupId = groupId
        _vm = StateObject(wrappedValue: GameDetailViewModel(gameId: gameId, groupId: groupId))
    }

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()

            if vm.isLoading && vm.game == nil {
                OkeyLoadingView()
            } else if let game = vm.game {
                ScrollView {
                    VStack(spacing: 0) {
                        // Rack header visual
                        OkeyGameHeader(game: game, handsCount: vm.hands.count)

                        VStack(spacing: 14) {
                            // Seat arrangement (read-only mirror of wizard)
                            GameSeatArrangementView(
                                game: game,
                                seatOrder: vm.seatOrder,
                                handsCount: vm.hands.count
                            )

                            // Score section
                            if game.mode == .team {
                                TeamScoreSectionView(game: game, hands: vm.hands)
                            } else {
                                SoloScoreSectionView(game: game, hands: vm.hands)
                            }

                            // Game info strip (el / dealer / diff)
                            GameInfoStrip(game: game, hands: vm.hands, seatOrder: vm.seatOrder)

                            if #available(iOS 16.2, *), !game.isCompleted {
                                GameActivityButton(game: game, groupID: groupId, hands: vm.hands, seats: vm.seatOrder)
                            }

                            // Add hand / completed banner
                            if !game.isCompleted {
                                TileAddHandButton { showHandForm = true }
                            } else {
                                GameCompletedBanner()
                            }

                            // Hands history list
                            HandsListView(
                                hands: vm.hands,
                                game: game,
                                onEdit: { hand in editingHand = hand },
                                onDelete: { hand in Task { await vm.deleteHand(hand) } }
                            )
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 16)
                        .padding(.bottom, 40)
                    }
                }
                .refreshable { await vm.loadGame() }

                // Game over overlay
                if game.isCompleted && vm.showGameOver {
                    GameOverOverlayView(game: game, hands: vm.hands, askForPhoto: vm.askForPhoto, onDismiss: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            vm.showGameOver = false
                        }
                    })
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                }

            } else {
                // Error state
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 40))
                        .foregroundStyle(Color.appTextTertiary)
                    Text("Oyun yüklenemedi")
                        .foregroundStyle(Color.appTextSecondary)
                    Button("Tekrar Dene") { Task { await vm.loadGame() } }
                        .foregroundStyle(Color.appPrimary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle(vm.game.map {
            $0.isTeamMode ? "\($0.teamAName) vs \($0.teamBName)" : "Tekli Oyun"
        } ?? "Oyun")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
#if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-UIMockHandForm") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { showHandForm = true }
            }
#endif
        }
        .hideTabBar()
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 10) {
                    if let game = vm.game {
                        StatusBadge(kind: game.isCompleted ? .completed : .active)
                    }
                    Menu {
                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            Label("Oyunu Sil", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundStyle(Color.appTextSecondary)
                    }
                }
            }
        }
        .alert("Oyunu silmek istiyor musun?", isPresented: $showDeleteConfirm) {
            Button("İptal", role: .cancel) {}
            Button("Sil", role: .destructive) {
                Task {
                    if await vm.deleteGame() { dismiss() }
                }
            }
        } message: {
            Text("Bu oyun ve tüm elleri kalıcı olarak silinecek.")
        }
        .sheet(isPresented: $showHandForm, onDismiss: { Task { await vm.loadGame() } }) {
            if let game = vm.game {
                HandEntryFormView(
                    game: game,
                    handNo: vm.hands.count + 1,
                    groupId: groupId,
                    seatOrder: vm.seatOrder,
                    onSaved: { Task { await vm.loadGame() } }
                )
            }
        }
        .sheet(item: $editingHand, onDismiss: { Task { await vm.loadGame() } }) { hand in
            if let game = vm.game {
                HandEntryFormView(
                    game: game,
                    hand: hand,
                    handNo: hand.handNo,
                    groupId: groupId,
                    seatOrder: vm.seatOrder,
                    onSaved: { editingHand = nil; Task { await vm.loadGame() } }
                )
            }
        }
        .task { await vm.loadGame() }
        .onAppear { vm.startPolling() }
        .onDisappear { vm.stopPolling() }
    }
}

@available(iOS 16.2, *)
private struct GameActivityButton: View {
    let game: Game
    let groupID: Int
    let hands: [Hand]
    let seats: [Int]

    @ObservedObject private var activity = GameActivityService.shared
    @State private var isWorking = false
    @State private var showError = false

    var body: some View {
        Button {
            isWorking = true
            Task {
                defer { isWorking = false }
                if activity.gameID == game.id {
                    await activity.stop(gameID: game.id)
                } else {
                    do {
                        try await activity.start(game: game, groupID: groupID, hands: hands, seats: seats)
                    } catch {
                        showError = true
                    }
                }
            }
        } label: {
            Label(activity.gameID == game.id ? "Canlı Takibi Durdur" : "Canlı Takibi Başlat",
                  systemImage: "dot.radiowaves.left.and.right")
                .font(.subheadline.weight(.semibold))
                .padding(.vertical, 8)
        }
        .buttonStyle(.bordered)
        .tint(.appPrimary)
        .disabled(isWorking || !activity.isEnabled)
        .alert("Canlı takip başlatılamadı", isPresented: $showError) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("Canlı Etkinlikler açıkken tekrar deneyin.")
        }
    }
}

// MARK: - OkeyLoadingView

private struct OkeyLoadingView: View {
    @State private var rotation: Double = 0
    @State private var tileAppear = false

    // Static decorative tiles
    private let previewTiles: [(Int, TileColor)] = [
        (1, .red), (7, .blue), (13, .yellow), (5, .black)
    ]

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()
            VStack(spacing: 24) {
                // Spinning tile fan
                ZStack {
                    Circle()
                        .fill(Color.appPrimary.opacity(0.10))
                        .frame(width: 90, height: 90)
                    Circle()
                        .trim(from: 0, to: 0.7)
                        .stroke(
                            LinearGradient(
                                colors: [Color.appPrimary, Color.appPrimaryLight],
                                startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 58, height: 58)
                        .rotationEffect(.degrees(rotation))
                        .animation(.linear(duration: 1.1).repeatForever(autoreverses: false), value: rotation)

                    HStack(spacing: 3) {
                        ForEach(0..<4, id: \.self) { i in
                            OkeyTileView(
                                tile: OkeyTile(number: previewTiles[i].0, color: previewTiles[i].1, isOkey: false, isFaceDown: false),
                                size: .small
                            )
                            .opacity(tileAppear ? 1 : 0)
                            .scaleEffect(tileAppear ? 1 : 0.5)
                            .animation(.spring(response: 0.4, dampingFraction: 0.7).delay(Double(i) * 0.1), value: tileAppear)
                        }
                    }
                }

                Text("Oyun yükleniyor...")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.appTextSecondary)
            }
        }
        .onAppear {
            rotation = 360
            tileAppear = true
        }
    }
}

// MARK: - OkeyGameHeader
// Full-width header with a decorative tile rack and progress bar.

struct OkeyGameHeader: View {
    let game: Game
    let handsCount: Int

    private var progress: CGFloat {
        guard game.handLimit > 0 else { return 0 }
        return CGFloat(handsCount) / CGFloat(game.handLimit)
    }

    var body: some View {
        VStack(spacing: 14) {
            Group {
                if game.mode == .team {
                    HStack(spacing: 10) {
                        Text(game.teamAName)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.appTextPrimary)
                            .lineLimit(1)
                        Text("vs")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.appTextTertiary)
                        Text(game.teamBName)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.appTextPrimary)
                            .lineLimit(1)
                    }
                } else {
                    Text("Tekli Oyun")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.appTextPrimary)
                }
            }

            HStack(spacing: 6) {
                Image(systemName: "rectangle.stack.fill")
                    .font(.system(size: 11))
                Text("El \(handsCount) / \(game.handLimit)")
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(Color.appPrimary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.appPrimary.opacity(0.12))
            .clipShape(Capsule())

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.appCardBorder).frame(height: 4)
                    Capsule()
                        .fill(LinearGradient.primaryGradient)
                        .frame(width: geo.size.width * min(progress, 1.0), height: 4)
                        .animation(.smooth, value: handsCount)
                }
            }
            .frame(height: 4)
            .padding(.horizontal, 16)
        }
        .padding(.top, 12)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity)
        .background(Color.appSurface)
        .overlay(Rectangle().fill(Color.appCardBorder).frame(height: 1), alignment: .bottom)
    }
}

// MARK: - TeamScoreSectionView

struct TeamScoreSectionView: View {
    let game: Game
    let hands: [Hand]

    private var totals: GameTotals {
        GameLogicService.recomputeTotals(game: game, hands: hands)
    }

    var body: some View {
        let t = totals
        let isTie = t.totalA == t.totalB
        let leaderIsA = t.totalA < t.totalB

        HStack(spacing: 12) {
            OkeyTeamScoreCard(
                teamName: game.teamAName,
                players: "\(game.p1) & \(game.p2)",
                score: t.totalA,
                isLeading: !isTie && leaderIsA,
                accent: .teamA
            )
            OkeyTeamScoreCard(
                teamName: game.teamBName,
                players: "\(game.p3) & \(game.p4)",
                score: t.totalB,
                isLeading: !isTie && !leaderIsA,
                accent: .teamB
            )
        }
    }
}

// MARK: - OkeyTeamScoreCard

struct OkeyTeamScoreCard: View {
    let teamName: String
    let players: String
    let score: Int
    let isLeading: Bool
    let accent: Color

    @State private var displayScore: Int = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Circle().fill(accent).frame(width: 8, height: 8)
                Text(teamName)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                    .lineLimit(1)
                Spacer()
                if isLeading {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.appGold)
                }
            }

            Text("\(displayScore)")
                .font(.numericFont(size: 38))
                .foregroundStyle(Color.appTextPrimary)
                .contentTransition(.numericText())

            Text(players)
                .font(.system(size: 11))
                .foregroundStyle(Color.appTextSecondary)
                .lineLimit(2)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.lg)
                .stroke(isLeading ? accent.opacity(0.45) : Color.appCardBorder,
                        lineWidth: isLeading ? 1.5 : 1)
        )
        .onChange(of: score) { newVal in
            withAnimation(.smooth) { displayScore = newVal }
        }
        .onAppear { displayScore = score }
    }
}

// MARK: - SoloScoreSectionView

struct SoloScoreSectionView: View {
    let game: Game
    let hands: [Hand]

    private var totals: GameTotals {
        GameLogicService.recomputeTotals(game: game, hands: hands)
    }

    var body: some View {
        let t = totals
        let scores: [(Int, Int)] = {
            var s: [(Int, Int)] = [(1, t.total1), (2, t.total2)]
            if game.playersCount >= 3 { s.append((3, t.total3)) }
            if game.playersCount >= 4 { s.append((4, t.total4)) }
            return s
        }()
        let minScore = scores.map(\.1).min() ?? 0

        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
            ForEach(scores, id: \.0) { (playerIdx, score) in
                OkeySoloPlayerCard(
                    name: game.playerName(at: playerIdx),
                    score: score,
                    isLeading: score == minScore
                )
            }
        }
    }
}

// MARK: - OkeySoloPlayerCard

struct OkeySoloPlayerCard: View {
    let name: String
    let score: Int
    let isLeading: Bool

    @State private var displayScore: Int = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                PlayerAvatarView(name: name, size: 28)
                Text(name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                    .lineLimit(1)
                Spacer()
                if isLeading {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.appGold)
                }
            }

            Text("\(displayScore)")
                .font(.numericFont(size: 28))
                .foregroundStyle(Color.appTextPrimary)
                .contentTransition(.numericText())
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.md)
                .stroke(isLeading ? Color.appPrimary.opacity(0.45) : Color.appCardBorder,
                        lineWidth: isLeading ? 1.5 : 1)
        )
        .onChange(of: score) { newVal in
            withAnimation(.smooth) { displayScore = newVal }
        }
        .onAppear { displayScore = score }
    }
}

// MARK: - GameInfoStrip

struct GameInfoStrip: View {
    let game: Game
    let hands: [Hand]
    let seatOrder: [Int]

    private var nextDealerName: String {
        let idx = GameLogicService.currentDealer(game: game, handsCount: hands.count, seats: seatOrder)
        return game.playerName(at: idx)
    }

    private var scoreDiff: Int {
        GameLogicService.scoreDifference(game: game, hands: hands)
    }

    private var gameDuration: Int? {
        GameLogicService.gameDuration(game: game, hands: hands)
    }

    var body: some View {
        VStack(spacing: 10) {
        HStack(spacing: 0) {
            GameInfoCell(icon: "rectangle.stack.fill",
                         value: "\(hands.count)/\(game.handLimit)",
                         label: "El")
            Divider().background(Color.appCardBorder).frame(height: 64)
            GameInfoCell(icon: "suit.club.fill",
                         value: nextDealerName,
                         label: "Krupiye")
            Divider().background(Color.appCardBorder).frame(height: 64)
            GameInfoCell(icon: "arrow.left.arrow.right",
                         value: "\(scoreDiff)",
                         label: "Fark")
        }

        if let gameDuration {
            HStack(spacing: 6) {
                Image(systemName: "timer")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.appGold)
                Text(game.isCompleted ? "Oyun süresi" : "Geçen süre")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.appTextSecondary)
                Text(GameLogicService.formatDuration(gameDuration))
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.appTextPrimary)
            }
        }
        }
        .padding(.vertical, 18)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        .overlay(RoundedRectangle(cornerRadius: Radius.md).stroke(Color.appCardBorder, lineWidth: 1))
    }
}

private struct GameInfoCell: View {
    let icon: String
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(Color.appPrimary)
            Text(value)
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(Color.appTextPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.appTextSecondary)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - TileAddHandButton

struct TileAddHandButton: View {
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 20, weight: .semibold))
                Text("El Skorunu Gir")
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .semibold))
                    .opacity(0.8)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
            .background(LinearGradient.primaryGradient)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .shadow(color: Color.appPrimary.opacity(0.35), radius: 12, y: 4)
            .scaleEffect(pressed ? 0.98 : 1.0)
        }
        .buttonStyle(.plain)
        .onLongPressGesture(minimumDuration: 0, pressing: { isPressing in
            withAnimation(.snappy) { pressed = isPressing }
        }, perform: {})
    }
}

// MARK: - GameCompletedBanner

struct GameCompletedBanner: View {
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 22))
                .foregroundStyle(Color.appSuccess)

            VStack(alignment: .leading, spacing: 2) {
                Text("Oyun Tamamlandı")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                Text("Bu oyuna artık el eklenemiyor")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.appTextSecondary)
            }

            Spacer()

        }
        .padding(14)
        .background(Color.appSuccess.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.md)
                .stroke(Color.appSuccess.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - GameDetailViewModel

@MainActor
class GameDetailViewModel: ObservableObject {
    let gameId: Int
    let groupId: Int
    @Published var game: Game?
    @Published var hands: [Hand] = []
    @Published var isLoading = false
    @Published var showGameOver = false
    /// The game was completed during this session by a hand I entered -> ask me for the winners' photo
    @Published var askForPhoto = false

    var seatOrder: [Int] {
        let count = game?.activePlayerCount ?? 4
        let fallback = [1, 3, 2, 4].filter { $0 <= count }
        let saved = game?.seatOrderCSV?.split(separator: ",").compactMap { Int($0) }
            ?? UserDefaults.standard.array(forKey: "seat_\(gameId)") as? [Int]
            ?? fallback
        let activeSeats = saved.filter { (1...count).contains($0) }
        return activeSeats.sorted() == Array(1...count) ? activeSeats : fallback
    }

    private var pollingTimer: Timer?
    private var wasCompleted = false

    init(gameId: Int, groupId: Int) {
        self.gameId = gameId
        self.groupId = groupId
    }

    func loadGame() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let response: GameDetailResponse = try await APIClient.shared.get(
                "games/get",
                params: ["id": String(gameId)]
            )
            if let g = response.game {
                let hadGame = game != nil
                let previouslyCompleted = game?.isCompleted ?? false
                game = g
                hands = response.hands ?? []
                if #available(iOS 16.2, *) {
                    await GameActivityService.shared.refresh(game: g, hands: hands, seats: seatOrder)
                }
                if g.isCompleted && !previouslyCompleted {
                    let lastHand = hands.max(by: { $0.handNo < $1.handNo })
                    askForPhoto = hadGame && g.photoTs == nil
                        && lastHand?.enteredBy != nil && lastHand?.enteredBy == AuthService.shared.userId
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { showGameOver = true }
                }
            }
        } catch APIError.notFound {
            if #available(iOS 16.2, *) { await GameActivityService.shared.stop(gameID: gameId) }
        } catch APIError.forbidden {
            if #available(iOS 16.2, *) { await GameActivityService.shared.stop(gameID: gameId) }
        } catch {}
    }

    func startPolling() {
        stopPolling()
        pollingTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { await self.loadGame() }
        }
    }

    func stopPolling() {
        pollingTimer?.invalidate()
        pollingTimer = nil
    }

    func deleteGame() async -> Bool {
        do {
            let _: MessageResponse = try await APIClient.shared.request(
                "games/delete",
                method: "POST",
                body: ["id": gameId]
            )
            if #available(iOS 16.2, *) { await GameActivityService.shared.stop(gameID: gameId) }
            return true
        } catch {
            return false
        }
    }

    func deleteHand(_ hand: Hand) async {
        do {
            let _: MessageResponse = try await APIClient.shared.request(
                "hands/delete",
                method: "POST",
                body: ["id": hand.id, "game_id": gameId]
            )
            await loadGame()
        } catch {}
    }
}

// MARK: - GameSeatArrangementView (read-only seating diagram)

struct GameSeatArrangementView: View {
    let game: Game
    let seatOrder: [Int]
    var handsCount: Int = 0

    private var currentDealer: Int {
        GameLogicService.currentDealer(game: game, handsCount: handsCount, seats: seatOrder)
    }

    private func playerName(_ idx: Int) -> String {
        switch idx {
        case 0: return game.p1
        case 1: return game.p2
        case 2: return game.p3
        case 3: return game.p4
        default: return ""
        }
    }

    private func playerInitial(_ idx: Int) -> String {
        let name = playerName(idx)
        return name.isEmpty ? "O\(idx + 1)" : String(name.prefix(1)).uppercased()
    }

    private func playerShort(_ idx: Int) -> String {
        let name = playerName(idx)
        return name.isEmpty ? "Oyuncu \(idx + 1)" : String(name.prefix(8))
    }

    // In team mode: p1+p2 = team A (blue), p3+p4 = team B (pink)
    private func avatarColor(_ playerIdx: Int) -> Color {
        if game.mode == .team {
            return playerIdx < 2 ? Color.teamA : Color.teamB
        }
        let palette: [Color] = [Color.teamA, Color.appPrimary, Color.teamB, Color.appSuccess]
        return palette[playerIdx % palette.count]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "chair.lounge.fill")
                    .foregroundStyle(Color.appPrimary)
                    .font(.system(size: 13))
                Text("Oturma Düzeni")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.appTextSecondary)
                    .textCase(.uppercase)
                    .kerning(0.5)
                Spacer()
                if game.mode == .team {
                    HStack(spacing: 8) {
                        legendDot(color: Color.teamA, label: "A")
                        legendDot(color: Color.teamB, label: "B")
                    }
                }
            }

            ZStack {
                // Table
                let tableShape = game.activePlayerCount == 3
                let tableGrad = LinearGradient(
                    colors: [Color.appCardElev, Color.appBg],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                Group {
                    if tableShape {
                        Circle().fill(tableGrad)
                            .frame(width: 170, height: 170)
                            .overlay(Circle().stroke(Color.appCardBorder, lineWidth: 1.5))
                    } else {
                        RoundedRectangle(cornerRadius: 28).fill(tableGrad)
                            .frame(width: 170, height: 170)
                            .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.appCardBorder, lineWidth: 1.5))
                    }
                }
                .shadow(color: Color.appPrimary.opacity(0.15), radius: 12)

                VStack(spacing: 2) {
                    Image(systemName: "circle.grid.3x3.fill")
                        .foregroundStyle(Color.appTextTertiary)
                        .font(.system(size: 18))
                    Text("Masa")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.appTextTertiary)
                }

                // Seats
                let seatCount = game.activePlayerCount
                ForEach(0..<seatCount, id: \.self) { posIdx in
                    let angle = Double(posIdx) * (360.0 / Double(seatCount)) - 90.0
                    let radians = angle * .pi / 180
                    let radius: CGFloat = 130
                    let x = cos(radians) * radius
                    let y = sin(radians) * radius
                    let playerIdx = (seatOrder.indices.contains(posIdx) ? seatOrder[posIdx] : posIdx + 1) - 1
                    let color = avatarColor(playerIdx)

                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(
                                    colors: [color, color.opacity(0.6)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing
                                ))
                                .frame(width: 56, height: 56)
                                .shadow(color: color.opacity(0.4), radius: 6)
                            Text(playerInitial(playerIdx))
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(.white)
                            if seatOrder.indices.contains(posIdx),
                               seatOrder[posIdx] == currentDealer {
                                Image(systemName: "suit.club.fill")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.appGold)
                                    .offset(x: 18, y: -18)
                                    .shadow(color: Color.appGold.opacity(0.6), radius: 4)
                            }
                        }
                        Text(playerShort(playerIdx))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.appTextPrimary)
                            .lineLimit(1)
                            .frame(maxWidth: 80)
                    }
                    .offset(x: x, y: y)
                }
            }
            .frame(width: 340, height: 340)
            .frame(maxWidth: .infinity)
        }
        .padding(18)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
        .overlay(RoundedRectangle(cornerRadius: Radius.lg).stroke(Color.appCardBorder, lineWidth: 1))
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.appTextSecondary)
        }
    }
}
