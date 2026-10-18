import SwiftUI
import UIKit
import StoreKit

// MARK: - Profile View

struct ProfileView: View {
    @StateObject private var vm = ProfileViewModel()
    @State private var showDeleteConfirm = false
    @State private var showReportSheet = false
    @State private var reportTargetName = ""
    @State private var isEditingNickname = false
    @FocusState private var nicknameFocused: Bool
    @State private var avatarScale: CGFloat = 0.8
    @State private var avatarOpacity: Double = 0

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()

                // Subtle top glow
                GeometryReader { geo in
                    RadialGradient(
                        colors: [Color.appPrimary.opacity(0.15), Color.clear],
                        center: .init(x: 0.5, y: 0.0),
                        startRadius: 0,
                        endRadius: geo.size.width * 0.7
                    )
                    .frame(height: geo.size.height * 0.4)
                    .ignoresSafeArea()
                }

                ScrollView {
                    VStack(spacing: 20) {
                        avatarSection
                        appearanceSection
                        accountSection
                        aboutSection
                        dangerSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 60)
                }
            }
            .navigationTitle("Profil")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        vm.logout()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                                .font(.system(size: 13, weight: .semibold))
                            Text("Çıkış")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundStyle(Color.appTextSecondary)
                    }
                }
            }
            .sheet(isPresented: $showReportSheet) {
                ReportContentSheet(targetUserId: nil, targetName: "Genel bildirim")
            }
            .alert("Hesabı Sil", isPresented: $showDeleteConfirm) {
                Button("Sil", role: .destructive) {
                    Task { await vm.deleteAccount() }
                }
                Button("İptal", role: .cancel) {}
            } message: {
                Text("Hesabınızı silmek istediğinize emin misiniz? Bu işlem geri alınamaz ve tüm verileriniz silinecek.")
            }
            .onAppear {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.65).delay(0.15)) {
                    avatarScale = 1.0
                    avatarOpacity = 1.0
                }
            }
        }
    }

    // MARK: - Avatar Section

    private var avatarSection: some View {
        VStack(spacing: 20) {
            // Avatar circle
            ZStack {
                // Outer glow
                Circle()
                    .fill(Color.appPrimary.opacity(0.2))
                    .frame(width: 100, height: 100)
                    .blur(radius: 12)

                // Avatar
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.appPrimary, Color.appPrimaryDark],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 84, height: 84)
                    .shadow(color: Color.appPrimary.opacity(0.45), radius: 16, y: 6)
                    .overlay(
                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.25), Color.white.opacity(0.05)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.5
                            )
                    )

                Text(String(vm.nickname.prefix(1)).uppercased())
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            .scaleEffect(avatarScale)
            .opacity(avatarOpacity)

            // Nickname (editable)
            VStack(spacing: 6) {
                if isEditingNickname {
                    // Editing state
                    HStack(spacing: 8) {
                        TextField("Takma adın", text: $vm.editedNickname)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(Color.appTextPrimary)
                            .tint(Color.appPrimary)
                            .multilineTextAlignment(.center)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .focused($nicknameFocused)
                            .submitLabel(.done)
                            .onSubmit { saveNickname() }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.appPrimary.opacity(0.6), lineWidth: 1.5)
                    )
                    .padding(.horizontal, 40)

                    // Save / Cancel
                    HStack(spacing: 12) {
                        Button("İptal") {
                            cancelEdit()
                        }
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.appTextSecondary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.appSurface)
                        .clipShape(Capsule())

                        Button {
                            saveNickname()
                        } label: {
                            HStack(spacing: 6) {
                                if vm.isSaving {
                                    ProgressView()
                                        .progressViewStyle(.circular)
                                        .tint(.white)
                                        .scaleEffect(0.7)
                                } else {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 12, weight: .bold))
                                }
                                Text("Kaydet")
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.appPrimary)
                            .clipShape(Capsule())
                        }
                        .disabled(vm.isSaving)
                    }
                    .transition(.opacity)
                } else {
                    // Display state
                    Button {
                        startEditing()
                    } label: {
                        HStack(spacing: 6) {
                            Text(vm.nickname)
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(Color.appTextPrimary)
                            Image(systemName: "pencil.circle.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(Color.appPrimary.opacity(0.7))
                        }
                    }

                    Text("Takma adını düzenlemek için dokun")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appTextTertiary)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: isEditingNickname)

            // Error / success message
            if let message = vm.saveMessage {
                HStack(spacing: 6) {
                    Image(systemName: vm.saveError ? "xmark.circle.fill" : "checkmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(vm.saveError ? Color.appDanger : Color.appSuccess)
                    Text(message)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(vm.saveError ? Color.appDanger : Color.appSuccess)
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 20)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.appCardBorder, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.2), radius: 16, y: 6)
    }

    // MARK: - Appearance Section

    @EnvironmentObject private var theme: ThemeManager

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Tema")

            // Color theme picker
            HStack(spacing: 10) {
                ForEach(ColorTheme.allCases) { ct in
                    Button {
                        withAnimation(.snappy) { theme.colorTheme = ct }
                    } label: {
                        VStack(spacing: 10) {
                            // Swatch preview
                            HStack(spacing: 0) {
                                ForEach(ct.swatchColors, id: \.self) { hex in
                                    Color(hex: hex)
                                }
                            }
                            .frame(height: 36)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(
                                        theme.colorTheme == ct
                                            ? Color.appPrimary
                                            : Color.appCardBorder,
                                        lineWidth: theme.colorTheme == ct ? 2 : 1
                                    )
                            )

                            HStack(spacing: 5) {
                                Image(systemName: ct.icon)
                                    .font(.system(size: 11, weight: .semibold))
                                Text(ct.label)
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            .foregroundStyle(
                                theme.colorTheme == ct
                                    ? Color.appPrimary
                                    : Color.appTextSecondary
                            )
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 8)
                        .background(
                            theme.colorTheme == ct
                                ? Color.appPrimary.opacity(0.08)
                                : Color.appCard
                        )
                        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.md)
                                .stroke(
                                    theme.colorTheme == ct
                                        ? Color.appPrimary.opacity(0.4)
                                        : Color.appCardBorder,
                                    lineWidth: theme.colorTheme == ct ? 1.5 : 1
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Light/dark/system mode (only for Obsidian — Okey Masası is always dark)
            if theme.colorTheme == .obsidian {
                HStack(spacing: 8) {
                    ForEach(ThemeMode.allCases) { mode in
                        Button {
                            withAnimation(.snappy) { theme.mode = mode }
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: mode.icon)
                                    .font(.system(size: 16, weight: .semibold))
                                Text(mode.label)
                                    .font(.system(size: 11, weight: .semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .foregroundStyle(
                                theme.mode == mode ? Color.white : Color.appTextSecondary
                            )
                            .background(
                                Group {
                                    if theme.mode == mode {
                                        LinearGradient.primaryGradient
                                    } else {
                                        Color.appCard
                                    }
                                }
                            )
                            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
                            .overlay(
                                RoundedRectangle(cornerRadius: Radius.md)
                                    .stroke(
                                        theme.mode == mode ? Color.clear : Color.appCardBorder,
                                        lineWidth: 1
                                    )
                            )
                            .shadow(
                                color: theme.mode == mode ? Color.appPrimary.opacity(0.3) : .clear,
                                radius: 10, y: 3
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    // MARK: - Account Section

    private var accountSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Hesap")

            VStack(spacing: 0) {
                NotificationToggleRow()

                AppDivider().padding(.horizontal, 16)

                // User ID row
                ProfileInfoRow(
                    icon: "person.badge.shield.checkmark.fill",
                    iconColor: Color.appAccent,
                    title: "Kullanıcı ID",
                    value: "#\(AuthService.shared.currentUser?.id ?? 0)"
                )

                AppDivider().padding(.horizontal, 16)

                // Device ID row
                ProfileInfoRow(
                    icon: "iphone",
                    iconColor: Color.appTextSecondary,
                    title: "Cihaz",
                    value: UIDevice.current.model
                )

                AppDivider().padding(.horizontal, 16)

                // Version row
                ProfileInfoRow(
                    icon: "app.badge.fill",
                    iconColor: Color.appPrimary,
                    title: "Uygulama Versiyonu",
                    value: appVersion
                )
            }
            .background(Color.appCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.appCardBorder, lineWidth: 1)
            )
        }
    }

    // MARK: - Stats Section

    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "İstatistikler")

            HStack(spacing: 12) {
                StatsCard(
                    icon: "person.3.fill",
                    iconColor: Color.appPrimary,
                    label: "Grup",
                    value: "\(vm.groupCount)"
                )
                StatsCard(
                    icon: "sportscourt.fill",
                    iconColor: Color.appAccent,
                    label: "Oyun",
                    value: "\(vm.gameCount)"
                )
                StatsCard(
                    icon: "trophy.fill",
                    iconColor: Color.appGold,
                    label: "Galibiyet",
                    value: "\(vm.winCount)"
                )
            }
        }
    }

    // MARK: - About Section

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Hakkında")

            VStack(spacing: 0) {
                Button {
                    sendSupportEmail()
                } label: {
                    ProfileLinkRow(
                        icon: "envelope.fill",
                        iconColor: Color.appPrimary,
                        title: "Destek",
                        subtitle: "erhancoskun@icloud.com"
                    )
                }
                .buttonStyle(.plain)

                AppDivider().padding(.horizontal, 16)

                Button {
                    requestAppStoreReview()
                } label: {
                    ProfileLinkRow(
                        icon: "star.fill",
                        iconColor: Color.appGold,
                        title: "App Store'da Değerlendir",
                        subtitle: nil
                    )
                }
                .buttonStyle(.plain)

                AppDivider().padding(.horizontal, 16)

                NavigationLink {
                    PrivacyPolicyView()
                } label: {
                    ProfileLinkRow(
                        icon: "lock.shield.fill",
                        iconColor: Color.appAccent,
                        title: "Gizlilik Politikası",
                        subtitle: nil
                    )
                }

                AppDivider().padding(.horizontal, 16)

                NavigationLink {
                    TermsOfServiceView()
                } label: {
                    ProfileLinkRow(
                        icon: "doc.text.fill",
                        iconColor: Color.appTextSecondary,
                        title: "Hizmet Şartları",
                        subtitle: nil
                    )
                }

                AppDivider().padding(.horizontal, 16)

                NavigationLink {
                    BlockedUsersView()
                } label: {
                    ProfileLinkRow(
                        icon: "hand.raised.fill",
                        iconColor: Color.softWarn,
                        title: "Engellenenler",
                        subtitle: nil
                    )
                }

                AppDivider().padding(.horizontal, 16)

                Button {
                    showReportSheet = true
                } label: {
                    ProfileLinkRow(
                        icon: "exclamationmark.bubble.fill",
                        iconColor: Color.softWarn,
                        title: "İçerik / Kullanıcı Bildir",
                        subtitle: nil
                    )
                }
                .buttonStyle(.plain)
            }
            .background(Color.appCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.appCardBorder, lineWidth: 1)
            )
        }
    }

    private func sendSupportEmail() {
        let subject = "Okey 101 Destek"
        let body = "\n\n— — —\nUygulama Versiyonu: \(appVersion)\nCihaz: \(UIDevice.current.model)\niOS: \(UIDevice.current.systemVersion)"
        let encodedSubject = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let encodedBody = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let url = URL(string: "mailto:erhancoskun@icloud.com?subject=\(encodedSubject)&body=\(encodedBody)") {
            UIApplication.shared.open(url)
        }
    }

    private func requestAppStoreReview() {
        if let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
            SKStoreReviewController.requestReview(in: scene)
        }
    }

    // MARK: - Danger Section

    private var dangerSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Tehlikeli Bölge")

            Button {
                showDeleteConfirm = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 15))
                    Text("Hesabımı Sil")
                        .font(.system(size: 15, weight: .semibold))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.appDanger.opacity(0.5))
                }
                .foregroundStyle(Color.appDanger)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Color.appDanger.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.appDanger.opacity(0.25), lineWidth: 1)
                )
            }

            Text("Hesabını silmek tüm grup geçmişini ve oyun verilerini kalıcı olarak kaldırır.")
                .font(.system(size: 12))
                .foregroundStyle(Color.appTextTertiary)
                .lineSpacing(3)
                .padding(.horizontal, 4)
        }
    }

    // MARK: - Helpers

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    private func startEditing() {
        vm.editedNickname = vm.nickname
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            isEditingNickname = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            nicknameFocused = true
        }
    }

    private func cancelEdit() {
        nicknameFocused = false
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            isEditingNickname = false
        }
    }

    private func saveNickname() {
        nicknameFocused = false
        Task {
            await vm.updateNickname()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                isEditingNickname = false
            }
        }
    }
}

