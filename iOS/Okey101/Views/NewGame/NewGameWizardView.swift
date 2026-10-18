import SwiftUI

// MARK: - NewGameWizardView

struct NewGameWizardView: View {
    let groupId: Int
    var embedded: Bool = false
    var preloadedMembers: [GroupMember] = []
    var lockedTeamAName: String? = nil
    var lockedTeamBName: String? = nil
    var lockedGroupMode: GroupMode? = nil
    var defaultP1: String? = nil
    var defaultP2: String? = nil
    var defaultP3: String? = nil
    var defaultP4: String? = nil
    var onCompleted: (() -> Void)? = nil
    @Environment(\.dismiss) var dismiss
    @StateObject private var vm = NewGameViewModel()
    @State private var currentStep: Int

    init(
        groupId: Int,
        embedded: Bool = false,
        preloadedMembers: [GroupMember] = [],
        lockedTeamAName: String? = nil,
        lockedTeamBName: String? = nil,
        lockedGroupMode: GroupMode? = nil,
        defaultP1: String? = nil,
        defaultP2: String? = nil,
        defaultP3: String? = nil,
        defaultP4: String? = nil,
        onCompleted: (() -> Void)? = nil
    ) {
        self.groupId = groupId
        self.embedded = embedded
        self.preloadedMembers = preloadedMembers
        self.lockedTeamAName = lockedTeamAName
        self.lockedTeamBName = lockedTeamBName
        self.lockedGroupMode = lockedGroupMode
        self.defaultP1 = defaultP1
        self.defaultP2 = defaultP2
        self.defaultP3 = defaultP3
        self.defaultP4 = defaultP4
        self.onCompleted = onCompleted
        // Start at the settings step (1) if the mode is locked by the group
        _currentStep = State(initialValue: lockedGroupMode != nil ? 1 : 0)
    }

    private var skipModeStep: Bool { lockedGroupMode != nil }
    private var totalSteps: Int { skipModeStep ? 2 : 3 }
    private var displayStep: Int { skipModeStep ? max(0, currentStep - 1) : currentStep }
    private var firstStep: Int { skipModeStep ? 1 : 0 }

    var body: some View {
        Group {
            if embedded {
                content
            } else {
                NavigationStack { content }
            }
        }
    }

    private var content: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()

            VStack(spacing: 0) {
                if embedded {
                    HStack {
                        Text(stepTitle)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.appTextPrimary)
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                }

                WizardProgressBar(currentStep: displayStep, totalSteps: totalSteps)
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 4)

                TabView(selection: $currentStep) {
                    if !skipModeStep {
                        ModeSelectionStep(vm: vm, onNext: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { currentStep = 1 }
                        })
                        .tag(0)
                    }

                    GameSettingsStep(
                        vm: vm,
                        hideBack: skipModeStep,
                        onNext: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { currentStep = 2 }
                        },
                        onBack: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { currentStep = 0 }
                        }
                    )
                    .tag(1)

                    PlayersSetupStep(
                        vm: vm,
                        groupId: groupId,
                        lockedTeamAName: lockedTeamAName,
                        lockedTeamBName: lockedTeamBName,
                        lockedPlayersCount: lockedGroupMode?.defaultPlayersCount,
                        onBack: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { currentStep = 1 }
                        },
                        onDone: {
                            if let cb = onCompleted { cb() } else { dismiss() }
                            // Reset to first available step for the next game
                            withAnimation { currentStep = firstStep }
                            vm.reset()
                        }
                    )
                    .tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.spring(response: 0.35, dampingFraction: 0.7), value: currentStep)
            }
        }
        .onAppear {
            syncMembers()
            vm.loadGroupDefaults(groupId: groupId)
            if let a = lockedTeamAName, !a.isEmpty { vm.teamAName = a }
            if let b = lockedTeamBName, !b.isEmpty { vm.teamBName = b }
            applyDefaultPlayerNames()
            if let gm = lockedGroupMode {
                vm.mode = gm.gameMode
                vm.playersCount = gm.defaultPlayersCount
                currentStep = 1
            }
        }
        .onChange(of: preloadedMembers.count) { _ in syncMembers() }
        // Defaults are loaded async from the parent — re-apply once they arrive
        .onChange(of: defaultP1) { _ in applyDefaultPlayerNames() }
        .onChange(of: defaultP2) { _ in applyDefaultPlayerNames() }
        .onChange(of: defaultP3) { _ in applyDefaultPlayerNames() }
        .onChange(of: defaultP4) { _ in applyDefaultPlayerNames() }
        .onChange(of: lockedTeamAName) { newVal in
            if let a = newVal, !a.isEmpty { vm.teamAName = a }
        }
        .onChange(of: lockedTeamBName) { newVal in
            if let b = newVal, !b.isEmpty { vm.teamBName = b }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !embedded {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") { dismiss() }
                        .foregroundStyle(Color.appTextSecondary)
                }
                ToolbarItem(placement: .principal) {
                    Text(stepTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.appTextPrimary)
                }
            }
        }
    }

    private func syncMembers() {
        if !preloadedMembers.isEmpty { vm.members = preloadedMembers }
    }

    // Pre-fill player slots from the most recent matching game. Only overwrites
    // slots the user hasn't typed into yet, so manual edits aren't lost when
    // the parent's games list arrives asynchronously.
    private func applyDefaultPlayerNames() {
        if vm.p1.isEmpty, let p = defaultP1, !p.isEmpty { vm.p1 = p }
        if vm.p2.isEmpty, let p = defaultP2, !p.isEmpty { vm.p2 = p }
        if vm.p3.isEmpty, let p = defaultP3, !p.isEmpty { vm.p3 = p }
        if vm.p4.isEmpty, let p = defaultP4, !p.isEmpty { vm.p4 = p }
    }

    private var stepTitle: String {
        if skipModeStep {
            return currentStep == 1 ? "Ayarlar" : "Oyuncular"
        }
        switch currentStep {
        case 0: return "Oyun Modu"
        case 1: return "Ayarlar"
        case 2: return "Oyuncular"
        default: return "Yeni Oyun"
        }
    }
}

