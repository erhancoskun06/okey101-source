import SwiftUI
import Charts

// MARK: - Group Detail Tab

enum GroupDetailTab: CaseIterable, Hashable {
    case newGame, games, stats, members

    var title: String {
        switch self {
        case .newGame: return "Yeni"
        case .games:   return "Oyunlar"
        case .stats:   return "İstatistik"
        case .members: return "Üyeler"
        }
    }

    var icon: String {
        switch self {
        case .newGame: return "plus.circle.fill"
        case .games:   return "gamecontroller.fill"
        case .stats:   return "chart.bar.fill"
        case .members: return "person.2.fill"
        }
    }
}

// MARK: - Group Detail View

struct GroupDetailView: View {
    let group: AppGroup
    @StateObject private var vm: GroupDetailViewModel
    @StateObject private var statsVm = StatsViewModel()
    @State private var selectedTab: GroupDetailTab = .newGame
    @State private var showLeaveAlert = false
    @State private var showDeleteAlert = false
    @State private var memberToKick: GroupMember? = nil
    @State private var memberToRemoveGuest: GroupMember? = nil
    @State private var showAddGuestSheet = false
    @State private var codeCopied = false
    @State private var statsRange = "all"
    @State private var sortMode: StatSortMode = .netPoints
    @State private var statsLoaded = false
    @State private var gameToDelete: Game? = nil
    @Environment(\.dismiss) private var dismiss

    init(group: AppGroup) {
        self.group = group
        self._vm = StateObject(wrappedValue: GroupDetailViewModel(groupId: group.id))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.appBg.ignoresSafeArea()

            VStack(spacing: 0) {
                groupHeader
                segmentPicker
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 8)

                switch selectedTab {
                case .newGame:
                    let lastTeamGame = vm.games.first { $0.mode == .team }
                    let lastGame = vm.games.first { g in
                        if let gm = group.groupMode {
                            return g.mode == gm.gameMode
                                && (gm.gameMode == .team || g.playersCount == gm.defaultPlayersCount)
                        }
                        return true
                    }
                    NewGameWizardView(
                        groupId: group.id,
                        embedded: true,
                        preloadedMembers: vm.members,
                        lockedTeamAName: lastTeamGame?.teamAName ?? group.teamAName,
                        lockedTeamBName: lastTeamGame?.teamBName ?? group.teamBName,
                        lockedGroupMode: group.groupMode,
                        defaultP1: lastGame?.p1,
                        defaultP2: lastGame?.p2,
                        defaultP3: lastGame?.p3,
                        defaultP4: lastGame?.p4
                    ) {
                        Task { await vm.loadGames() }
                        withAnimation(.snappy) { selectedTab = .games }
                    }
                case .games:
                    gamesTab
                case .stats:
                    statsTab
                case .members:
                    membersTab
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .hideTabBar()
        .task { await vm.load() }
        .onChange(of: selectedTab) { tab in
            if tab == .stats && !statsLoaded {
                statsLoaded = true
                Task { await statsVm.load(range: statsRange, groupId: group.id) }
            }
        }
        .onChange(of: statsRange) { range in
            Task { await statsVm.load(range: range, groupId: group.id) }
        }
        .alert(item: $memberToKick) { member in
            Alert(
                title: Text("Üyeyi Çıkar"),
                message: Text("'\(member.nickname)' kullanıcısını gruptan çıkarmak istediğine emin misin?"),
                primaryButton: .destructive(Text("Çıkar")) {
                    Task { await vm.kickMember(userId: member.id) }
                },
                secondaryButton: .cancel(Text("İptal"))
            )
        }
        .alert(item: $memberToRemoveGuest) { member in
            Alert(
                title: Text("Misafiri Kaldır"),
                message: Text("'\(member.nickname)' misafirini listeden kaldırmak istediğine emin misin?"),
                primaryButton: .destructive(Text("Kaldır")) {
                    Task { await vm.removeGuest(nickname: member.nickname) }
                },
                secondaryButton: .cancel(Text("İptal"))
            )
        }
        .sheet(isPresented: $showAddGuestSheet) {
            AddGuestSheet(groupId: group.id) {
                Task { await vm.loadMembers() }
            }
        }
        .alert("Gruptan Ayrıl", isPresented: $showLeaveAlert) {
            Button("Ayrıl", role: .destructive) {
                Task { await vm.leaveGroup(); dismiss() }
            }
            Button("İptal", role: .cancel) {}
        } message: {
            Text("'\(group.name)' grubundan ayrılmak istediğine emin misin?")
        }
        .alert("Grubu Sil", isPresented: $showDeleteAlert) {
            Button("Sil", role: .destructive) {
                Task { await vm.deleteGroup(); dismiss() }
            }
            Button("İptal", role: .cancel) {}
        } message: {
            Text("'\(group.name)' grubu ve tüm oyun geçmişi kalıcı olarak silinecek. Bu işlem geri alınamaz.")
        }
        .alert(item: $gameToDelete) { game in
            Alert(
                title: Text("Oyunu Sil"),
                message: Text("Bu oyun ve tüm elleri kalıcı olarak silinecek."),
                primaryButton: .destructive(Text("Sil")) {
                    Task { await vm.deleteGame(gameId: game.id) }
                },
                secondaryButton: .cancel(Text("İptal"))
            )
        }
    }

    // MARK: - Group Header

    private var groupHeader: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [currentColorTheme == .okeyTable ? Color.appSurface : Color.appPrimaryDark, Color.appBg],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .top)