// MARK: - Profile Link Row

private struct ProfileLinkRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String?

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundStyle(iconColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.appTextPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appTextTertiary)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.appTextTertiary.opacity(0.7))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

// MARK: - Notification Toggle Row

private struct NotificationToggleRow: View {
    @State private var enabled = PushService.shared.isEnabled
    @State private var showDeniedAlert = false

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.appGold.opacity(0.15))
                    .frame(width: 34, height: 34)
                Image(systemName: "bell.badge.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(Color.appGold)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Bildirimler")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.appTextSecondary)
                Text("Bir el bitince haber ver")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.appTextTertiary)
            }

            Spacer()

            Toggle("", isOn: $enabled)
                .labelsHidden()
                .tint(Color.appPrimary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .onChange(of: enabled) { on in
            Task {
                let ok = await PushService.shared.setEnabled(on)
                if !ok {
                    enabled = false
                    showDeniedAlert = true
                }
            }
        }
        .alert("Bildirim izni kapalı", isPresented: $showDeniedAlert) {
            Button("Ayarları Aç") {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Bildirim almak için iPhone Ayarları'ndan bu uygulamaya bildirim izni vermelisin.")
        }
    }
}

// MARK: - Profile Info Row

private struct ProfileInfoRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundStyle(iconColor)
            }

            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.appTextSecondary)

            Spacer()

            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.appTextPrimary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

