import SwiftUI

// MARK: - HandEntryFormView

struct HandEntryFormView: View {
    let game: Game
    var hand: Hand? = nil
    let handNo: Int
    let groupId: Int
    let seatOrder: [Int]
    var onSaved: () -> Void

    @Environment(\.dismiss) var dismiss
    @StateObject private var vm: HandEntryViewModel

    init(game: Game, hand: Hand? = nil, handNo: Int, groupId: Int, seatOrder: [Int] = [], onSaved: @escaping () -> Void) {
        self.game = game
        self.hand = hand
        self.handNo = handNo
        self.groupId = groupId
        self.seatOrder = seatOrder
        self.onSaved = onSaved
        _vm = StateObject(wrappedValue: HandEntryViewModel(game: game, existingHand: hand))
    }

    @State private var showError = false
    @State private var pendingWarning: HandWarning?

    struct HandWarning: Identifiable {
        let id = UUID()
        let title: String
        let message: String
        let onConfirm: () -> Void
    }

    private func toggleFinished(_ player: Int) {
        if vm.isFinished(player) { vm.setFinished(player, false); return }
        guard vm.isDouble(player) else { vm.setFinished(player, true); return }
        pendingWarning = HandWarning(
            title: "Çift gidip bitirdi",
            message: "\(game.playerName(at: player)) çift gitti ve bitirdi. Rakip takımın puanları uygulama tarafından 2 KATINA çıkarılacak. Puanları kendin 2 ile çarpma, normal gir.",
            onConfirm: { vm.setFinished(player, true) })
    }

    private func toggleDouble(_ player: Int) {
        if vm.isDouble(player) { vm.setDouble(player, false); return }
        let name = game.playerName(at: player)
        let msg = vm.isFinished(player)
            ? "\(name) bitirdi. Çift olunca RAKİP takımın puanları uygulama tarafından 2 KATINA çıkarılacak. Puanları kendin 2 ile çarpma, normal gir."
            : "\(name) çift gidiyor. Girilen puan uygulama tarafından 2 KATINA çıkarılacak. Puanı kendin 2 ile çarpma, normal gir; yoksa 4 kat olur."
        pendingWarning = HandWarning(title: "Çift Uyarısı", message: msg,
                                     onConfirm: { vm.setDouble(player, true) })
    }

