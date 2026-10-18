import SwiftUI

// MARK: - Group List View

struct GroupListView: View {
    @StateObject private var vm = GroupListViewModel()
    @State private var showCreateGroup = false
    @State private var showJoinGroup = false
    @State private var headerOpacity: Double = 0
    @State private var listOffset: CGFloat = 20
    @State private var groupToLeave: AppGroup?
    @State private var groupToDelete: AppGroup?

    // Get current user's first name for the greeting
    private var firstName: String {
        let name = AuthService.shared.currentUser?.nickname ?? ""
        return name.split(separator: " ").first.map(String.init) ?? name
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Color.appBg.ignoresSafeArea()

                LinearGradient(
                    colors: [currentColorTheme == .okeyTable ? Color.appSurface.opacity(0.6) : Color.appPrimaryDark.opacity(0.45), Color.appBg.opacity(0)],
                    startPoint: .top, endPoint: .bottom
                )
                .frame(height: 280)
                .ignoresSafeArea()
                .allowsHitTesting(false)

                // Main content
                mainContent
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showCreateGroup, onDismiss: {
                Task { await vm.load() }
            }) {
                CreateGroupView()
            }
            .sheet(isPresented: $showJoinGroup, onDismiss: {
                Task { await vm.load() }
            }) {
                JoinGroupView()
            }
            .alert(
                "Gruptan Ayrıl",
                isPresented: Binding(
                    get: { groupToLeave != nil },
                    set: { if !$0 { groupToLeave = nil } }
                ),
                presenting: groupToLeave
            ) { group in
                Button("Ayrıl", role: .destructive) {
                    Task { await vm.leaveGroup(group) }
                }
                Button("İptal", role: .cancel) {}
            } message: { group in
                Text("'\(group.name)' grubundan ayrılmak istediğine emin misin?")
            }
            .alert(
                "Grubu Sil",
                isPresented: Binding(
                    get: { groupToDelete != nil },
                    set: { if !$0 { groupToDelete = nil } }
                ),
                presenting: groupToDelete
            ) { group in
                Button("Sil", role: .destructive) {
                    Task { await vm.deleteGroup(group) }
                }
                Button("İptal", role: .cancel) {}
            } message: { group in
                Text("'\(group.name)' grubu kalıcı olarak silinecek. Bu işlem geri alınamaz.")
            }
            .task { await vm.load() }
        }
    }

    // MARK: - Main Content

    private var gridColumns: [GridItem] {
        [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
    }

    private var headerSection: some View {
        VStack(spacing: 14) {
            // Centered logo
            Image("AppLogo")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 72, height: 72)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: Color.black.opacity(0.25), radius: 8, y: 3)

            // Greeting
            Text(firstName.isEmpty ? "Merhaba 👋" : "Merhaba, \(firstName) 👋")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Color.appTextPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
        .padding(.bottom, 18)
    }

    private var plusButton: some View {
        Menu {
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                showCreateGroup = true
            } label: {
                Label("Grup Oluştur", systemImage: "plus.circle.fill")
            }
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showJoinGroup = true
            } label: {
                Label("Gruba Katıl", systemImage: "key.fill")
            }
        } label: {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.appPrimary, Color.appPrimaryLight],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 34, height: 34)
                    .shadow(color: Color.appPrimary.opacity(0.4), radius: 6, y: 2)
                Image(systemName: "plus")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
    }

    private var mainContent: some View {
        ScrollView {
            headerSection
                .padding(.horizontal, 16)

            Group {
                if vm.isLoading && vm.groups.isEmpty {
                    LazyVGrid(columns: gridColumns, spacing: 12) {
                        ForEach(0..<4, id: \.self) { _ in
                            ShimmerView()
                                .aspectRatio(1.0, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                    }
                } else if vm.groups.isEmpty {
                    EmptyGroupsView(
                        onCreate: { showCreateGroup = true },
                        onJoin: { showJoinGroup = true }
                    )
                    .padding(.top, 40)
                } else {
                    VStack(alignment: .leading, spacing: 14) {
                        // Section header — plus button on the far left, then title + count
                        HStack(spacing: 12) {
                            plusButton
                            Text("Gruplarım")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(Color.appTextPrimary)
                            Text("\(vm.groups.count)")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.appTextSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.appCard)
                                .clipShape(Capsule())
                            Spacer()
                        }
                        .padding(.horizontal, 4)

                        if vm.groups.count == 1, let only = vm.groups.first {
                            // Single group → wide hero card
                            NavigationLink(destination: GroupDetailView(group: only)) {
                                GroupHeroCard(group: only)
                            }
                            .buttonStyle(PressableCardStyle())
                            .contextMenu { groupContextMenu(only) }
                        } else {
                            LazyVGrid(columns: gridColumns, spacing: 12) {
                                ForEach(vm.groups) { group in
                                    NavigationLink(destination: GroupDetailView(group: group)) {
                                        GroupGridCard(group: group)
                                    }
                                    .buttonStyle(PressableCardStyle())
                                    .contextMenu { groupContextMenu(group) }
                                    .transition(.asymmetric(
                                        insertion: .scale.combined(with: .opacity),
                                        removal: .opacity
                                    ))
                                }
                            }
                            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: vm.groups.count)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .refreshable { await vm.load() }
    }

    @ViewBuilder
    private func groupContextMenu(_ group: AppGroup) -> some View {
        Button {
            UIPasteboard.general.string = group.inviteCode
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } label: {
            Label("Davet Kodunu Kopyala", systemImage: "doc.on.doc")
        }
        ShareLink(item: "Okey 101 grubuma katıl! Davet kodu: \(group.inviteCode)") {
            Label("Paylaş", systemImage: "square.and.arrow.up")
        }
        Divider()
        Button(role: .destructive) {
            groupToLeave = group
        } label: {
            Label("Gruptan Ayrıl", systemImage: "rectangle.portrait.and.arrow.right")
        }
        if group.isOwner == true {
            Button(role: .destructive) {
                groupToDelete = group
            } label: {
                Label("Grubu Sil", systemImage: "trash.fill")
            }
        }
    }

}

// MARK: - Group Hero Card (used when there's only one group)

struct GroupHeroCard: View {
    let group: AppGroup

    private static let suits: [String] = ["♠", "♣", "♥", "♦"]

    private var palette: (Color, Color, String) {
        let suit = Self.suits[abs(group.id) % Self.suits.count]
        return (Color.appPrimary, Color.appPrimaryDark, suit)
    }

    var body: some View {
        HStack(spacing: 14) {
            // Suit badge
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(
                        LinearGradient(
                            colors: [palette.0, palette.1],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 56, height: 56)
                    .shadow(color: palette.0.opacity(0.5), radius: 10, y: 4)
                Text(palette.2)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(.white)
            }

            // Info
            VStack(alignment: .leading, spacing: 6) {
                Text(group.name)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Color.appTextPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 10) {
                    HStack(spacing: 4) {
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 10))
                        Text("\(group.memberCount ?? 0) üye")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundStyle(Color.appTextSecondary)

                    if let last = group.lastGameAt {
                        HStack(spacing: 4) {
                            Image(systemName: "clock.fill")
                                .font(.system(size: 9))
                            Text(relativeDate(last))
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundStyle(Color.appTextTertiary)
                    }
                }
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color.appTextTertiary)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(
            ZStack {
                Color.appCard
                LinearGradient(
                    colors: [palette.0.opacity(0.10), Color.clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.appCardBorder, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.25), radius: 10, y: 5)
    }

    private func relativeDate(_ dateStr: String) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = f.date(from: dateStr) {
            let diff = Date().timeIntervalSince(d)
            switch diff {
            case 0..<3600:   return "Az önce"
            case 0..<86400:  return "Bugün"
            case 0..<172800: return "Dün"
            default:         return "\(Int(diff / 86400))g önce"
            }
        }
        return "Son oyun"
    }
}

// MARK: - Pressable Card Style

struct PressableCardStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.96
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

// MARK: - Group Grid Card

struct GroupGridCard: View {
    let group: AppGroup

    private static let suits: [String] = ["♠", "♣", "♥", "♦"]

    private var palette: (Color, Color, String) {
        let suit = Self.suits[abs(group.id) % Self.suits.count]
        return (Color.appPrimary, Color.appPrimaryDark, suit)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Top row: suit badge + status pill
            HStack(alignment: .top) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(
                            LinearGradient(
                                colors: [palette.0, palette.1],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 38, height: 38)
                        .shadow(color: palette.0.opacity(0.5), radius: 8, y: 3)

                    Text(palette.2)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)
                }

                Spacer()

                if let last = group.lastGameAt {
                    Text(relativeDate(last))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color.appTextSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.appCardBorder.opacity(0.4))
                        .clipShape(Capsule())
                } else {
                    Text("YENİ")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(palette.0)
                        .tracking(1)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(palette.0.opacity(0.15))
                        .clipShape(Capsule())
                }
            }

            Spacer()

            // Group name
            Text(group.name)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Color.appTextPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer().frame(height: 8)

            // Footer: member count
            HStack(spacing: 5) {
                Image(systemName: "person.2.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(Color.appTextTertiary)
                Text("\(group.memberCount ?? 0) üye")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.appTextSecondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .aspectRatio(1.0, contentMode: .fit)
        .background(
            ZStack {
                Color.appCard
                LinearGradient(
                    colors: [palette.0.opacity(0.10), Color.clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.appCardBorder, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.25), radius: 10, y: 5)
    }

    private func relativeDate(_ dateStr: String) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = f.date(from: dateStr) {
            let diff = Date().timeIntervalSince(d)
            switch diff {
            case 0..<3600:   return "Az önce"
            case 0..<86400:  return "Bugün"
            case 0..<172800: return "Dün"
            default:         return "\(Int(diff / 86400))g önce"
            }
        }
        return "Son oyun"
    }
}

// MARK: - Empty Groups View

struct EmptyGroupsView: View {
    let onCreate: () -> Void
    let onJoin: () -> Void
    @State private var cardRotation: Double = -3
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 32) {
            // Animated card illustration
            ZStack {
                // Background glow
                Circle()
                    .fill(Color.appPrimary.opacity(0.08))
                    .frame(width: 160, height: 160)
                    .blur(radius: 20)

                // Stacked card shapes
                Group {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.appSurface)
                        .frame(width: 72, height: 96)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.appCardBorder, lineWidth: 1)
                        )
                        .rotationEffect(.degrees(-8))
                        .offset(x: -18, y: 8)

                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.appCard)
                        .frame(width: 72, height: 96)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.appCardBorder, lineWidth: 1)
                        )
                        .rotationEffect(.degrees(6))
                        .offset(x: 14, y: 4)

                    // Front card with suit
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            LinearGradient(
                                colors: [Color.appCard, Color.appCardElev],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 72, height: 96)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(
                                    LinearGradient(
                                        colors: [Color.appPrimary.opacity(0.5), Color.appPrimaryLight.opacity(0.2)],
                                        startPoint: .topLeading, endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1.5
                                )
                        )
                        .overlay(
                            Text("♠")
                                .font(.system(size: 32, weight: .bold))
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [Color.appPrimary, Color.appPrimaryLight],
                                        startPoint: .top, endPoint: .bottom
                                    )
                                )
                        )
                        .rotationEffect(.degrees(appeared ? cardRotation : 0))
                        .animation(
                            .easeInOut(duration: 2.5).repeatForever(autoreverses: true),
                            value: cardRotation
                        )
                }
            }
            .frame(width: 160, height: 140)
            .onAppear {
                appeared = true
                cardRotation = 3
            }

            // Text
            VStack(spacing: 8) {
                Text("Henüz grubun yok")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Color.appTextPrimary)

                Text("Arkadaşlarınla bir grup oluştur\nveya davet koduyla katıl")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(Color.appTextSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }

            // Action buttons
            VStack(spacing: 12) {
                Button(action: onCreate) {
                    HStack(spacing: 10) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 16))
                        Text("Grup Oluştur")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .foregroundStyle(.white)
                    .background(
                        LinearGradient(
                            colors: [Color.appPrimary, Color.appPrimaryLight],
                            startPoint: .leading, endPoint: .trailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(color: Color.appPrimary.opacity(0.4), radius: 12, y: 4)
                }

                Button(action: onJoin) {
                    HStack(spacing: 10) {
                        Image(systemName: "key.fill")
                            .font(.system(size: 15))
                        Text("Gruba Katıl")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .foregroundStyle(Color.appPrimary)
                    .background(Color.appPrimary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.appPrimary.opacity(0.4), lineWidth: 1)
                    )
                }
            }
            .padding(.horizontal, 24)
        }
        .padding(.horizontal, 16)
    }
}