// MARK: - WizardProgressBar

struct WizardProgressBar: View {
    let currentStep: Int
    let totalSteps: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<totalSteps, id: \.self) { i in
                RoundedRectangle(cornerRadius: 2)
                    .fill(
                        i <= currentStep
                        ? AnyShapeStyle(LinearGradient(
                            colors: [Color.appPrimary, Color.appPrimaryLight],
                            startPoint: .leading, endPoint: .trailing))
                        : AnyShapeStyle(Color.appCardBorder)
                    )
                    .frame(height: 4)
                    .animation(.spring(response: 0.35, dampingFraction: 0.7), value: currentStep)
            }
        }
    }
}

// MARK: - Step 1: ModeSelectionStep

struct ModeSelectionStep: View {
    @ObservedObject var vm: NewGameViewModel
    let onNext: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Text("Nasıl oynamak istiyorsunuz?")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Color.appTextPrimary)
                        .multilineTextAlignment(.center)
                    Text("Oyun modunu seçin")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.appTextSecondary)
                }
                .padding(.top, 24)
                .padding(.horizontal, 24)

                // Mode cards
                HStack(spacing: 14) {
                    ModeCard(
                        title: "Eşli",
                        subtitle: "2 Takım",
                        detail: "4 Oyuncu",
                        icon: "person.2.fill",
                        gradient: LinearGradient(
                            colors: [Color.appPrimary, Color.appPrimaryLight],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ),
                        isSelected: vm.mode == .team
                    ) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            vm.mode = .team
                        }
                    }

                    ModeCard(
                        title: "Tekli",
                        subtitle: "Bireysel",
                        detail: "3-4 Oyuncu",
                        icon: "person.3.fill",
                        gradient: LinearGradient(
                            colors: [Color.appPrimary, Color.appPrimaryLight],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ),
                        isSelected: vm.mode == .solo
                    ) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            vm.mode = .solo
                        }
                    }
                }
                .padding(.horizontal, 20)

                // Description card
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        Image(systemName: vm.mode == .team ? "person.2.fill" : "person.3.fill")
                            .foregroundStyle(Color.appPrimary)
                            .font(.system(size: 16))
                        Text(vm.mode == .team ? "Eşli Oyun" : "Tekli Oyun")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.appTextPrimary)
                    }
                    Text(vm.mode == .team
                         ? "İki takım halinde oynanır. Her takımda 2 oyuncu bulunur. Takım skorları toplanır ve en az puana sahip takım oyunu kazanır."
                         : "3 veya 4 oyuncu bireysel olarak yarışır. Her oyuncu kendi skorunu takip eder ve en az puana sahip oyuncu oyunu kazanır.")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.appTextSecondary)
                        .lineSpacing(4)
                }
                .padding(16)
                .background(Color.appCard)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appCardBorder, lineWidth: 1))
                .padding(.horizontal, 20)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: vm.mode)

                // Continue button
                Button(action: onNext) {
                    HStack(spacing: 8) {
                        Text("Devam")
                            .font(.system(size: 16, weight: .semibold))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(LinearGradient(
                        colors: [Color.appPrimary, Color.appPrimaryLight],
                        startPoint: .leading, endPoint: .trailing))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(color: Color.appPrimary.opacity(0.4), radius: 12, y: 4)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
        }
    }
}