    private var handDealerIndex: Int {
        let handsBefore = max(handNo - 1, 0)
        return game.mode == .team
            ? GameLogicService.nextDealerTeam(seatOrder: seatOrder, handsCount: handsBefore, dealerStart: game.dealerStart, clockwise: game.isClockwise)
            : GameLogicService.nextDealerSolo(playersCount: game.playersCount, handsCount: handsBefore, dealerStart: game.dealerStart, clockwise: game.isClockwise)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()

                VStack(spacing: 0) {
                    handNumberHeader

                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(1...game.activePlayerCount, id: \.self) { playerIndex in
                                OkeyPlayerScoreRow(
                                    playerIndex: playerIndex,
                                    playerName: game.playerName(at: playerIndex),
                                    points: bindingForPoints(playerIndex),
                                    baraj: bindingForBaraj(playerIndex),
                                    finished: vm.isFinished(playerIndex),
                                    showDouble: game.mode == .team,
                                    isDouble: vm.isDouble(playerIndex),
                                    multiplier: vm.multiplier(for: playerIndex),
                                    canNotOpen: !vm.sideHasFinisher(playerIndex),
                                    computedNet: vm.computedNet(for: playerIndex),
                                    isDealer: playerIndex == handDealerIndex,
                                    onToggleFinished: { toggleFinished(playerIndex) },
                                    onToggleDouble: { toggleDouble(playerIndex) },
                                    onNotOpen: { vm.toggleNotOpen(playerIndex) }
                                )
                            }

                            if !vm.isValid {
                                HStack(spacing: 6) {
                                    Image(systemName: "info.circle")
                                        .foregroundStyle(Color.appGold)
                                        .font(.system(size: 13))
                                    Text("Geçersiz değer var — sadece sayı girin")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Color.appGold)
                                }
                                .padding(.horizontal, 16)
                            }

                            saveButton
                                .padding(.bottom, 40)
                        }
                        .padding(.top, 16)
                        .padding(.bottom, 20)
                    }
                }
            }
            .navigationTitle("El \(handNo)\(hand != nil ? " Düzenle" : "")")
            .navigationBarTitleDisplayMode(.inline)
            .alert(pendingWarning?.title ?? "", isPresented: Binding(
                get: { pendingWarning != nil },
                set: { if !$0 { pendingWarning = nil } }
            ), presenting: pendingWarning) { w in
                Button("Anladım, Devam") { w.onConfirm() }
                Button("Vazgeç", role: .cancel) {}
            } message: { w in
                Text(w.message)
            }
            .alert("Kaydedilemedi", isPresented: $showError) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(vm.errorMessage ?? "Bir hata oluştu, tekrar deneyin.")
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") { dismiss() }
                        .foregroundStyle(Color.appTextSecondary)
                }
            }
        }
    }

    private var handNumberHeader: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.appPrimary.opacity(0.15))
                        .frame(width: 48, height: 48)
                        .overlay(Circle().stroke(Color.appPrimary.opacity(0.35), lineWidth: 1))
                    Text("\(handNo)")
                        .font(.numericFont(size: 20))
                        .foregroundStyle(Color.appPrimaryLight)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("EL \(handNo)")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color.appTextPrimary)
                    Text(hand != nil ? "Düzenleniyor" : "Skorları gir")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appTextTertiary)
                }

                Spacer()

                if hand != nil {
                    HStack(spacing: 4) {
                        Image(systemName: "pencil")
                            .font(.system(size: 10))
                        Text("Düzenleme")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(Color.appGold)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Color.appGold.opacity(0.12))
                    .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .frame(maxWidth: .infinity)
        .background(Color.appSurface)
        .overlay(
            Rectangle().fill(Color.appCardBorder).frame(height: 1),
            alignment: .bottom
        )
    }

    private var saveButton: some View {
        Button {
            Task {
                if await vm.save(handNo: handNo, groupId: groupId) {
                    onSaved()
                    dismiss()
                } else {
                    showError = true
                }
            }
        } label: {
            HStack(spacing: 10) {
                if vm.isSaving {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                        .scaleEffect(0.85)
                } else {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18, weight: .semibold))
                    Text(hand == nil ? "Eli Kaydet" : "Güncelle")
                        .font(.system(size: 16, weight: .bold))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                vm.isValid && !vm.isSaving
                    ? AnyShapeStyle(LinearGradient.primaryGradient)
                    : AnyShapeStyle(Color.appCardElev)
            )
            .foregroundStyle(vm.isValid && !vm.isSaving ? .white : Color.appTextTertiary)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .shadow(
                color: vm.isValid ? Color.appPrimary.opacity(0.4) : .clear,
                radius: 12, y: 4
            )
        }
        .disabled(vm.isSaving || !vm.isValid)
        .padding(.horizontal, 16)
        .animation(.snappy, value: vm.isValid)
    }

    private var allEmpty: Bool {
        vm.p1.isEmpty && vm.p2.isEmpty && vm.p3.isEmpty && vm.p4.isEmpty
    }

    private func bindingForPoints(_ player: Int) -> Binding<String> {
        switch player {
        case 1: return $vm.p1
        case 2: return $vm.p2
        case 3: return $vm.p3
        case 4: return $vm.p4
        default: return .constant("")
        }
    }

    private func bindingForBaraj(_ player: Int) -> Binding<Bool> {
        switch player {
        case 1: return $vm.barajP1
        case 2: return $vm.barajP2
        case 3: return $vm.barajP3
        case 4: return $vm.barajP4
        default: return .constant(false)
        }
    }
}

// MARK: - OkeyPlayerScoreRow

struct OkeyPlayerScoreRow: View {
    let playerIndex: Int
    let playerName: String
    @Binding var points: String
    @Binding var baraj: Bool
    let finished: Bool
    let showDouble: Bool
    let isDouble: Bool
    let multiplier: Int
    let canNotOpen: Bool
    let computedNet: Int
    var isDealer: Bool = false
    let onToggleFinished: () -> Void
    let onToggleDouble: () -> Void
    let onNotOpen: () -> Void

