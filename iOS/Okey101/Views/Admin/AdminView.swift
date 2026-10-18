import SwiftUI

// MARK: - AdminAuthService
final class AdminAuthService: ObservableObject {
    static let shared = AdminAuthService()
    private init() {}

    @Published var isAdminLoggedIn = false
    private let key = "okey101_admin_token"

    var adminToken: String? { KeychainHelper.read(key: key) }

    func login(token: String) {
        KeychainHelper.save(key: key, value: token)
        isAdminLoggedIn = true
    }

    func logout() {
        KeychainHelper.delete(key: key)
        isAdminLoggedIn = false
    }

    func checkAuth() {
        if let token = adminToken, !token.isEmpty {
            isAdminLoggedIn = true
        } else {
            isAdminLoggedIn = false
        }
    }
}

// MARK: - AdminPanelView (Top-level tab content)
struct AdminPanelView: View {
    @ObservedObject private var adminAuth = AdminAuthService.shared

    var body: some View {
        NavigationStack {
            Group {
                if adminAuth.isAdminLoggedIn {
                    adminContent
                } else {
                    AdminLoginView()
                }
            }
        }
        .onAppear { adminAuth.checkAuth() }
    }

    // MARK: Admin Content
    var adminContent: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // Admin header card
                    adminHeaderCard

                    // Section title
                    HStack {
                        Text("YÖNETİM")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.appTextTertiary)
                            .kerning(1)
                        Spacer()
                    }
                    .padding(.horizontal, 4)

                    // Navigation cards
                    NavigationLink(destination: AdminTeamsView()) {
                        AdminMenuCard(
                            icon: "person.2.fill",
                            title: "Takım Yönetimi",
                            subtitle: "Kayıtlı takımları görüntüle ve düzenle",
                            color: Color.teamA,
                            badge: nil
                        )
                    }
                    .buttonStyle(.plain)

                    NavigationLink(destination: AdminRulesView()) {
                        AdminMenuCard(
                            icon: "book.fill",
                            title: "Kural Yönetimi",
                            subtitle: "Oyun kurallarını ekle ve düzenle",
                            color: Color.appPrimary,
                            badge: nil
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
        }
        .navigationTitle("Admin")
        .navigationBarTitleDisplayMode(.large)
    }

    var adminHeaderCard: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(
                        LinearGradient(
                            colors: [Color.appDanger, Color.appDanger],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 52, height: 52)
                    .shadow(color: Color.appDanger.opacity(0.35), radius: 10, y: 3)

                Image(systemName: "shield.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Admin Paneli")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.appTextPrimary)
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.appSuccess)
                        .frame(width: 6, height: 6)
                    Text("Oturum aktif")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appSuccess)
                }
            }

            Spacer()

            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                    adminAuth.logout()
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                        .font(.system(size: 12, weight: .semibold))
                    Text("Çıkış")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(Color.appDanger)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.appDanger.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.appDanger.opacity(0.25), lineWidth: 1)
                )
            }
        }
        .padding(16)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.appDanger.opacity(0.2), lineWidth: 1)
        )
    }
}

// MARK: - AdminMenuCard
struct AdminMenuCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let badge: String?

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(color.opacity(0.15))
                    .frame(width: 50, height: 50)
                Image(systemName: icon)
                    .font(.system(size: 21))
                    .foregroundStyle(color)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.appTextSecondary)
            }

            Spacer()

            HStack(spacing: 8) {
                if let badge {
                    Text(badge)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(color)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(color.opacity(0.15))
                        .clipShape(Capsule())
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.appTextTertiary)
            }
        }
        .padding(14)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.appCardBorder, lineWidth: 1)
        )
    }
}

// MARK: - AdminLoginView
struct AdminLoginView: View {
    @ObservedObject private var adminAuth = AdminAuthService.shared

    @State private var username = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String? = nil
    @State private var shake = false

    @FocusState private var focusedField: LoginField?