            Circle()
                .fill(Color.appPrimary.opacity(currentColorTheme == .okeyTable ? 0.06 : 0.14))
                .frame(width: 300)
                .blur(radius: 70)
                .offset(y: -10)

            VStack(spacing: 0) {
                HStack(alignment: .center) {
                    Button { dismiss() } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 15, weight: .semibold))
                            Text("Gruplar")
                                .font(.system(size: 15, weight: .medium))
                        }
                        .foregroundStyle(Color.white.opacity(0.8))
                    }

                    Spacer()

                    Button {
                        UIPasteboard.general.string = group.inviteCode
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.3)) { codeCopied = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            withAnimation { codeCopied = false }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: codeCopied ? "checkmark" : "doc.on.doc")
                                .font(.system(size: 11, weight: .semibold))
                            Text(codeCopied ? "Kopyalandı" : group.inviteCode)
                                .font(.system(size: 12, weight: .bold))
                                .tracking(codeCopied ? 0 : 1.5)
                        }
                        .foregroundStyle(codeCopied ? Color.appSuccess : Color.appPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background((codeCopied ? Color.appSuccess : Color.appPrimary).opacity(0.12))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(
                            (codeCopied ? Color.appSuccess : Color.appPrimary).opacity(0.35),
                            lineWidth: 1
                        ))
                        .animation(.snappy, value: codeCopied)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                Spacer().frame(height: 14)

                VStack(spacing: 6) {
                    Text(group.name)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    HStack(spacing: 12) {
                        HStack(spacing: 4) {
                            Image(systemName: "person.2.fill").font(.system(size: 11))
                            Text("\(vm.members.isEmpty ? (group.memberCount ?? 0) : vm.members.filter { !$0.isLegacy }.count) üye").font(.system(size: 13))
                        }
                        .foregroundStyle(Color.white.opacity(0.55))

                        if let last = group.lastGameAt {
                            Text("·").foregroundStyle(Color.white.opacity(0.3))
                            HStack(spacing: 4) {
                                Image(systemName: "clock").font(.system(size: 11))
                                Text(relativeDate(last)).font(.system(size: 13))
                            }
                            .foregroundStyle(Color.white.opacity(0.55))
                        }
                    }
                }

                Spacer().frame(height: 20)
            }
        }
        .frame(height: 155)
    }

    // MARK: - Segment Picker

    private var segmentPicker: some View {
        HStack(spacing: 3) {
            ForEach(GroupDetailTab.allCases, id: \.self) { tab in
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(.snappy) { selectedTab = tab }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 13, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .foregroundStyle(selectedTab == tab ? .white : Color.appTextSecondary)
                    .background(
                        RoundedRectangle(cornerRadius: 11)
                            .fill(selectedTab == tab ? AnyShapeStyle(LinearGradient.primaryGradient) : AnyShapeStyle(Color.clear))
                    )
                    .animation(.snappy, value: selectedTab)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appCardBorder, lineWidth: 1))
    }

    // MARK: - Games Tab

    private var gamesTab: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                if vm.isLoading && vm.games.isEmpty {
                    ForEach(0..<3, id: \.self) { _ in ShimmerCard(height: 72) }
                } else if vm.games.isEmpty {
                    emptyGamesView.padding(.top, 40)
                } else {
                    ForEach(vm.games) { game in
                        NavigationLink(destination: GameDetailView(gameId: game.id, groupId: group.id)) {
                            GameRowCard(game: game)
                        }
                        .buttonStyle(PressableCardStyle(pressedScale: 0.98))
                        .contextMenu {
                            Button(role: .destructive) {
                                gameToDelete = game
                            } label: {
                                Label("Oyunu Sil", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .refreshable { await vm.loadGames() }
    }

    private var emptyGamesView: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle().fill(Color.appPrimary.opacity(0.08)).frame(width: 72, height: 72)
                Image(systemName: "sportscourt.fill")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(Color.appPrimary.opacity(0.6))
            }
            VStack(spacing: 6) {
                Text("Henüz oyun yok")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.appTextSecondary)
                Text("Yeni Oyun butonuyla ilk oyunu başlat")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.appTextTertiary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(40)
    }

    // MARK: - Stats Tab

    private var statsTab: some View {
        ScrollView {
            VStack(spacing: 16) {
                statsRangeSelector

                if statsVm.isLoading {
                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            ForEach(0..<3, id: \.self) { _ in ShimmerCard(height: 80) }
                        }
                        ForEach(0..<3, id: \.self) { _ in ShimmerCard(height: 140) }
                    }
                } else if statsVm.stats.isEmpty {
                    statsEmptyView.padding(.top, 20)
                } else {
                    HStack(spacing: 10) {
                        KPICard(
                            icon: "checkmark.circle.fill",
                            iconColor: Color.appSuccess,
                            value: "\(statsVm.completedGames)",
                            label: "Tamamlanan"
                        )
                        KPICard(
                            icon: "person.2.fill",
                            iconColor: Color.appGold,
                            value: "\(statsVm.stats.count)",
                            label: "Oyuncu"
                        )
                    }

                    // 1) TEAM STATS (top)
                    if !statsVm.teamPairs.isEmpty {
                        TeamPairsSection(pairs: statsVm.teamPairs)
                    }

                    // 2) PLAYER RANKINGS (middle)
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Oyuncu Sıralaması")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(Color.appTextPrimary)
                            Text("Düşük puan = lider")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.appTextTertiary)
                        }
                        Spacer()
                        HStack(spacing: 4) {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 11))
                            Text("Net Puan")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(Color.appGold)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.appGold.opacity(0.12))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.appGold.opacity(0.3), lineWidth: 1))
                    }

                    let sorted: [PlayerStat] = statsVm.stats.sorted { $0.netPoints < $1.netPoints }
                    let maxNegNet = max(1, sorted.map { -min($0.netPoints, 0) }.max() ?? 1)
                    let maxPosNet = max(1, sorted.map { max($0.netPoints, 0) }.max() ?? 1)

                    ForEach(Array(sorted.enumerated()), id: \.element.id) { idx, stat in
                        PlayerStatCardView(stat: stat, rank: idx + 1, maxNegNet: maxNegNet, maxPosNet: maxPosNet)
                    }

                    // 3) CHART (bottom)
                    if statsVm.stats.count >= 2 {
                        StatsChartSection(stats: statsVm.stats, sortMode: sortMode)
                    }

                    // 4) TEAM WINS OVER TIME (bottom-most, team mode only)
                    let teamGames = vm.games.filter { $0.mode == .team && $0.isCompleted && ($0.winner == "A" || $0.winner == "B") }
                    if teamGames.count >= 2 {
                        TeamWinsTimelineChart(games: teamGames)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .refreshable { await statsVm.load(range: statsRange, groupId: group.id) }
    }

    private var statsRangeSelector: some View {
        let ranges = [("month", "Bu Ay"), ("year", "Bu Yıl"), ("all", "Tüm Zamanlar")]
        return HStack(spacing: 4) {
            ForEach(ranges, id: \.0) { item in
                Button {
                    withAnimation(.snappy) { statsRange = item.0 }
                } label: {
                    Text(item.1)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(statsRange == item.0 ? .white : Color.appTextSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 9)
                                .fill(statsRange == item.0 ? Color.appPrimary : Color.clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.appCardBorder, lineWidth: 1))
    }

    private var statsEmptyView: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle().fill(Color.appPrimary.opacity(0.1)).frame(width: 72, height: 72)
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 28, weight: .light))
                    .foregroundStyle(Color.appPrimary.opacity(0.6))
            }
            VStack(spacing: 6) {
                Text("Henüz İstatistik Yok")
                    .font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.appTextPrimary)
                Text("Bu dönemde tamamlanan oyun bulunmuyor")
                    .font(.system(size: 13)).foregroundStyle(Color.appTextSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(40)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appCardBorder, lineWidth: 1))
    }

    // MARK: - Members Tab

    private var membersTab: some View {
        let currentUserId = AuthService.shared.currentUser?.id ?? 0
        let isCurrentUserOwner = vm.members.contains(where: { $0.id == currentUserId && $0.isOwner })
        let registeredCount = vm.members.filter { !$0.isLegacy }.count
        return ScrollView {
            VStack(spacing: 10) {
                HStack {
                    Text("\(registeredCount) ÜYE")
                        .font(.system(size: 11, weight: .semibold))
                        .kerning(1.4)
                        .foregroundStyle(Color.appTextTertiary)
                    Spacer()
                    Button {
                        showAddGuestSheet = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "person.badge.plus")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Misafir Ekle")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(Color.appPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.appPrimary.opacity(0.12))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.appPrimary.opacity(0.3), lineWidth: 1))
                    }
                }
                .padding(.bottom, 2)

                if vm.isLoading && vm.members.isEmpty {
                    ForEach(0..<4, id: \.self) { _ in ShimmerCard(height: 64) }
                } else {
                    ForEach(vm.members) { member in
                        MemberRow(
                            member: member,
                            isCurrentUser: member.id == currentUserId,
                            canKick: isCurrentUserOwner && member.id != currentUserId && !member.isLegacy,
                            canRemoveGuest: member.isGuest,
                            onKick: { memberToKick = member },
                            onRemoveGuest: { memberToRemoveGuest = member }
                        )
                    }
                }

                Divider()
                    .overlay(Color.appCardBorder)
                    .padding(.vertical, 8)

                inviteCodeCard

                if isCurrentUserOwner {
                    Button { showDeleteAlert = true } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "trash.fill")
                                .font(.system(size: 14))
                            Text("Grubu Sil")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .foregroundStyle(Color.appDanger)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.appDanger.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appDanger.opacity(0.3), lineWidth: 1))
                    }
                    .padding(.top, 4)
                } else {
                    Button { showLeaveAlert = true } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                                .font(.system(size: 14))
                            Text("Gruptan Ayrıl")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .foregroundStyle(Color.appDanger)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.appDanger.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appDanger.opacity(0.3), lineWidth: 1))
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .refreshable { await vm.loadMembers() }
    }

    private var inviteCodeCard: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Davet Kodu")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.appTextTertiary)
                    .textCase(.uppercase)
                    .tracking(0.5)
                Text(group.inviteCode)
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.appTextPrimary)
                    .tracking(2)
            }
            Spacer()
            HStack(spacing: 10) {
                Button {
                    UIPasteboard.general.string = group.inviteCode
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation { codeCopied = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        withAnimation { codeCopied = false }
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill((codeCopied ? Color.appSuccess : Color.appPrimary).opacity(0.15))
                            .frame(width: 40, height: 40)
                        Image(systemName: codeCopied ? "checkmark" : "doc.on.doc.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(codeCopied ? Color.appSuccess : Color.appPrimary)
                            .animation(.snappy, value: codeCopied)
                    }
                }
                .accessibilityLabel("Kopyala")
                ShareLink(item: "Okey 101 grubuma katıl! Davet kodu: \(group.inviteCode)") {
                    ZStack {
                        Circle().fill(Color.appAccent.opacity(0.15)).frame(width: 40, height: 40)
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.appAccent)
                    }
                }
            }
        }
        .padding(16)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appCardBorder, lineWidth: 1))
    }

    // MARK: - Helpers

    private func relativeDate(_ str: String) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let d = f.date(from: str) else { return "Son oyun" }
        let diff = Date().timeIntervalSince(d)
        switch diff {
        case 0..<86400:  return "Bugün"
        case 0..<172800: return "Dün"
        default:         return "\(Int(diff / 86400)) gün önce"
        }
    }
}