    @FocusState private var focused: Bool

    private var netColor: Color {
        if computedNet < 0 { return Color.appSuccess }
        if computedNet > 150 { return Color.appDanger }
        return Color.appTextSecondary
    }

    private func pillButton(title: String, icon: String, active: Bool, color: Color,
                            action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy) { action() }
        } label: {
            HStack(spacing: 3) {
                Image(systemName: active && icon != "2.circle" && icon != "xmark.circle" ? "\(icon).fill" : icon)
                    .font(.system(size: 11))
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(active ? Color.white : color)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 4)
            .padding(.vertical, 9)
            .background(active ? color : color.opacity(0.08))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(active ? Color.clear : color.opacity(0.35), lineWidth: 1))
            .shadow(color: active ? color.opacity(0.3) : .clear, radius: 6)
        }
        .buttonStyle(.plain)
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                ZStack(alignment: .topTrailing) {
                    PlayerAvatarView(name: playerName, size: 40)
                    if isDealer {
                        Image(systemName: "suit.club.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color.appGold)
                            .padding(3)
                            .background(Color.appCard)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.appGold.opacity(0.5), lineWidth: 1))
                            .offset(x: 4, y: -4)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text(playerName)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.appTextPrimary)
                            .lineLimit(1)
                        if isDealer {
                            Text("Krupiye")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Color.appGold)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.appGold.opacity(0.15))
                                .clipShape(Capsule())
                        }
                    }
                    HStack(spacing: 3) {
                        Image(systemName: "equal.circle")
                            .font(.system(size: 9))
                            .foregroundStyle(netColor.opacity(0.8))
                        Text("Net: \(computedNet > 0 ? "+" : "")\(computedNet)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(netColor)
                            .contentTransition(.numericText())
                            .animation(.snappy, value: computedNet)
                    }
                }

                Spacer()

                VStack(spacing: 3) {
                    TextField("0", text: $points)
                        .keyboardType(.numberPad)
                        .focused($focused)
                        .multilineTextAlignment(.center)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.appTextPrimary)
                        .frame(width: 78, height: 50)
                        .background(focused ? Color.appPrimary.opacity(0.12) : Color.appBg)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(
                                    focused ? Color.appPrimary : Color.appCardBorder,
                                    lineWidth: focused ? 2 : 1.5
                                )
                        )
                        .shadow(color: focused ? Color.appPrimary.opacity(0.25) : .clear, radius: 6)
                        .animation(.snappy, value: focused)

                    Text("puan")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.appTextTertiary)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                if baraj || finished || multiplier > 1 {
                    HStack(spacing: 5) {
                        if baraj {
                            HStack(spacing: 3) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.system(size: 9))
                                Text("−100")
                                    .font(.system(size: 11, weight: .bold))
                            }
                            .foregroundStyle(Color.appDanger)
                        }
                        if finished {
                            HStack(spacing: 3) {
                                Image(systemName: "flag.fill")
                                    .font(.system(size: 9))
                                Text("−100")
                                    .font(.system(size: 11, weight: .bold))
                            }
                            .foregroundStyle(Color.appSuccess)
                        }
                        if multiplier > 1 {
                            Text("puan ×\(multiplier)")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Color.appGold)
                        }
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Color.appBg)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .transition(.scale.combined(with: .opacity))
                }

                HStack(spacing: 6) {
                if canNotOpen {
                    let active = points == "200"
                    pillButton(title: "Açamadı", icon: "xmark.circle", active: active,
                               color: Color.appTextSecondary, action: onNotOpen)
                }

                if showDouble {
                    pillButton(title: "Çift", icon: "2.circle", active: isDouble,
                               color: Color.appGold, action: onToggleDouble)
                }

                pillButton(title: "Baraj", icon: "exclamationmark.triangle", active: baraj,
                           color: Color.appDanger) { baraj.toggle() }

                pillButton(title: "Bitirdi", icon: "flag", active: finished,
                           color: Color.appSuccess, action: onToggleFinished)
                }
            }
            .animation(.snappy, value: baraj)
            .animation(.snappy, value: finished)
            .animation(.snappy, value: isDouble)
        }
        .padding(14)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.lg)
                .stroke(
                    focused ? Color.appPrimary.opacity(0.45) : Color.appCardBorder,
                    lineWidth: focused ? 1.5 : 1
                )
        )
        .shadow(color: focused ? Color.appPrimary.opacity(0.12) : .clear, radius: 8, y: 3)
        .animation(.snappy, value: focused)
        .padding(.horizontal, 16)
        .contentShape(Rectangle())
        .onTapGesture { focused = true }
    }
}