    enum LoginField: Hashable {
        case username, password
    }

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: 32) {
                    // Lock icon
                    ZStack {
                        Circle()
                            .fill(Color.appDanger.opacity(0.12))
                            .frame(width: 100, height: 100)
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.appDanger, Color.appDanger],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 80, height: 80)
                            .shadow(color: Color.appDanger.opacity(0.45), radius: 16, y: 6)

                        Image(systemName: "lock.fill")
                            .font(.system(size: 34))
                            .foregroundStyle(.white)
                    }
                    .rotationEffect(.degrees(shake ? -3 : 0))
                    .animation(
                        shake ? .spring(response: 0.15, dampingFraction: 0.2).repeatCount(4, autoreverses: true) : .default,
                        value: shake
                    )

                    // Titles
                    VStack(spacing: 8) {
                        Text("Admin Paneli")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(Color.appTextPrimary)
                        Text("Yönetici girişi gerekiyor")
                            .font(.system(size: 15))
                            .foregroundStyle(Color.appTextSecondary)
                    }

                    // Form
                    VStack(spacing: 12) {
                        adminTextField(
                            "Kullanıcı Adı",
                            systemImage: "person",
                            text: $username,
                            field: .username,
                            isSecure: false
                        )

                        adminTextField(
                            "Şifre",
                            systemImage: "key",
                            text: $password,
                            field: .password,
                            isSecure: true
                        )

                        // Error message
                        if let error = errorMessage {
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
                            .padding(.vertical, 11)
                            .background(Color.appDanger.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.appDanger.opacity(0.3), lineWidth: 1)
                            )
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .offset(y: -8)),
                                removal: .opacity
                            ))
                        }

                        // Login button
                        Button {
                            Task { await login() }
                        } label: {
                            HStack(spacing: 8) {
                                if isLoading {
                                    ProgressView()
                                        .progressViewStyle(.circular)
                                        .tint(.white)
                                        .scaleEffect(0.85)
                                } else {
                                    Image(systemName: "arrow.right.circle.fill")
                                        .font(.system(size: 16))
                                    Text("Giriş Yap")
                                        .font(.system(size: 16, weight: .semibold))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(
                                LinearGradient(
                                    colors: username.isEmpty || password.isEmpty
                                        ? [Color.appTextTertiary, Color.appTextSecondary]
                                        : [Color.appDanger, Color.appDanger],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .foregroundStyle(username.isEmpty || password.isEmpty ? Color.appTextTertiary : Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .shadow(
                                color: username.isEmpty || password.isEmpty
                                    ? .clear
                                    : Color.appDanger.opacity(0.4),
                                radius: 12, y: 4
                            )
                        }
                        .disabled(isLoading || username.isEmpty || password.isEmpty)
                        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: username.isEmpty || password.isEmpty)
                    }
                    .padding(.horizontal, 24)
                }

                Spacer()
            }
        }
        .onTapGesture { focusedField = nil }
        .navigationBarHidden(true)
    }

    // MARK: - Text Field Builder
    @ViewBuilder
    func adminTextField(
        _ label: String,
        systemImage: String,
        text: Binding<String>,
        field: LoginField,
        isSecure: Bool
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 15))
                .foregroundStyle(
                    focusedField == field ? Color.appDanger : Color.appTextSecondary
                )
                .frame(width: 20)
                .animation(.spring(response: 0.25, dampingFraction: 0.8), value: focusedField == field)

            if isSecure {
                SecureField(label, text: text)
                    .foregroundStyle(Color.appTextPrimary)
                    .tint(Color.appDanger)
                    .focused($focusedField, equals: field)
                    .submitLabel(.go)
                    .onSubmit { Task { await login() } }
            } else {
                TextField(label, text: text)
                    .foregroundStyle(Color.appTextPrimary)
                    .tint(Color.appDanger)
                    .autocapitalization(.none)
                    .autocorrectionDisabled()
                    .focused($focusedField, equals: field)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .password }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(
                    focusedField == field
                        ? Color.appDanger.opacity(0.65)
                        : Color.appCardBorder,
                    lineWidth: 1.5
                )
                .animation(.spring(response: 0.25, dampingFraction: 0.8), value: focusedField == field)
        )
    }

    // MARK: - Login Action
    func login() async {
        guard !username.isEmpty, !password.isEmpty, !isLoading else { return }
        focusedField = nil
        isLoading = true
        withAnimation { errorMessage = nil }

        do {
            struct LoginResp: Decodable {
                let ok: Bool?
                let token: String?
                let error: String?
            }
            let r: LoginResp = try await APIClient.shared.request(
                "admin/login",
                method: "POST",
                body: ["user": username, "pass": password]
            )

            await MainActor.run {
                if let token = r.token, !token.isEmpty {
                    AdminAuthService.shared.login(token: token)
                } else {
                    withAnimation {
                        errorMessage = "Geçersiz kullanıcı adı veya şifre"
                    }
                    triggerShake()
                }
                isLoading = false
            }
        } catch {
            await MainActor.run {
                withAnimation {
                    errorMessage = "Giriş yapılamadı. Lütfen tekrar deneyin."
                }
                triggerShake()
                isLoading = false
            }
        }
    }

    func triggerShake() {
        shake = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { shake = false }
    }
}