// MARK: - Member Row

private struct MemberRow: View {
    let member: GroupMember
    let isCurrentUser: Bool
    let canKick: Bool
    var canRemoveGuest: Bool = false
    let onKick: () -> Void
    var onRemoveGuest: (() -> Void) = {}

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(avatarGradient)
                    .frame(width: 46, height: 46)
                    .shadow(color: Color.black.opacity(0.25), radius: 5, y: 2)
                Text(String(member.nickname.prefix(1)).uppercased())
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                if member.isOwner {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(4)
                        .background(Circle().fill(Color.appGold))
                        .overlay(Circle().stroke(Color.appBg, lineWidth: 2))
                        .offset(x: 16, y: -16)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(member.nickname)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.appTextPrimary)
                    if isCurrentUser {
                        Text("Sen")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color.appPrimary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.appPrimary.opacity(0.15))
                            .clipShape(Capsule())
                    }
                    if member.isOwner {
                        Text("SAHİP")
                            .font(.system(size: 9, weight: .bold))
                            .kerning(0.6)
                            .foregroundStyle(Color.appGold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.appGold.opacity(0.15))
                            .clipShape(Capsule())
                    }
                    if member.isGuest {
                        Text("MİSAFİR")
                            .font(.system(size: 9, weight: .bold))
                            .kerning(0.6)
                            .foregroundStyle(Color.appAccent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.appAccent.opacity(0.15))
                            .clipShape(Capsule())
                    } else if member.isLegacy {
                        Text("GEÇMİŞ")
                            .font(.system(size: 9, weight: .bold))
                            .kerning(0.6)
                            .foregroundStyle(Color.appTextTertiary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.appTextTertiary.opacity(0.15))
                            .clipShape(Capsule())
                    }
                }
                HStack(spacing: 4) {
                    Image(systemName: member.isGuest ? "person.badge.plus" : member.isLegacy ? "clock.arrow.circlepath" : "calendar")
                        .font(.system(size: 10))
                    Text(member.isGuest ? "Misafir oyuncu" : member.isLegacy ? "Geçmiş oyunlardan" : formatJoined(member.joinedAt))
                        .font(.system(size: 12))
                }
                .foregroundStyle(Color.appTextTertiary)
            }

            Spacer()

            if canRemoveGuest {
                Button(action: onRemoveGuest) {
                    Image(systemName: "person.crop.circle.badge.minus")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.appDanger)
                        .frame(width: 36, height: 36)
                        .background(Color.appDanger.opacity(0.12))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Misafiri kaldır")
            } else if canKick {
                Button(action: onKick) {
                    Image(systemName: "person.crop.circle.badge.minus")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.appDanger)
                        .frame(width: 36, height: 36)
                        .background(Color.appDanger.opacity(0.12))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Üyeyi çıkar")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appCardBorder, lineWidth: 1))
    }

    private func formatJoined(_ str: String) -> String {
        let formats = [
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd'T'HH:mm:ssZ",
            "yyyy-MM-dd'T'HH:mm:ss"
        ]
        for fmt in formats {
            let df = DateFormatter()
            df.dateFormat = fmt
            df.locale = Locale(identifier: "en_US_POSIX")
            df.timeZone = TimeZone(identifier: "UTC")
            if let d = df.date(from: str) {
                let out = DateFormatter()
                out.locale = Locale(identifier: "tr_TR")
                out.dateFormat = "d MMM yyyy"
                return "Katıldı: " + out.string(from: d)
            }
        }
        return "Katıldı: " + String(str.prefix(10))
    }

    private var avatarGradient: LinearGradient {
        let p: [[String]] = [
            ["6366F1", "818CF8"], ["3B82F6", "1D4ED8"],
            ["22D3EE", "0EA5E9"], ["10B981", "047857"],
            ["D4A574", "B8895A"], ["EC4899", "BE185D"]
        ]
        let i = abs(member.id.hashValue) % p.count
        return LinearGradient(
            colors: [Color(hex: p[i][0]), Color(hex: p[i][1])],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }
}