// MARK: - HandEntryViewModel

@MainActor
class HandEntryViewModel: ObservableObject {
    let game: Game

    @Published var p1 = ""
    @Published var p2 = ""
    @Published var p3 = ""
    @Published var p4 = ""

    @Published var barajP1 = false
    @Published var barajP2 = false
    @Published var barajP3 = false
    @Published var barajP4 = false

    @Published var finishedP1 = false
    @Published var finishedP2 = false
    @Published var finishedP3 = false
    @Published var finishedP4 = false

    @Published var doubleP1 = false
    @Published var doubleP2 = false
    @Published var doubleP3 = false
    @Published var doubleP4 = false

    /// Team that finished in an old hand saved before per-player finishing existed (0 none, 1 = A, 2 = B)
    private var legacyTeamFinished = 0
    @Published var isSaving = false
    @Published var errorMessage: String?
    private var existingHandId: Int?

    init(game: Game, existingHand: Hand?) {
        self.game = game
        if let h = existingHand { existingHandId = h.id; populateFromHand(h) }
    }

    func populateFromHand(_ h: Hand) {
        p1 = String(h.p1Points)
        p2 = String(h.p2Points)
        p3 = String(h.p3Points)
        p4 = String(h.p4Points)

        barajP1 = h.barajP1 == 1
        barajP2 = h.barajP2 == 1
        barajP3 = h.barajP3 == 1
        barajP4 = h.barajP4 == 1

        finishedP1 = h.finishedP1 == 1
        finishedP2 = h.finishedP2 == 1
        finishedP3 = h.finishedP3 == 1
        finishedP4 = h.finishedP4 == 1

        doubleP1 = h.doubleP1 == 1
        doubleP2 = h.doubleP2 == 1
        doubleP3 = h.doubleP3 == 1
        doubleP4 = h.doubleP4 == 1

        if game.mode == .team && !(finishedP1 || finishedP2 || finishedP3 || finishedP4) {
            if h.teamAFinished == 1      { legacyTeamFinished = 1 }
            else if h.teamBFinished == 1 { legacyTeamFinished = 2 }
        }
    }

    // MARK: Per-player accessors

    func isFinished(_ player: Int) -> Bool {
        [finishedP1, finishedP2, finishedP3, finishedP4][player - 1]
    }

    func isDouble(_ player: Int) -> Bool {
        [doubleP1, doubleP2, doubleP3, doubleP4][player - 1]
    }

    /// Only one player can finish a hand: finishing clears everyone else.
    func setFinished(_ player: Int, _ value: Bool) {
        finishedP1 = false; finishedP2 = false; finishedP3 = false; finishedP4 = false
        legacyTeamFinished = 0
        guard value else { return }
        switch player {
        case 1: finishedP1 = true
        case 2: finishedP2 = true
        case 3: finishedP3 = true
        default: finishedP4 = true
        }
    }

    func setDouble(_ player: Int, _ value: Bool) {
        switch player {
        case 1: doubleP1 = value
        case 2: doubleP2 = value
        case 3: doubleP3 = value
        default: doubleP4 = value
        }
    }

    /// Whether the hand was finished by this player's side (their team in team mode, themselves in solo).
    /// "Açamadı" is not available for the finishing side.
    func sideHasFinisher(_ player: Int) -> Bool {
        if game.mode == .team {
            let team = player <= 2 ? [1, 2] : [3, 4]
            if team.contains(where: isFinished) { return true }
            return legacyTeamFinished == (player <= 2 ? 1 : 2)
        }
        return isFinished(player)
    }