struct ModeCard: View {
    let title: String
    let subtitle: String
    let detail: String
    let icon: String
    let gradient: LinearGradient
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(gradient.opacity(isSelected ? 1 : 0.15))
                        .frame(width: 64, height: 64)
                    Image(systemName: icon)
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(isSelected ? AnyShapeStyle(Color.white) : AnyShapeStyle(Color.appTextSecondary))
                }

                VStack(spacing: 4) {
                    Text(title)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color.appTextPrimary)
                    Text(detail)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(isSelected ? Color.appPrimaryLight : Color.appTextSecondary)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appTextTertiary)
                }

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.appPrimary)
                        .font(.system(size: 20))
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Circle()
                        .stroke(Color.appCardBorder, lineWidth: 1.5)
                        .frame(width: 20, height: 20)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .padding(.horizontal, 12)
            .background(Color.appCard)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(
                        isSelected
                        ? AnyShapeStyle(LinearGradient(
                            colors: [Color.appPrimary, Color.appPrimaryLight],
                            startPoint: .topLeading, endPoint: .bottomTrailing))
                        : AnyShapeStyle(Color.appCardBorder),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
            .shadow(
                color: isSelected ? Color.appPrimary.opacity(0.3) : .clear,
                radius: 16, y: 6
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Step 2: GameSettingsStep

struct GameSettingsStep: View {
    @ObservedObject var vm: NewGameViewModel
    var hideBack: Bool = false
    let onNext: () -> Void
    let onBack: () -> Void

    private let presets = [7, 9, 11, 15, 21]

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text("Oyun Ayarları")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Color.appTextPrimary)
                    Text("El sayısı ve krupiye seçin")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.appTextSecondary)
                }
                .padding(.top, 24)

                // Hand count section
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Image(systemName: "rectangle.stack.fill")
                            .foregroundStyle(Color.appPrimary)
                            .font(.system(size: 14))
                        Text("El Sayısı")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.appTextSecondary)
                            .textCase(.uppercase)
                        Spacer()
                        Text("\(vm.handLimit) El")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.appPrimaryLight)
                    }

                    // Preset pills
                    HStack(spacing: 8) {
                        ForEach(presets, id: \.self) { val in
                            Button {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                    vm.handLimit = val
                                }
                            } label: {
                                Text("\(val)")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(vm.handLimit == val ? .white : Color.appTextSecondary)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 44)
                                    .background(vm.handLimit == val
                                        ? LinearGradient(colors: [Color.appPrimary, Color.appPrimaryLight], startPoint: .topLeading, endPoint: .bottomTrailing)
                                        : LinearGradient(colors: [Color.appCardBorder, Color.appCardBorder], startPoint: .leading, endPoint: .trailing))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .shadow(color: vm.handLimit == val ? Color.appPrimary.opacity(0.35) : .clear, radius: 8, y: 3)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    AppDivider().padding(.vertical, 4)

                    // Custom stepper
                    HStack {
                        Text("Özel")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.appTextSecondary)
                        Spacer()
                        HStack(spacing: 0) {
                            Button {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                    if vm.handLimit > 1 { vm.handLimit -= 1 }
                                }
                            } label: {
                                Image(systemName: "minus")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Color.appTextSecondary)
                                    .frame(width: 40, height: 40)
                                    .background(Color.appSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .accessibilityLabel("Azalt")

                            Text("\(vm.handLimit)")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.appTextPrimary)
                                .frame(width: 52)
                                .multilineTextAlignment(.center)

                            Button {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                    if vm.handLimit < 50 { vm.handLimit += 1 }
                                }
                            } label: {
                                Image(systemName: "plus")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 40, height: 40)
                                    .background(Color.appPrimary)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .accessibilityLabel("Artır")
                        }
                    }
                }
                .padding(18)
                .background(Color.appCard)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.appCardBorder, lineWidth: 1))
                .padding(.horizontal, 20)

                // Dealer section
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Image(systemName: "suit.club.fill")
                            .foregroundStyle(Color.appGold)
                            .font(.system(size: 14))
                        Text("Başlangıç Krupiyesi")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.appTextSecondary)
                            .textCase(.uppercase)
                    }

                    let playerLabels = vm.mode == .team
                        ? ["1. Oyuncu", "2. Oyuncu", "3. Oyuncu", "4. Oyuncu"]
                        : Array(["1. Oyuncu", "2. Oyuncu", "3. Oyuncu", "4. Oyuncu"].prefix(vm.playersCount))

                    VStack(spacing: 8) {
                        ForEach(Array(playerLabels.enumerated()), id: \.offset) { idx, label in
                            Button {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                    vm.dealerStart = idx + 1
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    ZStack {
                                        Circle()
                                            .fill(vm.dealerStart == idx + 1 ? Color.appGold.opacity(0.2) : Color.appSurface)
                                            .frame(width: 36, height: 36)
                                        if vm.dealerStart == idx + 1 {
                                            Image(systemName: "suit.club.fill")
                                                .foregroundStyle(Color.appGold)
                                                .font(.system(size: 14))
                                        } else {
                                            Text("\(idx + 1)")
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundStyle(Color.appTextTertiary)
                                        }
                                    }

                                    Text(label)
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(vm.dealerStart == idx + 1 ? Color.appTextPrimary : Color.appTextSecondary)

                                    Spacer()

                                    if vm.dealerStart == idx + 1 {
                                        Text("Krupiye")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(Color.appGold)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 4)
                                            .background(Color.appGold.opacity(0.15))
                                            .clipShape(Capsule())
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(vm.dealerStart == idx + 1 ? Color.appGold.opacity(0.08) : Color.appSurface)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(
                                    vm.dealerStart == idx + 1 ? Color.appGold.opacity(0.4) : Color.clear,
                                    lineWidth: 1
                                ))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Dealer rotation direction
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Krupiye Dağıtım Yönü")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.appTextSecondary)
                            .textCase(.uppercase)
                            .padding(.top, 6)
                        HStack(spacing: 8) {
                            ForEach([("ccw", "Saat yönünün tersi", "arrow.counterclockwise"),
                                     ("cw", "Saat yönü", "arrow.clockwise")], id: \.0) { dir, title, icon in
                                Button {
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                        vm.dealerDir = dir
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: icon)
                                            .font(.system(size: 13, weight: .semibold))
                                        Text(title)
                                            .font(.system(size: 13, weight: .semibold))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .foregroundStyle(vm.dealerDir == dir ? Color.appGold : Color.appTextSecondary)
                                    .background(vm.dealerDir == dir ? Color.appGold.opacity(0.12) : Color.appSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(
                                        vm.dealerDir == dir ? Color.appGold.opacity(0.4) : Color.clear, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(18)
                .background(Color.appCard)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.appCardBorder, lineWidth: 1))
                .padding(.horizontal, 20)

                // Nav buttons
                HStack(spacing: 12) {
                    if !hideBack {
                        Button(action: onBack) {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.left")
                                    .font(.system(size: 13, weight: .semibold))
                                Text("Geri")
                                    .font(.system(size: 15, weight: .semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .foregroundStyle(Color.appTextSecondary)
                            .background(Color.appCard)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appCardBorder, lineWidth: 1))
                        }
                    }

                    Button(action: onNext) {
                        HStack(spacing: 6) {
                            Text("Devam")
                                .font(.system(size: 15, weight: .semibold))
                            Image(systemName: "arrow.right")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(LinearGradient(
                            colors: [Color.appPrimary, Color.appPrimaryLight],
                            startPoint: .leading, endPoint: .trailing))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .shadow(color: Color.appPrimary.opacity(0.4), radius: 10, y: 4)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
        }
    }
}

// MARK: - Step 3: PlayersSetupStep

struct PlayersSetupStep: View {
    @ObservedObject var vm: NewGameViewModel
    let groupId: Int
    var lockedTeamAName: String? = nil
    var lockedTeamBName: String? = nil
    var lockedPlayersCount: Int? = nil
    let onBack: () -> Void
    let onDone: () -> Void

    var body: some View {
        if vm.mode == .team {
            TeamPlayersSetup(
                vm: vm,
                groupId: groupId,
                lockedTeamAName: lockedTeamAName,
                lockedTeamBName: lockedTeamBName,
                onBack: onBack,
                onDone: onDone
            )
        } else {
            SoloPlayersSetup(vm: vm, groupId: groupId, lockedPlayersCount: lockedPlayersCount, onBack: onBack, onDone: onDone)
        }
    }
}

// MARK: - TeamPlayersSetup

struct TeamPlayersSetup: View {
    @ObservedObject var vm: NewGameViewModel
    let groupId: Int
    var lockedTeamAName: String? = nil
    var lockedTeamBName: String? = nil
    let onBack: () -> Void
    let onDone: () -> Void
    @State private var showTeamPicker = false

    private var isTeamALocked: Bool {
        if let a = lockedTeamAName, !a.isEmpty { return true }
        return false
    }
    private var isTeamBLocked: Bool {
        if let b = lockedTeamBName, !b.isEmpty { return true }
        return false
    }

    private func applyLockedNames() {
        if let a = lockedTeamAName, !a.isEmpty { vm.teamAName = a }
        if let b = lockedTeamBName, !b.isEmpty { vm.teamBName = b }
    }

    private var takenNames: Set<String> {
        Set([vm.p1, vm.p2, vm.p3, vm.p4].filter { !$0.isEmpty })
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Text("Takımları Oluşturun")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Color.appTextPrimary)
                    Text("Oyuncu isimlerini girin")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.appTextSecondary)
                }
                .padding(.top, 24)

                // Load saved team button
                if !vm.savedTeams.isEmpty {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            showTeamPicker.toggle()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "tray.and.arrow.down.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(Color.appAccent)
                            Text("Kayıtlı Takım Yükle")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Color.appAccent)
                            Spacer()
                            Image(systemName: showTeamPicker ? "chevron.up" : "chevron.down")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.appTextTertiary)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color.appAccent.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.appAccent.opacity(0.3), lineWidth: 1))
                    }
                    .padding(.horizontal, 20)

                    if showTeamPicker {
                        VStack(spacing: 6) {
                            ForEach(vm.savedTeams) { team in
                                Button {
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                        if !isTeamALocked { vm.teamAName = team.name }
                                        vm.p1 = team.p1
                                        vm.p2 = team.p2
                                        showTeamPicker = false
                                    }
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "person.2.fill")
                                            .foregroundStyle(Color.teamA)
                                            .font(.system(size: 14))
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(team.name)
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundStyle(Color.appTextPrimary)
                                            Text("\(team.p1) & \(team.p2)")
                                                .font(.system(size: 12))
                                                .foregroundStyle(Color.appTextSecondary)
                                        }
                                        Spacer()
                                        Image(systemName: "arrow.right.circle")
                                            .foregroundStyle(Color.appTextTertiary)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(Color.appSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 20)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }

                // Team A Card
                TeamInputCard(
                    teamName: $vm.teamAName,
                    p1: $vm.p1,
                    p2: $vm.p2,
                    teamColor: Color.teamA,
                    teamLabel: "Takım adı (opsiyonel)",
                    p1Placeholder: "Oyuncu 1",
                    p2Placeholder: "Oyuncu 2",
                    members: vm.members,
                    takenNames: takenNames,
                    isNameLocked: isTeamALocked
                )
                .padding(.horizontal, 20)

                // VS divider
                HStack(spacing: 12) {
                    Rectangle().fill(Color.appCardBorder).frame(height: 1)
                    Text("VS")
                        .font(.system(size: 12, weight: .black))
                        .foregroundStyle(Color.appTextTertiary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.appCard)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.appCardBorder, lineWidth: 1))
                    Rectangle().fill(Color.appCardBorder).frame(height: 1)
                }
                .padding(.horizontal, 20)

                // Team B Card
                TeamInputCard(
                    teamName: $vm.teamBName,
                    p1: $vm.p3,
                    p2: $vm.p4,
                    teamColor: Color.teamB,
                    teamLabel: "Takım adı (opsiyonel)",
                    p1Placeholder: "Oyuncu 3",
                    p2Placeholder: "Oyuncu 4",
                    members: vm.members,
                    takenNames: takenNames,
                    isNameLocked: isTeamBLocked
                )
                .padding(.horizontal, 20)

                // Seat arrangement
                SeatArrangementView(vm: vm, groupId: groupId)
                    .padding(.horizontal, 20)

                // Error
                if let error = vm.error {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(Color.appDanger)
                        Text(error)
                            .font(.system(size: 13))
                            .foregroundStyle(Color.appDanger)
                    }
                    .padding(.horizontal, 20)
                }

                // Nav buttons
                HStack(spacing: 12) {
                    Button(action: onBack) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 13, weight: .semibold))
                            Text("Geri")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .foregroundStyle(Color.appTextSecondary)
                        .background(Color.appCard)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appCardBorder, lineWidth: 1))
                    }

                    Button {
                        Task {
                            await vm.createGame(groupId: groupId)
                            if vm.createdGameId != nil { onDone() }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if vm.isCreating {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(.white)
                                    .scaleEffect(0.85)
                            } else {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 13))
                                Text("Oyunu Başlat")
                                    .font(.system(size: 15, weight: .semibold))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(vm.isTeamFormValid
                            ? LinearGradient(colors: [Color.appPrimary, Color.appPrimaryLight], startPoint: .leading, endPoint: .trailing)
                            : LinearGradient(colors: [Color.appCardBorder, Color.appCardBorder], startPoint: .leading, endPoint: .trailing))
                        .foregroundStyle(vm.isTeamFormValid ? Color.white : Color.appTextTertiary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .shadow(color: vm.isTeamFormValid ? Color.appPrimary.opacity(0.4) : .clear, radius: 10, y: 4)
                    }
                    .disabled(!vm.isTeamFormValid || vm.isCreating)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
        }
        .task {
            await vm.loadTeams()
            await vm.loadMembers(groupId: groupId)
        }
        .onAppear { applyLockedNames() }
        .onChange(of: lockedTeamAName) { _ in applyLockedNames() }
        .onChange(of: lockedTeamBName) { _ in applyLockedNames() }
    }
}

