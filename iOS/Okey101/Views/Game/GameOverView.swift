import SwiftUI

// MARK: - GameOverOverlayView

struct GameOverOverlayView: View {
    let game: Game
    let hands: [Hand]
    /// True only for the person who just entered the last hand: they are asked to take the winners' photo.
    var askForPhoto: Bool = false
    var onDismiss: () -> Void

    @State private var loadedPhotoTs: Int?
    @State private var confettiParticles: [ConfettiParticle] = []
    @State private var showContent = false
    @State private var trophyScale: CGFloat = 0.3
    @State private var trophyRotation: Double = -15
    @State private var photo: UIImage?
    @State private var showCamera = false
    @State private var celebrationStarted = false
    @State private var showRemoveConfirm = false
    @State private var uploadTask: Task<Void, Never>?
    @State private var notified = false
    @Environment(\.scenePhase) private var scenePhase
    @State private var showReportSheet = false

    private var gameResult: GameResult {
        GameLogicService.determineWinner(game: game, hands: hands)
    }

    var body: some View {
        ZStack {
            // Blur backdrop
            Rectangle()
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, .dark)
                .ignoresSafeArea()
                .overlay(Color.black.opacity(0.6).ignoresSafeArea())

            // Confetti particles
            ForEach(confettiParticles) { particle in
                ConfettiPieceView(particle: particle)
            }

            // Main content card
            VStack(spacing: 0) {
                // Gold gradient top bar
                LinearGradient(
                    colors: [Color.appGold, Color.appGoldDark],
                    startPoint: .leading, endPoint: .trailing
                )
                .frame(height: 4)
                .clipShape(
                    UnevenRoundedRectangle(
                        topLeadingRadius: 28,
                        bottomLeadingRadius: 0,
                        bottomTrailingRadius: 0,
                        topTrailingRadius: 28
                    )
                )

                VStack(spacing: 22) {
                    brandHeader
                        .scaleEffect(trophyScale)
                        .rotationEffect(.degrees(trophyRotation))
                        .padding(.top, 24)

                    // Title + winner
                    VStack(spacing: 10) {
                        Text("OYUN BİTTİ!")
                            .font(.system(size: 26, weight: .black))
                            .foregroundStyle(Color.appTextPrimary)
                            .tracking(1)

                        winnerView
                    }
                    .opacity(showContent ? 1 : 0)
                    .offset(y: showContent ? 0 : 10)

                    // Final scores
                    finalScoresView
                        .opacity(showContent ? 1 : 0)
                        .offset(y: showContent ? 0 : 12)

                    if let duration = GameLogicService.gameDuration(game: game, hands: hands) {
                        HStack(spacing: 6) {
                            Image(systemName: "timer")
                                .foregroundStyle(Color.appGold)
                            Text("Oyun süresi")
                                .foregroundStyle(Color.appTextSecondary)
                            Text(GameLogicService.formatDuration(duration))
                                .fontWeight(.heavy)
                                .foregroundStyle(Color.appTextPrimary)
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .opacity(showContent ? 1 : 0)
                    }

                    // Buttons
                    VStack(spacing: 10) {
                        ShareLink(
                            item: shareImage(),
                            preview: SharePreview("Okey 101 Skor", image: shareImage())
                        ) {
                            HStack(spacing: 8) {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 15, weight: .semibold))
                                Text("Paylaş")
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .foregroundStyle(.white)
                            .background(LinearGradient(
                                colors: [Color.appPrimary, Color.appPrimaryLight],
                                startPoint: .leading, endPoint: .trailing))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .shadow(color: Color.appPrimary.opacity(0.35), radius: 10, y: 4)
                        }
                        .simultaneousGesture(TapGesture().onEnded { finishAndNotify() })

                        Button {
                            finishAndNotify()
                            onDismiss()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "xmark")
                                    .font(.system(size: 14, weight: .semibold))
                                Text("Kapat")
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color.appCardBorder)
                            .foregroundStyle(Color.appTextSecondary)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    .opacity(showContent ? 1 : 0)
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 28).fill(Color.appCard)
                    // Subtle radial glow
                    RadialGradient(
                        colors: [Color.appGold.opacity(0.06), Color.clear],
                        center: .top, startRadius: 0, endRadius: 200
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28)
                    .stroke(
                        LinearGradient(
                            colors: [Color.appGold.opacity(0.5), Color.appCardBorder],
                            startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1.5
                    )
            )
            .shadow(color: Color.appGold.opacity(0.15), radius: 40, y: 10)
            .padding(.horizontal, 24)
            .scaleEffect(showContent ? 1 : 0.85)
        }
        .onAppear {
            // Take the winners' photo first; confetti starts once the camera closes
            if askForPhoto && CameraPicker.isAvailable {
                showCamera = true
            } else {
                startCelebration()
            }
        }
        // Everyone in the group sees the photo once it is on the server
        .task(id: game.photoTs) { await loadServerPhoto() }
        .onDisappear { finishAndNotify() }
        .onChange(of: scenePhase) { phase in
            if phase == .background { finishAndNotify() }
        }
        .alert("Fotoğraf kaldırılsın mı?", isPresented: $showRemoveConfirm) {
            Button("Kaldır", role: .destructive) { Task { await removePhoto() } }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Fotoğraf bu oyundan tüm grup üyeleri için silinir.")
        }
        .sheet(isPresented: $showReportSheet) {
            ReportContentSheet(targetUserId: nil, targetName: "Oyun fotoğrafı (oyun #\(game.id))")
        }
        .fullScreenCover(isPresented: $showCamera, onDismiss: startCelebration) {
            CameraPicker { image in
                photo = image
                uploadTask = Task { await uploadPhoto(image) }
            }
            .ignoresSafeArea()
        }
    }