// MARK: - Game Row Card

struct GameRowCard: View {
    let game: Game

    var body: some View {
        HStack(spacing: 12) {
            // Date pill (compact)
            VStack(spacing: 1) {
                Text(dateDay)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(Color.appTextPrimary)
                Text(dateMonth)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.appPrimary)
                    .textCase(.uppercase)
                    .tracking(0.5)
            }
            .frame(width: 52)
            .padding(.vertical, 10)
            .background(Color.appPrimary.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: 11))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.appPrimary.opacity(0.25), lineWidth: 1))

            VStack(alignment: .leading, spacing: 7) {
                playerSummaryView
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                HStack(spacing: 8) {
                    Text(game.mode == .team ? "Eşli" : "Tekli")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.appTextSecondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Color.appCardBorder.opacity(0.5))
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                        .fixedSize()

                    if game.handLimit > 0 {
                        HStack(spacing: 3) {
                            Image(systemName: "flag.fill").font(.system(size: 10)).foregroundStyle(Color.appTextTertiary)
                            Text("\(game.handLimit) el").font(.system(size: 12)).foregroundStyle(Color.appTextSecondary)
                        }
                        .fixedSize()
                    }
                    Text("·")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appTextTertiary)
                    Text(relativeAge)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appTextTertiary)
                        .lineLimit(1)
                        .fixedSize()
                    if !game.isCompleted {
                        Circle()
                            .fill(Color.appAccent)
                            .frame(width: 6, height: 6)
                    }
                }
            }

            Spacer(minLength: 4)

            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.appTextTertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appCardBorder, lineWidth: 1))
    }

    @ViewBuilder
    private var playerSummaryView: some View {
        if game.mode == .team {
            let aWon = game.winner == "A"
            let bWon = game.winner == "B"
            HStack(spacing: 6) {
                if aWon {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.appGold)
                }
                Text(game.teamAName)
                    .font(.system(size: 17, weight: aWon ? .bold : .semibold))
                    .foregroundStyle(aWon ? Color.appGold : Color.appTextPrimary)
                Text("vs")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.appTextTertiary)
                Text(game.teamBName)
                    .font(.system(size: 17, weight: bWon ? .bold : .semibold))
                    .foregroundStyle(bWon ? Color.appGold : Color.appTextPrimary)
                if bWon {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.appGold)
                }
            }
        } else {
            Text([game.p1, game.p2, game.p3, game.p4].filter { !$0.isEmpty }.joined(separator: ", "))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.appTextPrimary)
        }
    }

    private var parsedDate: Date? {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = iso.date(from: game.createdAt) { return d }
        iso.formatOptions = [.withInternetDateTime]
        if let d = iso.date(from: game.createdAt) { return d }
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(identifier: "UTC")
        for fmt in ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd"] {
            df.dateFormat = fmt
            if let d = df.date(from: game.createdAt) { return d }
        }
        return nil
    }
    private var dateDay: String {
        guard let d = parsedDate else { return "—" }
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "tr_TR")
        fmt.dateFormat = "d"
        return fmt.string(from: d)
    }
    private var dateMonth: String {
        guard let d = parsedDate else { return "" }
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "tr_TR")
        fmt.dateFormat = "MMM"
        return fmt.string(from: d)
    }
    private var relativeAge: String {
        guard let d = parsedDate else { return "" }
        let diff = Date().timeIntervalSince(d)
        switch diff {
        case 0..<3600:   return "Az önce"
        case 0..<86400:  return "Bugün"
        case 0..<172800: return "Dün"
        default:         return "\(Int(diff / 86400)) gün önce"
        }
    }

}