struct TeamInputCard: View {
    @Binding var teamName: String
    @Binding var p1: String
    @Binding var p2: String
    let teamColor: Color
    let teamLabel: String
    let p1Placeholder: String
    let p2Placeholder: String
    let members: [GroupMember]
    let takenNames: Set<String>
    var isNameLocked: Bool = false

    var body: some View {
        VStack(spacing: 14) {
            // Team name
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(teamColor)
                    .frame(width: 4, height: 20)
                if isNameLocked {
                    Text(teamName)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.appTextPrimary)
                    Spacer(minLength: 6)
                    Image(systemName: "lock.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(teamColor.opacity(0.85))
                } else {
                    TextField(teamLabel, text: $teamName)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.appTextPrimary)
                        .tint(teamColor)
                }
            }
            .padding(.bottom, 4)

            AppDivider()

            // Player 1
            HStack(spacing: 12) {
                Circle()
                    .fill(teamColor.opacity(0.2))
                    .frame(width: 32, height: 32)
                    .overlay(
                        Text("1")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(teamColor)
                    )
                MemberPickerField(
                    selection: $p1,
                    placeholder: p1Placeholder,
                    accentColor: teamColor,
                    members: members,
                    disabledNames: takenNames.subtracting([p1])
                )
            }

            // Player 2
            HStack(spacing: 12) {
                Circle()
                    .fill(teamColor.opacity(0.2))
                    .frame(width: 32, height: 32)
                    .overlay(
                        Text("2")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(teamColor)
                    )
                MemberPickerField(
                    selection: $p2,
                    placeholder: p2Placeholder,
                    accentColor: teamColor,
                    members: members,
                    disabledNames: takenNames.subtracting([p2])
                )
            }
        }
        .padding(18)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(teamColor.opacity(0.3), lineWidth: 1.5)
        )
        .shadow(color: teamColor.opacity(0.1), radius: 10, y: 4)
    }
}