// MARK: - View Model

@MainActor
class GroupListViewModel: ObservableObject {
    @Published var groups: [AppGroup] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let cacheKey = "cached_groups_v2"

    init() {
        // Show cached groups instantly while network loads
        if let data = UserDefaults.standard.data(forKey: cacheKey),
           let cached = try? JSONDecoder().decode([AppGroup].self, from: data) {
            self.groups = cached
        }
    }

    func load() async {
        isLoading = groups.isEmpty  // show spinner only if no cached data
        do {
            struct Resp: Decodable {
                let ok: Bool?
                let groups: [AppGroup]
            }
            let r: Resp = try await APIClient.shared.get("groups/list", params: [:])
            let fetched = r.groups
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                self.groups = fetched
            }
            // Cache for next launch
            if let data = try? JSONEncoder().encode(fetched) {
                UserDefaults.standard.set(data, forKey: cacheKey)
            }
        } catch {
            if groups.isEmpty { errorMessage = error.localizedDescription }
        }
        isLoading = false
    }

    func deleteGroup(_ group: AppGroup) async {
        do {
            struct Resp: Decodable { let ok: Bool? }
            let _: Resp = try await APIClient.shared.request(
                "groups/delete",
                method: "POST",
                body: ["group_id": group.id]
            )
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                self.groups.removeAll { $0.id == group.id }
            }
            if let data = try? JSONEncoder().encode(self.groups) {
                UserDefaults.standard.set(data, forKey: cacheKey)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func leaveGroup(_ group: AppGroup) async {
        do {
            struct Resp: Decodable { let ok: Bool? }
            let _: Resp = try await APIClient.shared.request(
                "groups/leave",
                method: "POST",
                body: ["group_id": group.id]
            )
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                self.groups.removeAll { $0.id == group.id }
            }
            if let data = try? JSONEncoder().encode(self.groups) {
                UserDefaults.standard.set(data, forKey: cacheKey)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Preview

#Preview {
    GroupListView()
}