    // MARK: - Shared photo

    /// Tells the server to send the game-over push to the other members. Only the person who finished
    /// the game does this, after the photo was taken (and uploaded) and the screen is being left.
    private func finishAndNotify() {
        guard askForPhoto, !notified, !showCamera else { return }
        notified = true
        let task = uploadTask
        let gameId = game.id
        Task {
            await task?.value   // make sure the photo is on the server first
            struct Resp: Decodable { let ok: Bool? }
            let _: Resp? = try? await APIClient.shared.request(
                "games/notify-complete", method: "POST", body: ["game_id": gameId])
        }
    }

    private func removePhoto() async {
        struct Resp: Decodable { let ok: Bool? }
        let resp: Resp? = try? await APIClient.shared.request(
            "games/photo-delete", method: "POST", body: ["game_id": game.id])
        guard resp?.ok == true else { return }
        photo = nil
        loadedPhotoTs = nil
        GamePhotoCache.remove(gameId: game.id)
    }

    private func loadServerPhoto() async {
        // Photo removed on the server (by someone else): drop the copy we are showing
        if game.photoTs == nil, loadedPhotoTs != nil {
            photo = nil; loadedPhotoTs = nil
            GamePhotoCache.remove(gameId: game.id)
            return
        }
        guard let ts = game.photoTs, ts != loadedPhotoTs else { return }
        if let cached = GamePhotoCache.image(gameId: game.id, ts: ts) {
            photo = cached; loadedPhotoTs = ts; return
        }
        guard let data = try? await APIClient.shared.getData("games/photo-get", params: ["id": String(game.id)]),
              let image = UIImage(data: data) else { return }
        GamePhotoCache.store(image, gameId: game.id, ts: ts)
        photo = image
        loadedPhotoTs = ts
    }

    private func uploadPhoto(_ image: UIImage) async {
        guard let jpeg = GamePhotoCache.jpegForUpload(image) else { return }
        struct PhotoResp: Decodable { let ok: Bool?; let photo_ts: Int? }
        let resp: PhotoResp? = try? await APIClient.shared.request(
            "games/photo", method: "POST",
            body: ["game_id": game.id, "image": jpeg.base64EncodedString()])
        if let ts = resp?.photo_ts {
            loadedPhotoTs = ts   // our own photo is already on screen
            GamePhotoCache.store(image, gameId: game.id, ts: ts)
        }
    }

    private func startCelebration() {
        guard !celebrationStarted else { return }
        celebrationStarted = true
        animateIn()
        spawnConfetti()
    }

    // MARK: - Brand Header (replaces trophy)