// MARK: - Stats Card

private struct StatsCard: View {
    let icon: String
    let iconColor: Color
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(iconColor)
            }

            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(Color.appTextPrimary)

            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.appTextSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.appCardBorder, lineWidth: 1)
        )
    }
}

// MARK: - View Model

@MainActor
class ProfileViewModel: ObservableObject {
    @Published var nickname: String = AuthService.shared.currentUser?.nickname ?? ""
    @Published var editedNickname: String = ""
    @Published var isSaving = false
    @Published var saveMessage: String?
    @Published var saveError = false

    // Stats (loaded from API)
    @Published var groupCount: Int = 0
    @Published var gameCount: Int = 0
    @Published var winCount: Int = 0

    init() {
        Task { await loadStats() }
    }

    func loadStats() async {
        do {
            struct Resp: Decodable {
                let ok: Bool?
                let groupCount: Int?
                let gameCount: Int?
                let winCount: Int?

                enum CodingKeys: String, CodingKey {
                    case ok
                    case groupCount = "group_count"
                    case gameCount = "game_count"
                    case winCount = "win_count"
                }
            }
            let r: Resp = try await APIClient.shared.get("users/stats", params: [:])
            self.groupCount = r.groupCount ?? 0
            self.gameCount = r.gameCount ?? 0
            self.winCount = r.winCount ?? 0
        } catch {
            // Stats are non-critical; fail silently
        }
    }