// MARK: - AdminTeamsView
struct AdminTeamsView: View {
    @State private var teams: [GameTeam] = []
    @State private var isLoading = false
    @State private var showAdd = false
    @State private var newName = ""
    @State private var newP1 = ""
    @State private var newP2 = ""
    @State private var isSaving = false
    @State private var saveError: String? = nil

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()

            Group {
                if isLoading {
                    loadingState
                } else if teams.isEmpty {
                    emptyState
                } else {
                    teamsList
                }
            }
        }
        .navigationTitle("Takımlar")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showAdd = true
                    newName = ""; newP1 = ""; newP2 = ""
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Ekle")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(Color.appPrimary)
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            addTeamSheet
        }
        .task { await loadTeams() }
        .refreshable { await loadTeams() }
    }

    // MARK: Teams List
    var teamsList: some View {
        List {
            ForEach(teams) { team in
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.teamA.opacity(0.15))
                            .frame(width: 42, height: 42)
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(Color.teamA)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(team.name)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.appTextPrimary)
                        HStack(spacing: 4) {
                            Text(team.p1)
                                .font(.system(size: 12))
                                .foregroundStyle(Color.appTextSecondary)
                            Text("&")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.appTextTertiary)
                            Text(team.p2)
                                .font(.system(size: 12))
                                .foregroundStyle(Color.appTextSecondary)
                        }
                    }
                    Spacer()
                }
                .padding(.vertical, 4)
                .listRowBackground(Color.appCard)
                .listRowSeparatorTint(Color.appCardBorder)
            }
        }
        .scrollContentBackground(.hidden)
        .listStyle(.insetGrouped)
    }

    // MARK: Loading state
    var loadingState: some View {
        VStack(spacing: 12) {
            ForEach(0..<5, id: \.self) { _ in
                ShimmerCard(height: 70)
                    .padding(.horizontal, 16)
            }
        }
        .padding(.top, 16)
    }

    // MARK: Empty state
    var emptyState: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.teamA.opacity(0.1))
                    .frame(width: 72, height: 72)
                Image(systemName: "person.2")
                    .font(.system(size: 28, weight: .light))
                    .foregroundStyle(Color.teamA.opacity(0.6))
            }
            VStack(spacing: 6) {
                Text("Henüz Takım Yok")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.appTextSecondary)
                Text("Sağ üstteki + butonuyla takım ekleyebilirsiniz")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.appTextTertiary)
                    .multilineTextAlignment(.center)
            }
            Button { showAdd = true } label: {
                Text("Takım Ekle")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.teamA)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.teamA.opacity(0.12))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.teamA.opacity(0.3), lineWidth: 1))
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Add Sheet
    var addTeamSheet: some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()

                VStack(spacing: 20) {
                    // Icon
                    ZStack {
                        Circle()
                            .fill(Color.teamA.opacity(0.12))
                            .frame(width: 64, height: 64)
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 26))
                            .foregroundStyle(Color.teamA)
                    }
                    .padding(.top, 8)

                    VStack(spacing: 12) {
                        adminFormField("Takım Adı", placeholder: "Örn: Kırmızılar", text: $newName, icon: "tag")
                        adminFormField("Oyuncu 1", placeholder: "İsim giriniz", text: $newP1, icon: "person")
                        adminFormField("Oyuncu 2", placeholder: "İsim giriniz", text: $newP2, icon: "person")
                    }

                    if let error = saveError {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(Color.appDanger)
                                .font(.system(size: 13))
                            Text(error)
                                .font(.system(size: 13))
                                .foregroundStyle(Color.appDanger)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color.appDanger.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    Button {
                        Task { await saveTeam() }
                    } label: {
                        HStack(spacing: 8) {
                            if isSaving {
                                ProgressView().progressViewStyle(.circular).tint(.white).scaleEffect(0.85)
                            } else {
                                Image(systemName: "checkmark.circle.fill").font(.system(size: 16))
                                Text("Kaydet").font(.system(size: 16, weight: .semibold))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(
                            LinearGradient(
                                colors: newName.isEmpty || newP1.isEmpty || newP2.isEmpty
                                    ? [Color.appTextTertiary, Color.appTextSecondary]
                                    : [Color.teamA, Color.teamADark],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .foregroundStyle(newName.isEmpty || newP1.isEmpty || newP2.isEmpty ? Color.appTextTertiary : Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .shadow(
                            color: newName.isEmpty || newP1.isEmpty || newP2.isEmpty
                                ? .clear : Color.teamA.opacity(0.4),
                            radius: 10, y: 4
                        )
                    }
                    .disabled(isSaving || newName.isEmpty || newP1.isEmpty || newP2.isEmpty)

                    Spacer()
                }
                .padding(.horizontal, 24)
            }
            .navigationTitle("Yeni Takım")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") { showAdd = false }
                        .foregroundStyle(Color.appTextSecondary)
                }
            }
        }
    }

    func adminFormField(_ label: String, placeholder: String, text: Binding<String>, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.appTextSecondary)
                .textCase(.uppercase)
                .kerning(0.5)

            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundStyle(Color.appTextTertiary)
                    .frame(width: 18)

                TextField(placeholder, text: text)
                    .foregroundStyle(Color.appTextPrimary)
                    .tint(Color.teamA)
                    .autocorrectionDisabled()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .background(Color.appCard)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.appCardBorder, lineWidth: 1)
            )
        }
    }

    // MARK: - API
    func loadTeams() async {
        isLoading = true
        do {
            struct Resp: Decodable { let ok: Bool?; let teams: [GameTeam]? }
            let r: Resp = try await APIClient.shared.get("teams/list")
            await MainActor.run { self.teams = r.teams ?? []; isLoading = false }
        } catch {
            await MainActor.run { isLoading = false }
        }
    }

    func saveTeam() async {
        guard !newName.isEmpty, !newP1.isEmpty, !newP2.isEmpty else { return }
        isSaving = true
        saveError = nil
        do {
            struct Resp: Decodable { let ok: Bool?; let error: String? }
            let _: Resp = try await APIClient.shared.request(
                "teams/create",
                method: "POST",
                body: ["name": newName, "p1": newP1, "p2": newP2]
            )
            await MainActor.run {
                isSaving = false
                showAdd = false
            }
            await loadTeams()
        } catch {
            await MainActor.run {
                saveError = "Takım kaydedilemedi"
                isSaving = false
            }
        }
    }
}

