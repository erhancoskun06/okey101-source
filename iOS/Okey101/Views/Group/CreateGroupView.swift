import SwiftUI

// MARK: - Create Group View

struct CreateGroupView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var vm = CreateGroupViewModel()
    @FocusState private var focusedField: Field?
    @State private var step = 0  // 0 = mode selection, 1 = name/team

    private enum Field { case name, teamA, teamB }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()

                if let created = vm.createdGroup {
                    InviteCodeSuccessView(group: created) { dismiss() }
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .opacity
                        ))
                } else if step == 0 {
                    modeSelectionStep
                        .transition(.asymmetric(
                            insertion: .opacity,
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                } else {
                    nameStep
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                }
            }
            .animation(.spring(response: 0.45, dampingFraction: 0.75), value: vm.createdGroup != nil)
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: step)
            .navigationTitle(vm.createdGroup == nil ? "Yeni Grup" : "Grup Oluşturuldu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if vm.createdGroup == nil {
                    ToolbarItem(placement: .cancellationAction) {
                        if step == 0 {
                            Button("İptal") { dismiss() }
                                .foregroundStyle(Color.appTextSecondary)
                        } else {
                            Button { step = 0 } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "chevron.left")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text("Geri")
                                }
                                .foregroundStyle(Color.appTextSecondary)
                            }
                        }
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackgroundCompat(Color.appBg)
    }

    // MARK: - Step 0: Mode Selection

    private var modeSelectionStep: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 28) {
                    VStack(spacing: 8) {
                        Text("Nasıl oynamak istiyorsunuz?")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(Color.appTextPrimary)
                            .multilineTextAlignment(.center)
                        Text("Bu grupta oyunlar hep bu modda oynanacak")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.appTextSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 16)

                    VStack(spacing: 12) {
                        modeCard(mode: .team,
                                 title: "Eşli",
                                 subtitle: "2 Takım • 4 Oyuncu",
                                 icon: "person.2.fill")
                        modeCard(mode: .solo3,
                                 title: "Tekli — 3 Kişi",
                                 subtitle: "Bireysel • 3 oyuncu, krupiye 4'lü döner",
                                 icon: "person.3.fill")
                        modeCard(mode: .solo4,
                                 title: "Tekli — 4 Kişi",
                                 subtitle: "Bireysel • 4 Oyuncu",
                                 icon: "person.3.fill")
                    }

                    HStack(spacing: 10) {
                        Image(systemName: modeIcon)
                            .foregroundStyle(Color.appPrimary)
                        Text(modeDescription)
                            .font(.system(size: 13))
                            .foregroundStyle(Color.appTextSecondary)
                    }
                    .padding(16)
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appCardBorder, lineWidth: 1))
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 24)
                .animation(.spring(response: 0.35, dampingFraction: 0.8), value: vm.selectedMode)
            }

            VStack(spacing: 0) {
                AppDivider()
                Button { step = 1 } label: {
                    HStack(spacing: 10) {
                        Text("Devam")
                            .font(.system(size: 16, weight: .semibold))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .foregroundStyle(.white)
                    .background(LinearGradient(colors: [Color.appPrimary, Color.appPrimaryLight],
                                               startPoint: .leading, endPoint: .trailing))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(color: Color.appPrimary.opacity(0.35), radius: 10, y: 4)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
                .padding(.bottom, 8)
            }
            .background(Color.appBg)
        }
    }

    private var modeIcon: String {
        switch vm.selectedMode {
        case .team: return "person.2.fill"
        case .solo3, .solo4: return "person.3.fill"
        }
    }

    private var modeDescription: String {
        switch vm.selectedMode {
        case .team:
            return "Eşli Oyun: İki takım halinde oynanır. Her takımda 2 oyuncu bulunur. Takım skorları toplanır ve en az puana sahip takım kazanır."
        case .solo3:
            return "Tekli — 3 Kişi: 3 oyuncu bireysel oynar. Masada 4 oyuncu yeri vardır; krupiye dönüşümlü olarak 4'lü döner. En az puana sahip oyuncu kazanır."
        case .solo4:
            return "Tekli — 4 Kişi: 4 oyuncu bireysel olarak yarışır. Her oyuncu kendi skorunu takip eder ve en az puana sahip oyuncu kazanır."
        }
    }

    @ViewBuilder
    private func modeCard(mode: GroupMode, title: String, subtitle: String, icon: String) -> some View {
        let isSelected = vm.selectedMode == mode
        Button { vm.selectedMode = mode } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isSelected
                              ? LinearGradient(colors: [Color.appPrimary, Color.appPrimaryLight], startPoint: .topLeading, endPoint: .bottomTrailing)
                              : LinearGradient(colors: [Color.appSurface, Color.appSurface], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 48, height: 48)
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(isSelected ? .white : Color.appTextTertiary)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.appTextPrimary)
                    Text(subtitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(isSelected ? Color.appPrimary : Color.appTextSecondary)
                }
                Spacer()
                ZStack {
                    Circle()
                        .stroke(isSelected ? Color.appPrimary : Color.appCardBorder, lineWidth: 1.5)
                        .frame(width: 22, height: 22)
                    if isSelected {
                        Circle().fill(Color.appPrimary).frame(width: 22, height: 22)
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Color.appCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.appPrimary : Color.appCardBorder,
                            lineWidth: isSelected ? 2 : 1)
            )
            .shadow(color: isSelected ? Color.appPrimary.opacity(0.18) : Color.clear, radius: 8, y: 3)
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
    }

    // MARK: - Step 1: Name & Teams

    private var nameStep: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 28) {
                    // Icon header
                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(Color.appPrimary.opacity(0.12))
                                .frame(width: 72, height: 72)

                            LinearGradient(
                                colors: [Color.appPrimary, Color.appPrimaryLight],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            )
                            .clipShape(Circle())
                            .frame(width: 56, height: 56)
                            .shadow(color: Color.appPrimary.opacity(0.4), radius: 10, y: 4)
                            .overlay(
                                Image(systemName: vm.selectedMode == .team ? "person.2.fill" : "person.3.fill")
                                    .font(.system(size: 22))
                                    .foregroundStyle(.white)
                            )
                        }

                        VStack(spacing: 4) {
                            Text("Grubu adlandır")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(Color.appTextPrimary)
                            Text(vm.selectedMode == .team ? "Eşli oyun • Arkadaşların bu ismi görecek" : "Tekli oyun • Arkadaşların bu ismi görecek")
                                .font(.system(size: 14))
                                .foregroundStyle(Color.appTextSecondary)
                        }
                    }
                    .padding(.top, 8)

                    // Group name field
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Grup Adı")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.appTextSecondary)
                            .textCase(.uppercase)
                            .tracking(0.5)

                        HStack(spacing: 12) {
                            Image(systemName: "person.2.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(focusedField == .name ? Color.appPrimary : Color.appTextTertiary)
                                .animation(.snappy, value: focusedField)

                            TextField("örn: Salı Gecesi Okeyçiler", text: $vm.groupName)
                                .font(.system(size: 17, weight: .medium))
                                .foregroundStyle(Color.appTextPrimary)
                                .tint(Color.appPrimary)
                                .textInputAutocapitalization(.words)
                                .autocorrectionDisabled()
                                .submitLabel(.next)
                                .focused($focusedField, equals: .name)
                                .onSubmit { focusedField = .teamA }

                            // Character count
                            if !vm.groupName.isEmpty {
                                Text("\(vm.groupName.count)/30")
                                    .font(.system(size: 12))
                                    .foregroundStyle(vm.groupName.count > 30 ? Color.appDanger : Color.appTextTertiary)
                                    .animation(.snappy, value: vm.groupName.count)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 16)
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(
                                    focusedField == .name ? Color.appPrimary.opacity(0.7) : Color.appCardBorder,
                                    lineWidth: focusedField == .name ? 1.5 : 1
                                )
                                .animation(.snappy, value: focusedField)
                        )
                    }

                    // Team names section — only for team mode
                    if vm.selectedMode == .team {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Takım İsimleri")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.appTextSecondary)
                                .textCase(.uppercase)
                                .tracking(0.5)

                            Text("Bir kez belirlenir, sonra değiştirilemez. Eşli oyunlarda hep bu isimler gelir.")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.appTextTertiary)

                            teamField(placeholder: "A Takımı (örn: Coşkunlar)", text: $vm.teamAName, field: .teamA, accent: Color.teamA)
                            teamField(placeholder: "B Takımı (örn: Orhanlar)", text: $vm.teamBName, field: .teamB, accent: Color.teamB)
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    // Error message
                    if let error = vm.errorMessage {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(Color.appDanger)
                            Text(error)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color.appDanger)
                            Spacer()
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.appDanger.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.appDanger.opacity(0.3), lineWidth: 1)
                        )
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 24)
            }

            // Bottom create button
            VStack(spacing: 0) {
                AppDivider()

                Button {
                    let impact = UIImpactFeedbackGenerator(style: .medium)
                    impact.impactOccurred()
                    Task { await vm.create() }
                } label: {
                    HStack(spacing: 10) {
                        if vm.isLoading {
                            ProgressView()
                                .progressViewStyle(.circular)
                                .tint(.white)
                                .scaleEffect(0.85)
                        } else {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 16))
                            Text("Grubu Oluştur")
                                .font(.system(size: 16, weight: .semibold))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .foregroundStyle(.white)
                    .background(
                        LinearGradient(
                            colors: [Color.appPrimary, Color.appPrimaryLight],
                            startPoint: .leading, endPoint: .trailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(color: Color.appPrimary.opacity(0.35), radius: 10, y: 4)
                }
                .disabled(vm.isLoading || !vm.canSubmit)
                .opacity(vm.canSubmit ? 1.0 : 0.5)
                .animation(.snappy, value: vm.canSubmit)
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
                .padding(.bottom, 8)
            }
            .background(Color.appBg)
        }
        .onAppear { }
    }

    @ViewBuilder
    private func teamField(placeholder: String, text: Binding<String>, field: Field, accent: Color) -> some View {
        let isFocused = focusedField == field
        HStack(spacing: 12) {
            Circle()
                .fill(accent)
                .frame(width: 10, height: 10)
            TextField(placeholder, text: text)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Color.appTextPrimary)
                .tint(Color.appPrimary)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(field == .teamA ? .next : .go)
                .focused($focusedField, equals: field)
                .onSubmit {
                    if field == .teamA { focusedField = .teamB }
                    else { Task { await vm.create() } }
                }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(
                    isFocused ? accent.opacity(0.7) : Color.appCardBorder,
                    lineWidth: isFocused ? 1.5 : 1
                )
                .animation(.snappy, value: focusedField)
        )
    }
}