    func updateNickname() async {
        let trimmed = editedNickname.trimmingCharacters(in: .whitespaces)
        guard trimmed.count >= 2 else {
            showMessage("Ad en az 2 karakter olmalı", isError: true)
            return
        }
        guard trimmed != nickname else {
            return
        }

        isSaving = true

        do {
            struct Resp: Decodable {
                let ok: Bool?
                let nickname: String?
            }
            let r: Resp = try await APIClient.shared.request(
                "users/update",
                method: "PUT",
                body: ["nickname": trimmed]
            )
            let updatedName = r.nickname ?? trimmed
            nickname = updatedName
            AuthService.shared.updateNickname(updatedName)

            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            showMessage("Ad güncellendi", isError: false)
        } catch {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.error)
            showMessage("Güncelleme başarısız", isError: true)
        }

        isSaving = false
    }

    func logout() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        AuthService.shared.logout()
    }

    func deleteAccount() async {
        do {
            struct Resp: Decodable { let ok: Bool? }
            let _: Resp = try await APIClient.shared.request(
                "users/delete",
                method: "DELETE",
                body: nil
            )
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            AuthService.shared.logout()
        } catch {
            showMessage("Hesap silinemedi", isError: true)
        }
    }

    private func showMessage(_ msg: String, isError: Bool) {
        withAnimation {
            saveMessage = msg
            saveError = isError
        }
        Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            withAnimation { saveMessage = nil }
        }
    }
}

// MARK: - Preview

#Preview {
    ProfileView()
}