// MARK: - SoloPlayersSetup

struct SoloPlayersSetup: View {
    @ObservedObject var vm: NewGameViewModel
    let groupId: Int
    var lockedPlayersCount: Int? = nil
    let onBack: () -> Void
    let onDone: () -> Void

    private let avatarColors: [Color] = [
        Color.teamA, Color.appPrimary, Color.teamB, Color.appSuccess
    ]

    private var takenNames: Set<String> {
        Set([vm.p1, vm.p2, vm.p3, vm.p4].filter { !$0.isEmpty })
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Text("Oyuncular")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Color.appTextPrimary)
                    Text("Kaç kişi oynuyor?")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.appTextSecondary)
                }
                .padding(.top, 24)

                // Player count selector — hidden if locked by group mode
                if lockedPlayersCount == nil {
                    HStack(spacing: 0) {
                        ForEach([3, 4], id: \.self) { count in
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    vm.playersCount = count
                                }
                            } label: {
                                VStack(spacing: 6) {
                                    Image(systemName: count == 3 ? "person.3.fill" : "person.4.fill")
                                        .font(.system(size: 20))
                                        .foregroundStyle(vm.playersCount == count ? .white : Color.appTextTertiary)
                                    Text("\(count) Oyuncu")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(vm.playersCount == count ? .white : Color.appTextSecondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(vm.playersCount == count
                                    ? LinearGradient(colors: [Color.appPrimary, Color.appPrimaryLight], startPoint: .leading, endPoint: .trailing)
                                    : LinearGradient(colors: [Color.appCard, Color.appCard], startPoint: .leading, endPoint: .trailing))
                            }
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appCardBorder, lineWidth: 1))
                    .padding(.horizontal, 20)
                }

                // Player name inputs
                VStack(spacing: 12) {
                    ForEach(1...vm.playersCount, id: \.self) { idx in
                        HStack(spacing: 12) {
                            Circle()
                                .fill(LinearGradient(
                                    colors: [avatarColors[idx - 1], avatarColors[idx - 1].opacity(0.6)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Text("\(idx)")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(.white)
                                )

                            let binding = playerBinding(for: idx)
                            MemberPickerField(
                                selection: binding,
                                placeholder: "Oyuncu \(idx)",
                                accentColor: avatarColors[idx - 1],
                                members: vm.members,
                                disabledNames: takenNames.subtracting([binding.wrappedValue])
                            )
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(Color.appSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.appCardBorder, lineWidth: 1))
                        }
                        .padding(.horizontal, 20)
                    }
                }

                // Error
                if let error = vm.error {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(Color.appDanger)
                        Text(error)
                            .font(.system(size: 13))
                            .foregroundStyle(Color.appDanger)
                    }
                    .padding(.horizontal, 20)
                }

                // Nav buttons
                HStack(spacing: 12) {
                    Button(action: onBack) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 13, weight: .semibold))
                            Text("Geri")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .foregroundStyle(Color.appTextSecondary)
                        .background(Color.appCard)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appCardBorder, lineWidth: 1))
                    }

                    Button {
                        Task {
                            await vm.createGame(groupId: groupId)
                            if vm.createdGameId != nil { onDone() }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if vm.isCreating {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(.white)
                                    .scaleEffect(0.85)
                            } else {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 13))
                                Text("Oyunu Başlat")
                                    .font(.system(size: 15, weight: .semibold))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(vm.isSoloFormValid
                            ? LinearGradient(colors: [Color.appPrimary, Color.appPrimaryLight], startPoint: .leading, endPoint: .trailing)
                            : LinearGradient(colors: [Color.appCardBorder, Color.appCardBorder], startPoint: .leading, endPoint: .trailing))
                        .foregroundStyle(vm.isSoloFormValid ? Color.white : Color.appTextTertiary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .shadow(color: vm.isSoloFormValid ? Color.appPrimary.opacity(0.4) : .clear, radius: 10, y: 4)
                    }
                    .disabled(!vm.isSoloFormValid || vm.isCreating)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
        }
        .task {
            await vm.loadTeams()
            await vm.loadMembers(groupId: groupId)
        }
    }

    private func playerBinding(for index: Int) -> Binding<String> {
        switch index {
        case 1: return $vm.p1
        case 2: return $vm.p2
        case 3: return $vm.p3
        case 4: return $vm.p4
        default: return .constant("")
        }
    }
}