    /// "Açamadı" fills in 200 points; tapping again clears it.
    func toggleNotOpen(_ player: Int) {
        let isSet = pointsString(player) == "200"
        setPoints(player, isSet ? "" : "200")
    }

    private func pointsString(_ player: Int) -> String {
        [p1, p2, p3, p4][player - 1].trimmingCharacters(in: .whitespaces)
    }

    private func setPoints(_ player: Int, _ v: String) {
        switch player {
        case 1: p1 = v
        case 2: p2 = v
        case 3: p3 = v
        default: p4 = v
        }
    }

    // MARK: Scoring

    func multiplier(for player: Int) -> Int {
        guard game.mode == .team else { return 1 }
        return GameLogicService.teamMultiplier(
            player: player,
            double: [doubleP1, doubleP2, doubleP3, doubleP4],
            finished: [finishedP1, finishedP2, finishedP3, finishedP4])
    }

    var isValid: Bool {
        let count = game.activePlayerCount
        let players = [p1, p2, p3, p4].prefix(count)
        // Empty string → 0, valid. Non-empty must be a parseable integer.
        return players.allSatisfy { s in
            let trimmed = s.trimmingCharacters(in: .whitespaces)
            return trimmed.isEmpty || Int(trimmed) != nil
        }
    }

    private func pts(_ s: String) -> Int {
        Int(s.trimmingCharacters(in: .whitespaces)) ?? 0
    }

    func computedNet(for player: Int) -> Int {
        let raw: Int
        let baraj: Bool
        switch player {
        case 1: raw = pts(p1); baraj = barajP1
        case 2: raw = pts(p2); baraj = barajP2
        case 3: raw = pts(p3); baraj = barajP3
        case 4: raw = pts(p4); baraj = barajP4
        default: return 0
        }
        return GameLogicService.soloHandScore(
            raw: raw * multiplier(for: player), baraj: baraj, finished: isFinished(player))
    }

    private var teamAFinishedFlag: Int {
        if finishedP1 || finishedP2 { return 1 }
        if finishedP3 || finishedP4 { return 0 }
        return legacyTeamFinished == 1 ? 1 : 0
    }

    private var teamBFinishedFlag: Int {
        if finishedP3 || finishedP4 { return 1 }
        if finishedP1 || finishedP2 { return 0 }
        return legacyTeamFinished == 2 ? 1 : 0
    }

    func save(handNo: Int, groupId: Int) async -> Bool {
        isSaving = true
        defer { isSaving = false }
        errorMessage = nil

        let team = game.mode == .team
        var body: [String: Any] = [
            "game_id": game.id,
            "hand_no": handNo,
            "p1_points": pts(p1),
            "p2_points": pts(p2),
            "p3_points": pts(p3),
            "p4_points": pts(p4),
            "baraj_p1": barajP1 ? 1 : 0,
            "baraj_p2": barajP2 ? 1 : 0,
            "baraj_p3": barajP3 ? 1 : 0,
            "baraj_p4": barajP4 ? 1 : 0,
            "finished_p1": finishedP1 ? 1 : 0,
            "finished_p2": finishedP2 ? 1 : 0,
            "finished_p3": finishedP3 ? 1 : 0,
            "finished_p4": finishedP4 ? 1 : 0,
            "double_p1": team && doubleP1 ? 1 : 0,
            "double_p2": team && doubleP2 ? 1 : 0,
            "double_p3": team && doubleP3 ? 1 : 0,
            "double_p4": team && doubleP4 ? 1 : 0,
            "teamA_finished": team ? teamAFinishedFlag : 0,
            "teamB_finished": team ? teamBFinishedFlag : 0
        ]
        if let id = existingHandId { body["id"] = id }

        do {
            let _: MessageResponse = try await APIClient.shared.request(
                existingHandId == nil ? "hands/create" : "hands/update",
                method: "POST",
                body: body
            )
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