    @ViewBuilder
    private var brandHeader: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .bottomTrailing) {
                ZStack {
                    Circle().fill(Color.appGold.opacity(0.10)).frame(width: 150, height: 150)
                    Circle().fill(Color.appGold.opacity(0.18)).frame(width: 126, height: 126)
                    if let photo {
                        Image(uiImage: photo)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 118, height: 118)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.appGold, lineWidth: 3))
                            .shadow(color: Color.appGold.opacity(0.55), radius: 18, y: 4)
                            .contextMenu {
                                Button {
                                    showReportSheet = true
                                } label: { Label("Fotoğrafı Bildir", systemImage: "exclamationmark.bubble") }
                                Button(role: .destructive) {
                                    showRemoveConfirm = true
                                } label: { Label("Fotoğrafı Kaldır", systemImage: "trash") }
                            }
                    } else {
                        Image("AppLogo")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 88, height: 88)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .shadow(color: Color.appGold.opacity(0.55), radius: 22, y: 5)
                    }
                }
                if CameraPicker.isAvailable {
                    Button { showCamera = true } label: {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(Color.appPrimary)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.appCard, lineWidth: 2))
                    }
                    .accessibilityLabel(photo == nil ? "Fotoğraf çek" : "Fotoğrafı yeniden çek")
                }
            }
            Text("OKEY 101 SKOR")
                .font(.system(size: 18, weight: .black))
                .foregroundStyle(LinearGradient(
                    colors: [Color.appGold, Color.appGoldDark],
                    startPoint: .leading, endPoint: .trailing))
                .tracking(2)
            Text("App Store")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.appTextTertiary)
                .tracking(0.5)
        }
    }

    // MARK: - Share

    @MainActor
    private func shareImage() -> Image {
        let renderer = ImageRenderer(content: ShareCardView(game: game, hands: hands, gameResult: gameResult, photo: photo))
        renderer.scale = UIScreen.main.scale
        if let ui = renderer.uiImage {
            return Image(uiImage: ui)
        }
        return Image("AppLogo")
    }

    // MARK: - Winner View

    @ViewBuilder
    private var winnerView: some View {
        switch gameResult {
        case .teamWinner(_, let name):
            VStack(spacing: 6) {
                Text(name)
                    .font(.system(size: 24, weight: .black))
                    .foregroundStyle(LinearGradient(
                        colors: [Color.appGold, Color.appGold],
                        startPoint: .leading, endPoint: .trailing))
                    .multilineTextAlignment(.center)
                HStack(spacing: 6) {
                    Image(systemName: "party.popper.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.appPrimaryLight)
                    Text("kazandı!")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.appTextSecondary)
                    Image(systemName: "party.popper.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.teamB)
                }
            }

        case .soloWinner(_, let name):
            VStack(spacing: 6) {
                Text(name)
                    .font(.system(size: 24, weight: .black))
                    .foregroundStyle(LinearGradient(
                        colors: [Color.appGold, Color.appGold],
                        startPoint: .leading, endPoint: .trailing))
                    .multilineTextAlignment(.center)
                HStack(spacing: 6) {
                    Image(systemName: "party.popper.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.appPrimaryLight)
                    Text("kazandı!")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.appTextSecondary)
                    Image(systemName: "party.popper.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.teamB)
                }
            }

        case .tie:
            Text("Berabere!")
                .font(.system(size: 24, weight: .black))
                .foregroundStyle(Color.appGold)
        }
    }

    // MARK: - Final Scores View

    @ViewBuilder
    private var finalScoresView: some View {
        if game.mode == .team {
            let totals = GameLogicService.recomputeTotals(game: game, hands: hands)
            let side: String? = {
                if case .teamWinner(let side, _) = gameResult { return side }
                return nil
            }()

            HStack(spacing: 10) {
                FinalScoreCard(
                    name: game.teamAName,
                    subtitle: "\(game.p1) & \(game.p2)",
                    score: totals.totalA,
                    isWinner: side == "A",
                    color: Color.teamA
                )
                FinalScoreCard(
                    name: game.teamBName,
                    subtitle: "\(game.p3) & \(game.p4)",
                    score: totals.totalB,
                    isWinner: side == "B",
                    color: Color.teamB
                )
            }
        } else {
            let totals = GameLogicService.recomputeTotals(game: game, hands: hands)
            let accentColors: [Color] = [Color.teamA, Color.appPrimary, Color.teamB, Color.appSuccess]
            let scores: [(Int, Int)] = {
                var s: [(Int, Int)] = [(1, totals.total1), (2, totals.total2)]
                if game.playersCount >= 3 { s.append((3, totals.total3)) }
                if game.playersCount >= 4 { s.append((4, totals.total4)) }
                return s
            }()
            let winnerIdx: Int = {
                if case .soloWinner(let idx, _) = gameResult { return idx }
                return 0
            }()

            if game.playersCount == 3 {
                HStack(spacing: 8) {
                    ForEach(scores, id: \.0) { (playerIdx, score) in
                        FinalScoreCard(
                            name: game.playerName(at: playerIdx),
                            subtitle: nil,
                            score: score,
                            isWinner: playerIdx == winnerIdx,
                            color: accentColors[playerIdx - 1]
                        )
                    }
                }
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(scores, id: \.0) { (playerIdx, score) in
                        FinalScoreCard(
                            name: game.playerName(at: playerIdx),
                            subtitle: nil,
                            score: score,
                            isWinner: playerIdx == winnerIdx,
                            color: accentColors[playerIdx - 1]
                        )
                    }
                }
            }
        }
    }

    // MARK: - Animations

    private func animateIn() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.65).delay(0.05)) {
            trophyScale = 1.0
            trophyRotation = 0
        }
        withAnimation(.easeOut(duration: 0.35).delay(0.15)) {
            showContent = true
        }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            _ = showContent
        }
    }

    private func spawnConfetti() {
        confettiParticles = (0..<60).map { _ in ConfettiParticle() }
    }
}