// MARK: - SeatArrangementView

struct SeatArrangementView: View {
    @ObservedObject var vm: NewGameViewModel
    var groupId: Int? = nil
    @State private var savedToast = false

    private let avatarColors: [Color] = [
        Color.teamA, Color.appPrimary, Color.teamB, Color.appSuccess
    ]

    private var activeCount: Int {
        vm.mode == .team ? 4 : vm.playersCount
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "chair.lounge.fill")
                    .foregroundStyle(Color.appPrimary)
                    .font(.system(size: 14))
                Text("Oturma Düzeni")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.appTextSecondary)
                    .textCase(.uppercase)
                Spacer()
                Text(vm.mode == .team ? "Eşle yer değiştirmek için dokun" : "Sırala için dokun")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.appTextTertiary)
            }

            ZStack {
                // Table background
                let tableGrad = LinearGradient(
                    colors: [Color.appSurface, Color.appBg],
                    startPoint: .topLeading, endPoint: .bottomTrailing)
                Group {
                    if activeCount == 3 {
                        Circle().fill(tableGrad)
                            .frame(width: 170, height: 170)
                            .overlay(Circle().stroke(Color.appCardBorder, lineWidth: 1.5))
                    } else {
                        RoundedRectangle(cornerRadius: 28).fill(tableGrad)
                            .frame(width: 170, height: 170)
                            .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.appCardBorder, lineWidth: 1.5))
                    }
                }
                .shadow(color: Color.appPrimary.opacity(0.15), radius: 14)

                // Table label
                VStack(spacing: 4) {
                    Image(systemName: "circle.grid.3x3.fill")
                        .foregroundStyle(Color.appTextTertiary)
                        .font(.system(size: 18))
                    Text("Masa")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.appTextTertiary)
                }

                // Player seats — angles distributed evenly based on activeCount
                ForEach(0..<activeCount, id: \.self) { posIdx in
                    let angle = Double(posIdx) * (360.0 / Double(activeCount)) - 90.0
                    let radians = angle * .pi / 180
                    let radius: CGFloat = 130
                    let x = cos(radians) * radius
                    let y = sin(radians) * radius
                    let playerIdx = vm.seatOrder[posIdx] - 1

                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(
                                    colors: [avatarColors[playerIdx], avatarColors[playerIdx].opacity(0.6)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 56, height: 56)
                                .shadow(color: avatarColors[playerIdx].opacity(0.4), radius: 8)

                            Text(playerInitial(playerIdx))
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(.white)

                            // Dealer crown
                            if vm.seatOrder[posIdx] == vm.dealerStart {
                                Image(systemName: "suit.club.fill")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.appGold)
                                    .offset(x: 18, y: -18)
                                    .shadow(color: Color.appGold.opacity(0.6), radius: 4)
                            }
                        }

                        Text(playerShortName(playerIdx))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.appTextPrimary)
                            .lineLimit(1)
                            .frame(maxWidth: 80)
                    }
                    .offset(x: x, y: y)
                    .onTapGesture {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            rotateSeat(at: posIdx)
                        }
                    }
                }
            }
            .frame(width: 340, height: 340)
            .frame(maxWidth: .infinity)

            // Seat order legend
            HStack(spacing: 0) {
                ForEach(0..<activeCount, id: \.self) { posIdx in
                    let playerIdx = vm.seatOrder[posIdx] - 1
                    HStack(spacing: 4) {
                        Circle()
                            .fill(avatarColors[playerIdx])
                            .frame(width: 8, height: 8)
                        Text("\(posIdx + 1).")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.appTextTertiary)
                        Text(playerShortName(playerIdx))
                            .font(.system(size: 11))
                            .foregroundStyle(Color.appTextSecondary)
                    }
                    if posIdx < activeCount - 1 {
                        Spacer()
                        Image(systemName: "arrow.right")
                            .font(.system(size: 9))
                            .foregroundStyle(Color.appTextTertiary)
                        Spacer()
                    }
                }
            }
            .padding(.horizontal, 8)

            if let gid = groupId {
                Button {
                    vm.saveAsGroupDefault(groupId: gid)
                    withAnimation { savedToast = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                        withAnimation { savedToast = false }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: savedToast ? "checkmark.circle.fill" : "bookmark.fill")
                            .font(.system(size: 12))
                        Text(savedToast ? "Kaydedildi" : "Bu grup için varsayılan yap")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(savedToast ? Color.appSuccess : Color.appPrimary)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill((savedToast ? Color.appSuccess : Color.appPrimary).opacity(0.12))
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(18)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.appCardBorder, lineWidth: 1))
    }

    private func playerInitial(_ idx: Int) -> String {
        let name = playerName(idx)
        return String(name.prefix(1)).uppercased()
    }

    private func playerShortName(_ idx: Int) -> String {
        let name = playerName(idx)
        return name.isEmpty ? "Oyuncu \(idx + 1)" : String(name.prefix(7))
    }

    private func playerName(_ idx: Int) -> String {
        switch idx {
        case 0: return vm.p1.isEmpty ? "O1" : vm.p1
        case 1: return vm.p2.isEmpty ? "O2" : vm.p2
        case 2: return vm.p3.isEmpty ? "O3" : vm.p3
        case 3: return vm.p4.isEmpty ? "O4" : vm.p4
        default: return "O\(idx + 1)"
        }
    }

    private func rotateSeat(at posIdx: Int) {
        // Team mode: partners (1&2, 3&4) are fixed, tapping a seat swaps it with its partner's seat
        if vm.mode == .team {
            let partner = vm.seatOrder[posIdx] % 2 == 1 ? vm.seatOrder[posIdx] + 1 : vm.seatOrder[posIdx] - 1
            if let partnerIdx = vm.seatOrder.firstIndex(of: partner) {
                vm.seatOrder.swapAt(posIdx, partnerIdx)
            }
            return
        }
        // Cycle player in this seat position
        let currentPlayer = vm.seatOrder[posIdx]
        let nextPlayer = (currentPlayer % 4) + 1
        if !vm.seatOrder.contains(nextPlayer) {
            vm.seatOrder[posIdx] = nextPlayer
        } else {
            // Swap with the position that has the nextPlayer
            if let swapIdx = vm.seatOrder.firstIndex(of: nextPlayer) {
                vm.seatOrder.swapAt(posIdx, swapIdx)
            }
        }
    }
}

