import SwiftUI

// MARK: - Join Group View

struct JoinGroupView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var vm = JoinGroupViewModel()
    @FocusState private var fieldFocused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()

                VStack(spacing: 0) {
                    ScrollView {
                        VStack(spacing: 32) {
                            // Header
                            headerSection

                            // Code input card
                            codeInputSection

                            // Helper text
                            helperText
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 16)
                        .padding(.bottom, 24)
                    }

                    // Bottom join button
                    bottomButton
                }

                // Success overlay
                if vm.joinSuccess {
                    successOverlay
                }
            }
            .navigationTitle("Gruba Katıl")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                        .foregroundStyle(Color.appTextSecondary)
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    fieldFocused = true
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .presentationBackgroundCompat(Color.appBg)
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.appAccent.opacity(0.12))
                    .frame(width: 72, height: 72)

                LinearGradient(
                    colors: [Color.appAccent, Color.appAccent],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                .clipShape(Circle())
                .frame(width: 56, height: 56)
                .shadow(color: Color.appAccent.opacity(0.4), radius: 10, y: 4)
                .overlay(
                    Image(systemName: "key.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(.white)
                )
            }

            VStack(spacing: 4) {
                Text("Davet kodunu gir")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Color.appTextPrimary)
                Text("Grup sahibinin paylaştığı kodu yaz")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.appTextSecondary)
            }
        }
    }

    // MARK: - Code Input

    private var codeInputSection: some View {
        VStack(spacing: 16) {
            // Code field
            VStack(spacing: 12) {
                Text("Davet Kodu")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.appTextSecondary)
                    .textCase(.uppercase)
                    .tracking(0.5)

                ZStack {
                    // Shake modifier applied to the field
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.appSurface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(
                                    vm.errorMessage != nil
                                        ? Color.appDanger.opacity(0.7)
                                        : (fieldFocused ? Color.appAccent.opacity(0.7) : Color.appCardBorder),
                                    lineWidth: vm.errorMessage != nil ? 1.5 : (fieldFocused ? 1.5 : 1)
                                )
                                .animation(.snappy, value: fieldFocused)
                                .animation(.snappy, value: vm.errorMessage != nil)
                        )
                        .frame(height: 72)
                        .modifier(ShakeEffect(trigger: vm.shakeError))

                    TextField("ABC-123", text: $vm.code)
                        .font(.system(size: 28, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.appTextPrimary)
                        .tint(Color.appAccent)
                        .multilineTextAlignment(.center)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .keyboardType(.asciiCapable)
                        .submitLabel(.go)
                        .focused($fieldFocused)
                        .onChange(of: vm.code) { newValue in
                            vm.code = String(newValue.uppercased().prefix(8))
                            if vm.errorMessage != nil {
                                withAnimation { vm.errorMessage = nil }
                            }
                        }
                        .onSubmit { Task { await vm.join() } }
                        .padding(.horizontal, 20)
                }
            }

            // Error message
            if let error = vm.errorMessage {
                HStack(spacing: 8) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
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
    }

    // MARK: - Helper Text

    private var helperText: some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle")
                .font(.system(size: 13))
                .foregroundStyle(Color.appTextTertiary)
            Text("Kodu grup oluşturan kişiden al veya paylaşılan linkteki kodu kullan")
                .font(.system(size: 12))
                .foregroundStyle(Color.appTextTertiary)
                .lineSpacing(2)
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Bottom Button

    private var bottomButton: some View {
        VStack(spacing: 0) {
            AppDivider()

            Button {
                fieldFocused = false
                let impact = UIImpactFeedbackGenerator(style: .medium)
                impact.impactOccurred()
                Task { await vm.join() }
            } label: {
                HStack(spacing: 10) {
                    if vm.isLoading {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(.white)
                            .scaleEffect(0.85)
                    } else {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.system(size: 16))
                        Text("Katıl")
                            .font(.system(size: 16, weight: .semibold))
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .foregroundStyle(.white)
                .background(
                    LinearGradient(
                        colors: [Color.appAccent, Color.appAccent],
                        startPoint: .leading, endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .shadow(color: Color.appAccent.opacity(0.35), radius: 10, y: 4)
            }
            .disabled(vm.isLoading || vm.code.trimmingCharacters(in: .whitespaces).isEmpty)
            .opacity(vm.code.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1.0)
            .animation(.snappy, value: vm.code.isEmpty)
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
            .padding(.bottom, 8)
        }
        .background(Color.appBg)
    }

    // MARK: - Success Overlay

    private var successOverlay: some View {
        ZStack {
            Color.appBg.opacity(0.95).ignoresSafeArea()
            .transition(.opacity)

            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .fill(Color.appSuccess.opacity(0.15))
                        .frame(width: 96, height: 96)
                        .blur(radius: 10)

                    Circle()
                        .fill(Color.appSuccess.opacity(0.15))
                        .frame(width: 80, height: 80)

                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(Color.appSuccess)
                }

                VStack(spacing: 8) {
                    Text("Gruba katıldın!")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(Color.appTextPrimary)
                    Text("Grup sayfasına yönlendiriliyorsun...")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.appTextSecondary)
                }
            }
            .transition(.scale(scale: 0.8).combined(with: .opacity))
        }
    }
}

// MARK: - Shake Effect

struct ShakeEffect: GeometryEffect {
    var trigger: Bool
    var amount: CGFloat = 8
    var shakesPerUnit = 3
    var animatableData: CGFloat = 0

    init(trigger: Bool) {
        self.trigger = trigger
        self.animatableData = trigger ? 1 : 0
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let translation = amount * sin(animatableData * .pi * CGFloat(shakesPerUnit))
        return ProjectionTransform(CGAffineTransform(translationX: translation, y: 0))
    }
}

// MARK: - View Model

@MainActor
class JoinGroupViewModel: ObservableObject {
    @Published var code = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var shakeError = false
    @Published var joinSuccess = false

    func join() async {
        let trimmed = code.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            triggerError("Davet kodunu gir")
            return
        }
        guard trimmed.count >= 3 else {
            triggerError("Geçerli bir kod gir")
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            struct Resp: Decodable {
                let ok: Bool?
                let group: AppGroup?
            }
            let _: Resp = try await APIClient.shared.request(
                "groups/join",
                method: "POST",
                body: ["invite_code": trimmed]
            )
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)

            withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) {
                joinSuccess = true
            }
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            // Dismiss is handled by caller observing joinSuccess or via onDismiss
        } catch {
            isLoading = false
            triggerError(friendlyError(error))
        }

        isLoading = false
    }

    private func triggerError(_ message: String) {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
        withAnimation { errorMessage = message }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.4)) {
            shakeError.toggle()
        }
    }

    private func friendlyError(_ error: Error) -> String {
        let msg = error.localizedDescription.lowercased()
        if msg.contains("not found") || msg.contains("bulunamadı") {
            return "Bu kod ile bir grup bulunamadı"
        } else if msg.contains("already") || msg.contains("zaten") {
            return "Bu gruba zaten üyesin"
        }
        return "Bir hata oluştu, tekrar dene"
    }
}

// MARK: - Preview

#Preview {
    JoinGroupView()
}