// MARK: - FinalScoreCard

struct FinalScoreCard: View {
    let name: String
    let subtitle: String?
    let score: Int
    let isWinner: Bool
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            if isWinner {
                Image(systemName: "crown.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.appGold)
                    .shadow(color: Color.appGold.opacity(0.5), radius: 6)
            } else {
                Color.clear.frame(height: 18)
            }

            Text(String(name.prefix(10)))
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(isWinner ? color : color.opacity(0.7))
                .lineLimit(1)

            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(Color.appTextTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }

            Text("\(score)")
                .font(.system(size: 26, weight: .black, design: .rounded))
                .foregroundStyle(isWinner ? Color.appGold : Color.appTextPrimary)
                .shadow(color: isWinner ? Color.appGold.opacity(0.3) : .clear, radius: 6)

            if isWinner {
                Text("Kazanan")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.appSuccess)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.appSuccess.opacity(0.12))
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 10)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(color.opacity(0.08))
                if isWinner {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(LinearGradient(
                            colors: [color.opacity(0.2), color.opacity(0.04)],
                            startPoint: .top, endPoint: .bottom))
                }
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    isWinner
                    ? AnyShapeStyle(LinearGradient(
                        colors: [Color.appGold.opacity(0.8), color.opacity(0.3)],
                        startPoint: .top, endPoint: .bottom))
                    : AnyShapeStyle(color.opacity(0.2)),
                    lineWidth: isWinner ? 1.5 : 1
                )
        )
        .shadow(color: isWinner ? Color.appGold.opacity(0.2) : .clear, radius: 10, y: 4)
    }
}

// MARK: - Confetti

struct ConfettiParticle: Identifiable {
    let id = UUID()
    let x: CGFloat = CGFloat.random(in: 20...(UIScreen.main.bounds.width - 20))
    let color: Color = [
        Color.appPrimary,
        Color.appGold,
        Color.teamB,
        Color.teamA,
        Color.appSuccess,
        Color.appPrimaryLight,
        Color.appAccent
    ].randomElement()!
    let size: CGFloat = CGFloat.random(in: 5...13)
    let rotation: Double = Double.random(in: 0...360)
    let delay: Double = Double.random(in: 0...0.8)
    let duration: Double = Double.random(in: 2.0...4.0)
    let isRect: Bool = Bool.random()
    let xDrift: CGFloat = CGFloat.random(in: -40...40)
}

// MARK: - Share Card (static snapshot for sharing)

struct ShareCardView: View {
    let game: Game
    let hands: [Hand]
    let gameResult: GameResult
    var photo: UIImage? = nil

    private let cardWidth: CGFloat = 1080
    private let cardHeight: CGFloat = 1350