// MARK: - View Model

@MainActor
class GroupDetailViewModel: ObservableObject {
    let groupId: Int
    @Published var members: [GroupMember] = []
    @Published var games: [Game] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    init(groupId: Int) {
        self.groupId = groupId
    }

    func load() async {
        isLoading = true
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.loadMembers() }
            group.addTask { await self.loadGames() }
        }
        isLoading = false
    }

    func loadMembers() async {
        do {
            struct Resp: Decodable { let ok: Bool?; let members: [GroupMember] }
            let r: Resp = try await APIClient.shared.get(
                "groups/members",
                params: ["group_id": String(groupId)]
            )
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                self.members = r.members
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadGames() async {
        do {
            struct Resp: Decodable { let ok: Bool?; let games: [Game] }
            let r: Resp = try await APIClient.shared.get(
                "games/list",
                params: ["group_id": String(groupId)]
            )
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                self.games = r.games
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func kickMember(userId: Int) async {
        do {
            struct Resp: Decodable { let ok: Bool? }
            let _: Resp = try await APIClient.shared.request(
                "groups/kick",
                method: "POST",
                body: ["group_id": groupId, "user_id": userId]
            )
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            await loadMembers()
        } catch {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            errorMessage = error.localizedDescription
        }
    }

    func deleteGame(gameId: Int) async {
        do {
            let _: MessageResponse = try await APIClient.shared.request(
                "games/delete",
                method: "POST",
                body: ["id": gameId]
            )
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                games.removeAll { $0.id == gameId }
            }
        } catch {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            errorMessage = error.localizedDescription
        }
    }

    func leaveGroup() async {
        do {
            struct Resp: Decodable { let ok: Bool? }
            let _: Resp = try await APIClient.shared.request(
                "groups/leave",
                method: "POST",
                body: ["group_id": groupId]
            )
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteGroup() async {
        do {
            struct Resp: Decodable { let ok: Bool? }
            let _: Resp = try await APIClient.shared.request(
                "groups/delete",
                method: "POST",
                body: ["group_id": groupId]
            )
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func removeGuest(nickname: String) async {
        do {
            let _: MessageResponse = try await APIClient.shared.request(
                "groups/remove-guest",
                method: "POST",
                body: ["group_id": groupId, "nickname": nickname]
            )
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            await loadMembers()
        } catch {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - AddGuestSheet

private struct AddGuestSheet: View {
    let groupId: Int
    let onAdded: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var nickname = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()

                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color.appAccent.opacity(0.12))
                                .frame(width: 64, height: 64)
                            Image(systemName: "person.badge.plus")
                                .font(.system(size: 26, weight: .semibold))
                                .foregroundStyle(Color.appAccent)
                        }
                        Text("Misafir Oyuncu Ekle")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(Color.appTextPrimary)
                        Text("Hesap açmadan oyuna katılabilir.\nOynadıktan sonra istatistiklerine göre görünür.")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.appTextSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 16)

                    HStack(spacing: 12) {
                        Image(systemName: "person.fill")
                            .font(.system(size: 15))
                            .foregroundStyle(Color.appAccent)
                            .frame(width: 22)
                        TextField("İsim (örn: Ahmet)", text: $nickname)
                            .font(.system(size: 15))
                            .foregroundStyle(Color.appTextPrimary)
                            .tint(Color.appAccent)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.words)
                            .submitLabel(.done)
                            .onSubmit { Task { await addGuest() } }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
                    .background(Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.appAccent.opacity(0.4), lineWidth: 1.5))
                    .padding(.horizontal, 24)

                    if let error = errorMessage {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 13))
                            Text(error)
                                .font(.system(size: 13))
                        }
                        .foregroundStyle(Color.appDanger)
                        .padding(.horizontal, 24)
                    }

                    Button {
                        Task { await addGuest() }
                    } label: {
                        HStack(spacing: 8) {
                            if isLoading {
                                ProgressView().progressViewStyle(.circular).tint(.white).scaleEffect(0.85)
                            } else {
                                Image(systemName: "person.badge.plus")
                                    .font(.system(size: 14, weight: .semibold))
                                Text("Ekle")
                                    .font(.system(size: 16, weight: .bold))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(nickname.trimmingCharacters(in: .whitespaces).count >= 2
                            ? LinearGradient(colors: [Color.appAccent, Color.appPrimary], startPoint: .leading, endPoint: .trailing)
                            : LinearGradient(colors: [Color.appCardBorder, Color.appCardBorder], startPoint: .leading, endPoint: .trailing))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .shadow(color: nickname.count >= 2 ? Color.appAccent.opacity(0.3) : .clear, radius: 10, y: 4)
                    }
                    .disabled(nickname.trimmingCharacters(in: .whitespaces).count < 2 || isLoading)
                    .padding(.horizontal, 24)

                    Spacer()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") { dismiss() }
                        .foregroundStyle(Color.appTextSecondary)
                }
            }
        }
    }

    private func addGuest() async {
        let name = nickname.trimmingCharacters(in: .whitespaces)
        guard name.count >= 2 else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let _: MessageResponse = try await APIClient.shared.request(
                "groups/add-guest",
                method: "POST",
                body: ["group_id": groupId, "nickname": name]
            )
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            onAdded()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Team Wins Timeline Chart

struct TeamWinsTimelineChart: View {
    let games: [Game]

    private struct Point: Identifiable {
        let id = UUID()
        let date: Date
        let gameIndex: Int       // 1-based, in chronological order
        let team: String         // teamA name or teamB name (for legend)
        let cumulative: Int      // cumulative win count for that team
    }

    private var teamAName: String { games.last?.teamAName ?? "A Takımı" }
    private var teamBName: String { games.last?.teamBName ?? "B Takımı" }

    private var points: [Point] {
        // Sort chronologically (oldest → newest)
        let sorted = games.sorted { lhs, rhs in
            (Self.parseDate(lhs.createdAt) ?? .distantPast) < (Self.parseDate(rhs.createdAt) ?? .distantPast)
        }
        var aWins = 0, bWins = 0
        var out: [Point] = []
        // Seed with a zero point so the chart starts at 0 wins
        if let first = sorted.first, let firstDate = Self.parseDate(first.createdAt) {
            out.append(Point(date: firstDate.addingTimeInterval(-1), gameIndex: 0, team: teamAName, cumulative: 0))
            out.append(Point(date: firstDate.addingTimeInterval(-1), gameIndex: 0, team: teamBName, cumulative: 0))
        }
        for (idx, g) in sorted.enumerated() {
            guard let d = Self.parseDate(g.createdAt) else { continue }
            if g.winner == "A" { aWins += 1 } else if g.winner == "B" { bWins += 1 }
            out.append(Point(date: d, gameIndex: idx + 1, team: teamAName, cumulative: aWins))
            out.append(Point(date: d, gameIndex: idx + 1, team: teamBName, cumulative: bWins))
        }
        return out
    }

    private var totalA: Int {
        games.reduce(0) { $0 + ($1.winner == "A" ? 1 : 0) }
    }
    private var totalB: Int {
        games.reduce(0) { $0 + ($1.winner == "B" ? 1 : 0) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Takım Kazanma Grafiği")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.appTextPrimary)
                    Text("Zaman içinde toplam galibiyet")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appTextTertiary)
                }
                Spacer()
            }

            // Legend + totals
            HStack(spacing: 16) {
                legendRow(color: Color.teamA, name: teamAName, count: totalA, leading: totalA >= totalB)
                legendRow(color: Color.teamB, name: teamBName, count: totalB, leading: totalB > totalA)
                Spacer()
            }

            Chart(points) { p in
                LineMark(
                    x: .value("Oyun", p.gameIndex),
                    y: .value("Galibiyet", p.cumulative)
                )
                .foregroundStyle(by: .value("Takım", p.team))
                .interpolationMethod(.stepEnd)
                .lineStyle(StrokeStyle(lineWidth: 2.5))
                .symbol(by: .value("Takım", p.team))

                PointMark(
                    x: .value("Oyun", p.gameIndex),
                    y: .value("Galibiyet", p.cumulative)
                )
                .foregroundStyle(by: .value("Takım", p.team))
                .symbolSize(40)
            }
            .chartForegroundStyleScale([
                teamAName: Color.teamA,
                teamBName: Color.teamB
            ])
            .chartLegend(.hidden)
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 6)) { value in
                    AxisGridLine().foregroundStyle(Color.appCardBorder.opacity(0.5))
                    AxisTick().foregroundStyle(Color.appCardBorder)
                    AxisValueLabel {
                        if let i = value.as(Int.self) {
                            Text("#\(i)")
                                .font(.system(size: 10))
                                .foregroundStyle(Color.appTextTertiary)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 5)) { value in
                    AxisGridLine().foregroundStyle(Color.appCardBorder.opacity(0.5))
                    AxisValueLabel {
                        if let i = value.as(Int.self) {
                            Text("\(i)")
                                .font(.system(size: 10))
                                .foregroundStyle(Color.appTextTertiary)
                        }
                    }
                }
            }
            .frame(height: 220)
        }
        .padding(16)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appCardBorder, lineWidth: 1))
    }

    @ViewBuilder
    private func legendRow(color: Color, name: String, count: Int, leading: Bool) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 14, height: 4)
            Text(name)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.appTextPrimary)
                .lineLimit(1)
            Text("\(count)")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(leading ? Color.appGold : Color.appTextSecondary)
            if leading && count > 0 {
                Image(systemName: "crown.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(Color.appGold)
            }
        }
    }

    private static func parseDate(_ s: String) -> Date? {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = iso.date(from: s) { return d }
        iso.formatOptions = [.withInternetDateTime]
        if let d = iso.date(from: s) { return d }
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(identifier: "UTC")
        for fmt in ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd"] {
            df.dateFormat = fmt
            if let d = df.date(from: s) { return d }
        }
        return nil
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        GroupDetailView(group: AppGroup(
            id: 1,
            name: "Cuma Gecesi Oyuncuları",
            inviteCode: "H488L6E6",
            memberCount: 4,
            lastGameAt: nil
        ))
    }
}