// MARK: - AdminRulesView
struct AdminRulesView: View {
    @State private var rules: [Rule] = []
    @State private var isLoading = false
    @State private var showAdd = false
    @State private var editingRule: Rule? = nil
    @State private var ruleText = ""
    @State private var isSaving = false

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()

            Group {
                if isLoading {
                    VStack(spacing: 12) {
                        ForEach(0..<5, id: \.self) { _ in
                            ShimmerCard(height: 80)
                                .padding(.horizontal, 16)
                        }
                    }
                    .padding(.top, 16)
                } else if rules.isEmpty {
                    emptyRulesState
                } else {
                    rulesList
                }
            }
        }
        .navigationTitle("Kurallar")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    ruleText = ""
                    editingRule = nil
                    showAdd = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Ekle")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(Color.appPrimary)
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            ruleEditorSheet(isEdit: false)
        }
        .sheet(item: $editingRule) { _ in
            ruleEditorSheet(isEdit: true)
        }
        .task { await loadRules() }
        .refreshable { await loadRules() }
    }

    // MARK: Rules List
    var rulesList: some View {
        List {
            ForEach(rules) { rule in
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.appPrimary.opacity(0.2))
                            .frame(width: 28, height: 28)
                        Text("\(rule.sortOrder + 1)")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.appPrimaryLight)
                    }
                    .padding(.top, 1)

                    Text(rule.text)
                        .font(.system(size: 14))
                        .foregroundStyle(Color.appTextSecondary)
                        .lineSpacing(3)

                    Spacer()
                }
                .padding(.vertical, 6)
                .listRowBackground(Color.appCard)
                .listRowSeparatorTint(Color.appCardBorder)
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        Task { await deleteRule(rule) }
                    } label: {
                        Label("Sil", systemImage: "trash")
                    }

                    Button {
                        ruleText = rule.text
                        editingRule = rule
                    } label: {
                        Label("Düzenle", systemImage: "pencil")
                    }
                    .tint(Color.teamA)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .listStyle(.insetGrouped)
    }

    // MARK: Empty state
    var emptyRulesState: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.appPrimary.opacity(0.1))
                    .frame(width: 72, height: 72)
                Image(systemName: "book")
                    .font(.system(size: 28, weight: .light))
                    .foregroundStyle(Color.appPrimary.opacity(0.6))
            }
            VStack(spacing: 6) {
                Text("Henüz Kural Yok")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.appTextSecondary)
                Text("Sağ üstteki + butonuyla kural ekleyebilirsiniz")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.appTextTertiary)
                    .multilineTextAlignment(.center)
            }
            Button { ruleText = ""; showAdd = true } label: {
                Text("Kural Ekle")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.appPrimary)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.appPrimary.opacity(0.12))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.appPrimary.opacity(0.3), lineWidth: 1))
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Rule Editor Sheet
    func ruleEditorSheet(isEdit: Bool) -> some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()

                VStack(spacing: 20) {
                    // Icon
                    ZStack {
                        Circle()
                            .fill(Color.appPrimary.opacity(0.12))
                            .frame(width: 56, height: 56)
                        Image(systemName: isEdit ? "pencil" : "plus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(Color.appPrimary)
                    }
                    .padding(.top, 8)

                    // Character count + Editor
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Kural Metni")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.appTextSecondary)
                                .textCase(.uppercase)
                                .kerning(0.5)
                            Spacer()
                            Text("\(ruleText.count)/500")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(
                                    ruleText.count > 450 ? Color.appDanger : Color.appTextTertiary
                                )
                        }

                        TextEditor(text: $ruleText)
                            .foregroundStyle(Color.appTextPrimary)
                            .tint(Color.appPrimary)
                            .scrollContentBackground(.hidden)
                            .font(.system(size: 15))
                            .padding(14)
                            .frame(minHeight: 130, maxHeight: 220)
                            .background(Color.appCard)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.appCardBorder, lineWidth: 1)
                            )
                            .onChange(of: ruleText) { v in
                                if v.count > 500 { ruleText = String(v.prefix(500)) }
                            }
                    }

                    Button {
                        Task {
                            if isEdit { await updateRule() } else { await addRule() }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if isSaving {
                                ProgressView().progressViewStyle(.circular).tint(.white).scaleEffect(0.85)
                            } else {
                                Image(systemName: "checkmark.circle.fill").font(.system(size: 16))
                                Text("Kaydet").font(.system(size: 16, weight: .semibold))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(
                            LinearGradient(
                                colors: ruleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                    ? [Color.appTextTertiary, Color.appTextSecondary]
                                    : [Color.appPrimary, Color.appPrimaryLight],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .foregroundStyle(ruleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.appTextTertiary : Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .shadow(
                            color: ruleText.isEmpty ? .clear : Color.appPrimary.opacity(0.4),
                            radius: 10, y: 4
                        )
                    }
                    .disabled(isSaving || ruleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    Spacer()
                }
                .padding(.horizontal, 24)
            }
            .navigationTitle(isEdit ? "Kuralı Düzenle" : "Yeni Kural")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") {
                        if isEdit { editingRule = nil } else { showAdd = false }
                    }
                    .foregroundStyle(Color.appTextSecondary)
                }
            }
        }
    }

    // MARK: - API Actions
    func loadRules() async {
        isLoading = true
        do {
            struct Resp: Decodable { let ok: Bool?; let rules: [Rule]? }
            let r: Resp = try await APIClient.shared.get("rules/list")
            await MainActor.run {
                self.rules = (r.rules ?? []).sorted { $0.sortOrder < $1.sortOrder }
                self.isLoading = false
            }
        } catch {
            await MainActor.run { isLoading = false }
        }
    }

    func addRule() async {
        let trimmed = ruleText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isSaving = true
        do {
            struct Resp: Decodable { let ok: Bool?; let error: String? }
            let _: Resp = try await APIClient.shared.request(
                "admin/rules/create",
                method: "POST",
                body: ["text": trimmed, "sort_order": rules.count]
            )
            await MainActor.run { isSaving = false; showAdd = false }
            await loadRules()
        } catch {
            await MainActor.run { isSaving = false }
        }
    }

    func updateRule() async {
        guard let rule = editingRule else { return }
        let trimmed = ruleText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isSaving = true
        do {
            struct Resp: Decodable { let ok: Bool?; let error: String? }
            let _: Resp = try await APIClient.shared.request(
                "admin/rules/update",
                method: "POST",
                body: ["id": rule.id, "text": trimmed, "sort_order": rule.sortOrder]
            )
            await MainActor.run { isSaving = false; editingRule = nil }
            await loadRules()
        } catch {
            await MainActor.run { isSaving = false }
        }
    }

    func deleteRule(_ rule: Rule) async {
        do {
            struct Resp: Decodable { let ok: Bool?; let error: String? }
            let _: Resp = try await APIClient.shared.request(
                "admin/rules/delete",
                method: "POST",
                body: ["id": rule.id]
            )
            await loadRules()
        } catch {}
    }
}