// MARK: - Invite Code Success View

struct InviteCodeSuccessView: View {
    let group: AppGroup
    let onDismiss: () -> Void

    @State private var codeCopied = false
    @State private var codeScale: CGFloat = 0.8
    @State private var codeOpacity: Double = 0
    @State private var checkmarkScale: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 32) {
                    // Success animation header
                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(Color.appSuccess.opacity(0.12))
                                .frame(width: 88, height: 88)
                                .blur(radius: 8)

                            Circle()
                                .fill(Color.appSuccess.opacity(0.15))
                                .frame(width: 72, height: 72)

                            Image(systemName: "checkmark")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundStyle(Color.appSuccess)
                                .scaleEffect(checkmarkScale)
                        }
                        .onAppear {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.6).delay(0.1)) {
                                checkmarkScale = 1.0
                            }
                        }

                        VStack(spacing: 4) {
                            Text("\(group.name)")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(Color.appTextPrimary)
                                .multilineTextAlignment(.center)
                            Text("oluşturuldu!")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(Color.appSuccess)
                        }

                        Text("Arkadaşlarını davet etmek için\nbu kodu paylaş")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.appTextSecondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)
                    }
                    .padding(.top, 8)

                    // Invite code card
                    VStack(spacing: 16) {
                        Text("Davet Kodu")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.appTextSecondary)
                            .textCase(.uppercase)
                            .tracking(1)

                        // Big code display
                        ZStack {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.appSurface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(
                                            LinearGradient(
                                                colors: [Color.appPrimary.opacity(0.6), Color.appPrimaryLight.opacity(0.3)],
                                                startPoint: .topLeading, endPoint: .bottomTrailing
                                            ),
                                            lineWidth: 1.5
                                        )
                                )

                            VStack(spacing: 6) {
                                Text(group.inviteCode)
                                    .font(.system(size: 36, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color.appTextPrimary)
                                    .tracking(4)

                                if codeCopied {
                                    Label("Kopyalandı!", systemImage: "checkmark.circle.fill")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(Color.appSuccess)
                                        .transition(.scale.combined(with: .opacity))
                                }
                            }
                            .padding(.vertical, 24)
                            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: codeCopied)
                        }
                        .scaleEffect(codeScale)
                        .opacity(codeOpacity)
                        .onAppear {
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.65).delay(0.25)) {
                                codeScale = 1.0
                                codeOpacity = 1.0
                            }
                        }

                        // Action buttons
                        HStack(spacing: 12) {
                            // Copy button
                            Button {
                                UIPasteboard.general.string = group.inviteCode
                                let impact = UIImpactFeedbackGenerator(style: .light)
                                impact.impactOccurred()
                                withAnimation { codeCopied = true }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                    withAnimation { codeCopied = false }
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: codeCopied ? "checkmark" : "doc.on.doc.fill")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text(codeCopied ? "Kopyalandı" : "Kopyala")
                                        .font(.system(size: 14, weight: .semibold))
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .foregroundStyle(codeCopied ? Color.appSuccess : Color.appPrimary)
                                .background((codeCopied ? Color.appSuccess : Color.appPrimary).opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(
                                            (codeCopied ? Color.appSuccess : Color.appPrimary).opacity(0.4),
                                            lineWidth: 1
                                        )
                                )
                                .animation(.snappy, value: codeCopied)
                            }

                            // Share button
                            ShareLink(
                                item: "Okey 101 grubuna katıl! Kod: \(group.inviteCode)\n\nUygulamamı indir ve bu kodu kullan."
                            ) {
                                HStack(spacing: 8) {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text("Paylaş")
                                        .font(.system(size: 14, weight: .semibold))
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .foregroundStyle(Color.appAccent)
                                .background(Color.appAccent.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.appAccent.opacity(0.4), lineWidth: 1)
                                )
                            }
                        }
                    }
                    .padding(20)
                    .background(Color.appCard)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.appCardBorder, lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.2), radius: 16, y: 6)
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 24)
            }

            // Dismiss button
            VStack(spacing: 0) {
                AppDivider()
                Button(action: onDismiss) {
                    Text("Tamam")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .foregroundStyle(.white)
                        .background(
                            LinearGradient(
                                colors: [Color.appPrimary, Color.appPrimaryLight],
                                startPoint: .leading, endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .shadow(color: Color.appPrimary.opacity(0.35), radius: 10, y: 4)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
                .padding(.bottom, 8)
            }
            .background(Color.appBg)
        }
    }
}