// MARK: - MemberPickerField

struct MemberPickerField: View {
    @Binding var selection: String
    let placeholder: String
    let accentColor: Color
    let members: [GroupMember]
    let disabledNames: Set<String>

    var body: some View {
        HStack(spacing: 8) {
            TextField(placeholder, text: $selection)
                .font(.system(size: 15, weight: selection.isEmpty ? .regular : .semibold))
                .foregroundStyle(selection.isEmpty ? Color.appTextTertiary : Color.appTextPrimary)
                .tint(accentColor)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.words)

            if !selection.isEmpty {
                Button {
                    selection = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.appTextTertiary)
                        .font(.system(size: 15))
                }
                .buttonStyle(.plain)
            }

            if !members.isEmpty {
                Menu {
                    Section("Grup Üyeleri") {
                        ForEach(members) { m in
                            Button {
                                selection = m.nickname
                            } label: {
                                if selection == m.nickname {
                                    Label(m.nickname, systemImage: "checkmark")
                                } else if disabledNames.contains(m.nickname) {
                                    Text("\(m.nickname) (seçili)")
                                } else {
                                    Text(m.nickname)
                                }
                            }
                            .disabled(disabledNames.contains(m.nickname) && selection != m.nickname)
                        }
                    }
                    if !selection.isEmpty {
                        Divider()
                        Button(role: .destructive) {
                            selection = ""
                        } label: {
                            Label("Temizle", systemImage: "xmark.circle")
                        }
                    }
                } label: {
                    Image(systemName: "person.badge.plus")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(accentColor)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - NewGameViewModel

@MainActor
class NewGameViewModel: ObservableObject {
    @Published var mode: GameMode = .team
    @Published var handLimit: Int = 11
    @Published var dealerStart: Int = 1
    @Published var dealerDir: String = "ccw"
    @Published var teamAName = ""
    @Published var teamBName = ""
    @Published var p1 = ""
    @Published var p2 = ""
    @Published var p3 = ""
    @Published var p4 = ""
    @Published var playersCount = 3
    @Published var seatOrder = [1, 3, 2, 4]
    @Published var savedTeams: [GameTeam] = []
    @Published var members: [GroupMember] = []
    @Published var isCreating = false
    @Published var createdGameId: Int?
    @Published var error: String?

    func reset() {
        p1 = ""; p2 = ""; p3 = ""; p4 = ""
        teamAName = ""
        teamBName = ""
        seatOrder = [1, 3, 2, 4]
        createdGameId = nil
        error = nil
        isCreating = false
    }

    var isTeamFormValid: Bool {
        !p1.trimmingCharacters(in: .whitespaces).isEmpty &&
        !p2.trimmingCharacters(in: .whitespaces).isEmpty &&
        !p3.trimmingCharacters(in: .whitespaces).isEmpty &&
        !p4.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var isSoloFormValid: Bool {
        !p1.trimmingCharacters(in: .whitespaces).isEmpty &&
        !p2.trimmingCharacters(in: .whitespaces).isEmpty &&
        (playersCount < 3 || !p3.trimmingCharacters(in: .whitespaces).isEmpty) &&
        (playersCount < 4 || !p4.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    func loadTeams() async {
        do {
            let response: ListResponse<GameTeam> = try await APIClient.shared.get("teams/list", params: [:])
            savedTeams = response.data ?? []
        } catch {
            // Silently ignore - saved teams are optional
        }
    }

    private static func defaultsKey(_ groupId: Int) -> String { "groupDefault_\(groupId)" }

    func loadGroupDefaults(groupId: Int) {
        guard let dict = UserDefaults.standard.dictionary(forKey: Self.defaultsKey(groupId)) else { return }
        if let v = dict["mode"] as? String, let m = GameMode(rawValue: v) { mode = m }
        if let v = dict["handLimit"] as? Int { handLimit = v }
        if let v = dict["dealerStart"] as? Int { dealerStart = v }
        if let v = dict["dealerDir"] as? String, v == "cw" || v == "ccw" { dealerDir = v }
        if let v = dict["teamAName"] as? String, !v.isEmpty { teamAName = v }
        if let v = dict["teamBName"] as? String, !v.isEmpty { teamBName = v }
        if let v = dict["p1"] as? String { p1 = v }
        if let v = dict["p2"] as? String { p2 = v }
        if let v = dict["p3"] as? String { p3 = v }
        if let v = dict["p4"] as? String { p4 = v }
        if let v = dict["playersCount"] as? Int { playersCount = v }
        if let v = dict["seatOrder"] as? [Int], v.count == 4 { seatOrder = v }
    }

    func saveAsGroupDefault(groupId: Int) {
        let dict: [String: Any] = [
            "mode": mode.rawValue,
            "handLimit": handLimit,
            "dealerStart": dealerStart,
            "dealerDir": dealerDir,
            "teamAName": teamAName,
            "teamBName": teamBName,
            "p1": p1, "p2": p2, "p3": p3, "p4": p4,
            "playersCount": playersCount,
            "seatOrder": seatOrder
        ]
        UserDefaults.standard.set(dict, forKey: Self.defaultsKey(groupId))
    }

    func loadMembers(groupId: Int) async {
        struct Resp: Decodable { let ok: Bool?; let members: [GroupMember] }
        do {
            let r: Resp = try await APIClient.shared.get("groups/members", params: ["group_id": String(groupId)])
            members = r.members
        } catch {
            // Silently ignore
        }
    }

    func createGame(groupId: Int) async {
        isCreating = true
        error = nil
        defer { isCreating = false }

        let finalTeamA: String = {
            let trimmed = teamAName.trimmingCharacters(in: .whitespaces)
            if !trimmed.isEmpty { return trimmed }
            let names = [p1, p2].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            return names.isEmpty ? "A Takımı" : names.joined(separator: " & ")
        }()
        let finalTeamB: String = {
            let trimmed = teamBName.trimmingCharacters(in: .whitespaces)
            if !trimmed.isEmpty { return trimmed }
            let names = [p3, p4].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            return names.isEmpty ? "B Takımı" : names.joined(separator: " & ")
        }()

        let body: [String: Any] = [
            "group_id": groupId,
            "mode": mode.rawValue,
            "players_count": mode == .team ? 4 : playersCount,
            "teamA_name": finalTeamA,
            "teamB_name": finalTeamB,
            "p1": p1,
            "p2": p2,
            "p3": p3,
            "p4": mode == .team ? p4 : (playersCount >= 4 ? p4 : ""),
            "hand_limit": handLimit,
            "dealer_start": dealerStart,
            "dealer_dir": dealerDir,
            "seat_order": seatOrder.map { String($0) }.joined(separator: ",")
        ]

        struct CreateResp: Decodable { let ok: Bool?; let id: Int?; let error: String?; let message: String? }
        do {
            let response: CreateResp = try await APIClient.shared.request("games/create", method: "POST", body: body)
            if let id = response.id {
                createdGameId = id
                UserDefaults.standard.set(seatOrder, forKey: "seat_\(id)")
            } else {
                error = response.message ?? response.error ?? "Oyun oluşturulamadı"
            }
        } catch {
            self.error = error.localizedDescription
        }
    }
}