    // Pre-baked confetti positions (deterministic for snapshot)
    private static let confetti: [(x: CGFloat, y: CGFloat, color: Color, size: CGFloat, rot: Double, rect: Bool)] = {
        var rng = SystemRandomNumberGenerator()
        let palette: [Color] = [.appGold, .appPrimary, .appPrimaryLight, .teamA, .teamB, .appSuccess, .appAccent]
        return (0..<80).map { i in
            (
                CGFloat.random(in: 30...1050, using: &rng),
                CGFloat.random(in: 20...1320, using: &rng),
                palette[i % palette.count],
                CGFloat.random(in: 10...26, using: &rng),
                Double.random(in: 0...360, using: &rng),
                Bool.random(using: &rng)
            )
        }
    }()

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [Color(hex: "0E2B1F"), Color(hex: "071612")],
                startPoint: .top, endPoint: .bottom
            )

            // Confetti
            ForEach(0..<Self.confetti.count, id: \.self) { i in
                let c = Self.confetti[i]
                Group {
                    if c.rect {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(c.color)
                            .frame(width: c.size, height: c.size * 0.45)
                    } else {
                        Circle()
                            .fill(c.color)
                            .frame(width: c.size * 0.7, height: c.size * 0.7)
                    }
                }
                .rotationEffect(.degrees(c.rot))
                .position(x: c.x, y: c.y)
                .opacity(0.85)
            }

            // Foreground content
            VStack(spacing: 36) {
                Spacer().frame(height: 40)

                // Logo + brand
                VStack(spacing: 22) {
                    ZStack {
                        Circle().fill(Color.appGold.opacity(0.12)).frame(width: 320, height: 320)
                        Circle().fill(Color.appGold.opacity(0.20)).frame(width: 260, height: 260)
                        if let photo {
                            Image(uiImage: photo)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 290, height: 290)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.appGold, lineWidth: 8))
                                .shadow(color: Color.appGold.opacity(0.6), radius: 40, y: 10)
                        } else {
                            Image("AppLogo")
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 220, height: 220)
                                .clipShape(RoundedRectangle(cornerRadius: 48))
                                .shadow(color: Color.appGold.opacity(0.6), radius: 40, y: 10)
                        }
                    }
                    Text("OKEY 101 SKOR")
                        .font(.system(size: 52, weight: .black))
                        .foregroundStyle(LinearGradient(
                            colors: [Color.appGold, Color.appGoldDark],
                            startPoint: .leading, endPoint: .trailing))
                        .tracking(4)
                    Text("App Store")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.55))
                        .tracking(2)
                }

                // Result
                VStack(spacing: 16) {
                    Text("OYUN BİTTİ!")
                        .font(.system(size: 56, weight: .black))
                        .foregroundStyle(.white)
                        .tracking(3)

                    Text(winnerName)
                        .font(.system(size: 64, weight: .black))
                        .foregroundStyle(LinearGradient(
                            colors: [Color.appGold, Color.appGoldDark],
                            startPoint: .leading, endPoint: .trailing))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)

                    HStack(spacing: 14) {
                        Text("🎉")
                            .font(.system(size: 40))
                        Text("kazandı!")
                            .font(.system(size: 38, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.8))
                        Text("🎉")
                            .font(.system(size: 40))
                    }
                }
                .padding(.top, 12)

                // Scores
                shareScores
                    .padding(.horizontal, 60)
                    .padding(.top, 16)

                if let duration = GameLogicService.gameDuration(game: game, hands: hands) {
                    Text("⏱ Oyun süresi: \(GameLogicService.formatDuration(duration))")
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.75))
                        .padding(.top, 8)
                }

                Spacer()
            }
        }
        .frame(width: cardWidth, height: cardHeight)
        .background(Color.black)
    }

    private var winnerName: String {
        switch gameResult {
        case .teamWinner(_, let name): return name
        case .soloWinner(_, let name): return name
        case .tie: return "Berabere"
        }
    }

    @ViewBuilder
    private var shareScores: some View {
        if game.mode == .team {
            let totals = GameLogicService.recomputeTotals(game: game, hands: hands)
            let side: String? = {
                if case .teamWinner(let side, _) = gameResult { return side }
                return nil
            }()
            HStack(spacing: 24) {
                shareScoreBox(name: game.teamAName, sub: "\(game.p1) & \(game.p2)", score: totals.totalA, isWinner: side == "A", color: .teamA)
                shareScoreBox(name: game.teamBName, sub: "\(game.p3) & \(game.p4)", score: totals.totalB, isWinner: side == "B", color: .teamB)
            }
        } else {
            let totals = GameLogicService.recomputeTotals(game: game, hands: hands)
            let accentColors: [Color] = [.teamA, .appPrimary, .teamB, .appSuccess]
            let scores: [(Int, Int)] = {
                var s: [(Int, Int)] = [(1, totals.total1), (2, totals.total2)]
                if game.playersCount >= 3 { s.append((3, totals.total3)) }
                if game.playersCount >= 4 { s.append((4, totals.total4)) }
                return s
            }()
            let winnerIdx: Int = {
                if case .soloWinner(let idx, _) = gameResult { return idx }
                return 0
            }()
            HStack(spacing: 16) {
                ForEach(scores, id: \.0) { (idx, score) in
                    shareScoreBox(name: game.playerName(at: idx), sub: nil, score: score, isWinner: idx == winnerIdx, color: accentColors[idx - 1])
                }
            }
        }
    }

    @ViewBuilder
    private func shareScoreBox(name: String, sub: String?, score: Int, isWinner: Bool, color: Color) -> some View {
        VStack(spacing: 10) {
            if isWinner {
                Image(systemName: "crown.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(Color.appGold)
            } else {
                Color.clear.frame(height: 38)
            }
            Text(name)
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(isWinner ? color : color.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if let sub {
                Text(sub)
                    .font(.system(size: 22))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }
            Text("\(score)")
                .font(.system(size: 84, weight: .black, design: .rounded))
                .foregroundStyle(isWinner ? Color.appGold : .white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .padding(.horizontal, 18)
        .background(
            RoundedRectangle(cornerRadius: 32)
                .fill(color.opacity(isWinner ? 0.18 : 0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 32)
                .stroke(isWinner ? Color.appGold.opacity(0.7) : color.opacity(0.25), lineWidth: isWinner ? 3 : 2)
        )
    }
}

struct ConfettiPieceView: View {
    let particle: ConfettiParticle
    @State private var y: CGFloat = -20
    @State private var opacity: Double = 1
    @State private var rotation: Double

    init(particle: ConfettiParticle) {
        self.particle = particle
        _rotation = State(initialValue: particle.rotation)
    }

    var body: some View {
        Group {
            if particle.isRect {
                RoundedRectangle(cornerRadius: 2)
                    .fill(particle.color)
                    .frame(width: particle.size, height: particle.size * 0.45)
            } else {
                Circle()
                    .fill(particle.color)
                    .frame(width: particle.size * 0.7, height: particle.size * 0.7)
            }
        }
        .rotationEffect(.degrees(rotation))
        .position(x: particle.x + particle.xDrift * (y / UIScreen.main.bounds.height), y: y)
        .opacity(opacity)
        .onAppear {
            withAnimation(
                .linear(duration: particle.duration)
                .delay(particle.delay)
            ) {
                y = UIScreen.main.bounds.height + 40
                rotation += Double.random(in: 180...540)
            }
            withAnimation(
                .easeIn(duration: 0.6)
                .delay(particle.delay + particle.duration * 0.65)
            ) {
                opacity = 0
            }
        }
    }
}


// MARK: - CameraPicker

struct CameraPicker: UIViewControllerRepresentable {
    static var isAvailable: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    let onCapture: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.allowsEditing = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onCapture(image)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}


// MARK: - GamePhotoCache

enum GamePhotoCache {
    private static var images: [Int: (ts: Int, image: UIImage)] = [:]

    static func image(gameId: Int, ts: Int) -> UIImage? {
        guard let entry = images[gameId], entry.ts == ts else { return nil }
        return entry.image
    }

    static func store(_ image: UIImage, gameId: Int, ts: Int) {
        images[gameId] = (ts, image)
    }

    static func remove(gameId: Int) {
        images[gameId] = nil
    }

    /// Upright, max 1080 px on the long side, JPEG 0.8 (usually 150-350 KB).
    static func jpegForUpload(_ image: UIImage, maxSide: CGFloat = 1080) -> Data? {
        let longest = max(image.size.width, image.size.height)
        let scale = longest > maxSide ? maxSide / longest : 1
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return resized.jpegData(compressionQuality: 0.8)
    }
}