// MARK: - View Model

@MainActor
class CreateGroupViewModel: ObservableObject {
    @Published var selectedMode: GroupMode = .team
    @Published var groupName = ""
    @Published var teamAName = ""
    @Published var teamBName = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var createdGroup: AppGroup?

    var canSubmit: Bool {
        let name = groupName.trimmingCharacters(in: .whitespaces)
        guard name.count >= 2, name.count <= 30 else { return false }
        if selectedMode == .team {
            let tA = teamAName.trimmingCharacters(in: .whitespaces)
            let tB = teamBName.trimmingCharacters(in: .whitespaces)
            return tA.count >= 2 && tB.count >= 2 && tA.lowercased() != tB.lowercased()
        }
        return true
    }

    func create() async {
        let trimmed = groupName.trimmingCharacters(in: .whitespaces)
        guard trimmed.count >= 2 else {
            withAnimation { errorMessage = "Grup adı en az 2 karakter olmalı" }
            return
        }
        guard trimmed.count <= 30 else {
            withAnimation { errorMessage = "Grup adı en fazla 30 karakter olabilir" }
            return
        }

        var body: [String: Any] = ["name": trimmed, "mode": selectedMode.rawValue]

        if selectedMode == .team {
            let tA = teamAName.trimmingCharacters(in: .whitespaces)
            let tB = teamBName.trimmingCharacters(in: .whitespaces)
            guard tA.count >= 2, tB.count >= 2 else {
                withAnimation { errorMessage = "Takım isimleri en az 2 karakter olmalı" }
                return
            }
            guard tA.lowercased() != tB.lowercased() else {
                withAnimation { errorMessage = "Takım isimleri farklı olmalı" }
                return
            }
            body["team_a_name"] = tA
            body["team_b_name"] = tB
        }

        isLoading = true
        errorMessage = nil

        do {
            let group: AppGroup = try await APIClient.shared.request(
                "groups/create",
                method: "POST",
                body: body
            )
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) {
                createdGroup = group
            }
        } catch {
            withAnimation { errorMessage = error.localizedDescription }
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.error)
        }

        isLoading = false
    }
}

// MARK: - Preview

#Preview {
    CreateGroupView()
}
