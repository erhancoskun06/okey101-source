import SwiftUI
import Charts

// MARK: - TeamPairsSection (top of stats tab)

struct TeamPairsSection: View {
    let pairs: [TeamPairStat]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "person.2.circle.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.teamA)
                Text("Takım Sıralaması")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.appTextPrimary)
                Spacer()
                Text("\(pairs.count) takım")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.appTextTertiary)
            }

            VStack(spacing: 8) {
                ForEach(Array(pairs.prefix(6).enumerated()), id: \.element.id) { idx, pair in
                    TeamPairRow(pair: pair, rank: idx + 1)
                }
            }
        }
    }
}

struct TeamPairRow: View {
    let pair: TeamPairStat
    let rank: Int

    private var rankColor: Color {
        switch rank {
        case 1: return Color.appGold
        case 2: return Color.appTextSecondary
        case 3: return Color(hex: "B08D57")
        default: return Color.appTextTertiary
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            // Rank
            ZStack {
                Circle()
                    .fill(rankColor.opacity(0.15))
                    .frame(width: 30, height: 30)
                if rank == 1 {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(rankColor)
                } else {
                    Text("\(rank)")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(rankColor)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("\(pair.p1) & \(pair.p2)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("\(pair.games) oyun • %\(Int(pair.winRate.rounded())) kazanma")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.appTextSecondary)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(pair.wins)")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.appSuccess)
                Text("galibiyet")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(Color.appTextTertiary)
                    .textCase(.uppercase)
                    .kerning(0.5)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.appCardBorder, lineWidth: 1))
    }
}

// MARK: - StatsChartSection (bottom of stats tab)

struct StatsChartSection: View {
    let stats: [PlayerStat]
    let sortMode: StatSortMode

    private var data: [PlayerStat] {
        switch sortMode {
        case .winRate:
            return stats.sorted { $0.winRate > $1.winRate }.prefix(8).map { $0 }
        case .netPoints:
            return stats.sorted { $0.netPoints < $1.netPoints }.prefix(8).map { $0 }
        }
    }

    private var title: String {
        sortMode == .winRate ? "Kazanma Oranı" : "Net Puan"
    }

    private var unit: String {
        sortMode == .winRate ? "%" : ""
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.appPrimary)
                Text("Grafik — \(title)")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.appTextPrimary)
                Spacer()
            }

            Chart(data) { stat in
                BarMark(
                    x: .value("Değer", chartValue(for: stat)),
                    y: .value("Oyuncu", String(stat.name.prefix(10)))
                )
                .foregroundStyle(LinearGradient.primaryGradient)
                .cornerRadius(6)
                .annotation(position: .trailing, alignment: .leading) {
                    Text("\(formattedValue(for: stat))\(unit)")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.appTextSecondary)
                        .padding(.leading, 4)
                }
            }
            .chartYAxis {
                AxisMarks(preset: .extended, position: .leading) { _ in
                    AxisValueLabel()
                        .foregroundStyle(Color.appTextSecondary)
                }
            }
            .chartXAxis {
                AxisMarks { _ in
                    AxisGridLine().foregroundStyle(Color.appCardBorder.opacity(0.6))
                    AxisValueLabel().foregroundStyle(Color.appTextTertiary)
                }
            }
            .frame(height: CGFloat(data.count) * 36 + 40)
            .padding(14)
            .background(Color.appCard)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appCardBorder, lineWidth: 1))
        }
    }

    private func chartValue(for stat: PlayerStat) -> Double {
        sortMode == .winRate ? stat.winRate : Double(stat.netPoints)
    }

    private func formattedValue(for stat: PlayerStat) -> String {
        sortMode == .winRate
            ? "\(Int(stat.winRate.rounded()))"
            : (stat.netPoints > 0 ? "+\(stat.netPoints)" : "\(stat.netPoints)")
    }
}

// MARK: - StatsView
struct StatsView: View {
    @StateObject private var vm = StatsViewModel()
    @State private var selectedRange = "all"
    @State private var sortMode: StatSortMode = .winRate

    let ranges = [("month", "Bu Ay"), ("year", "Bu Yıl"), ("all", "Tüm Zamanlar")]

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        // Range selector
                        rangeSelector

                        if vm.isLoading {
                            loadingSection
                        } else if vm.stats.isEmpty {
                            emptyState
                        } else {
                            // KPI row
                            kpiRow

                            // Rankings
                            playerSection
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 100)
                }
                .refreshable {
                    await vm.load(range: selectedRange, groupId: vm.selectedGroupId)
                }
            }
            .navigationTitle("İstatistikler")
            .navigationBarTitleDisplayMode(.large)
        }
        .task {
            await vm.load(range: selectedRange, groupId: vm.selectedGroupId)
        }
        .onChange(of: selectedRange) { newRange in
            Task { await vm.load(range: newRange, groupId: vm.selectedGroupId) }
        }
    }

    // MARK: - Range Selector
    var rangeSelector: some View {
        HStack(spacing: 8) {
            ForEach(ranges, id: \.0) { range in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        selectedRange = range.0
                    }
                } label: {
                    Text(range.1)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(selectedRange == range.0 ? .white : Color.appTextSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            Group {
                                if selectedRange == range.0 {
                                    LinearGradient.primaryGradient
                                } else {
                                    Color.clear
                                }
                            }
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(
                                    selectedRange == range.0 ? Color.clear : Color.appCardBorder,
                                    lineWidth: 1
                                )
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.appCardBorder, lineWidth: 1)
        )
    }

    // MARK: - KPI Row
    var kpiRow: some View {
        HStack(spacing: 10) {
            KPICard(
                icon: "gamecontroller.fill",
                iconColor: Color.appPrimary,
                value: "\(vm.totalGames)",
                label: "Toplam Oyun"
            )
            KPICard(
                icon: "checkmark.circle.fill",
                iconColor: Color.appSuccess,
                value: "\(vm.completedGames)",
                label: "Tamamlanan"
            )
            KPICard(
                icon: "person.2.fill",
                iconColor: Color.appGold,
                value: "\(vm.stats.count)",
                label: "Oyuncu"
            )
        }
    }

    // MARK: - Player Section
    var playerSection: some View {
        VStack(spacing: 12) {
            // Header with sort picker
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Oyuncu Sıralaması")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Color.appTextPrimary)
                    Text("\(vm.stats.count) oyuncu")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appTextSecondary)
                }

                Spacer()

                // Sort picker
                Menu {
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            sortMode = .winRate
                        }
                    } label: {
                        Label("Kazanma Oranı", systemImage: sortMode == .winRate ? "checkmark" : "")
                    }
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            sortMode = .netPoints
                        }
                    } label: {
                        Label("Net Puan", systemImage: sortMode == .netPoints ? "checkmark" : "")
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.up.arrow.down")
                            .font(.system(size: 11, weight: .semibold))
                        Text(sortMode == .winRate ? "Kazanma %" : "Net Puan")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(Color.appPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Color.appPrimary.opacity(0.12))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.appPrimary.opacity(0.3), lineWidth: 1))
                }
            }

            // Player cards
            let sorted = sortedStats
            let maxNegNet = max(1, sorted.map { -min($0.netPoints, 0) }.max() ?? 1)
            let maxPosNet = max(1, sorted.map { max($0.netPoints, 0) }.max() ?? 1)
            ForEach(Array(sorted.enumerated()), id: \.element.id) { index, stat in
                PlayerStatCardView(stat: stat, rank: index + 1, maxNegNet: maxNegNet, maxPosNet: maxPosNet)
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .offset(y: 20)),
                        removal: .opacity
                    ))
            }
        }
    }

    var sortedStats: [PlayerStat] {
        switch sortMode {
        case .winRate:
            return vm.stats.sorted { $0.winRate > $1.winRate }
        case .netPoints:
            return vm.stats.sorted { $0.netPoints < $1.netPoints }
        }
    }

    // MARK: - Loading State
    var loadingSection: some View {
        VStack(spacing: 12) {
            // KPI shimmer
            HStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { _ in
                    ShimmerCard(height: 88)
                }
            }
            // Player card shimmers
            ForEach(0..<4, id: \.self) { _ in
                ShimmerCard(height: 160)
            }
        }
    }

    // MARK: - Empty State
    var emptyState: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.appPrimary.opacity(0.1))
                    .frame(width: 80, height: 80)
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 32, weight: .light))
                    .foregroundStyle(Color.appPrimary.opacity(0.6))
            }
            VStack(spacing: 6) {
                Text("Henüz İstatistik Yok")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                Text("Bu dönemde tamamlanan oyun bulunmuyor")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.appTextSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(48)
        .frame(maxWidth: .infinity)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appCardBorder, lineWidth: 1))
    }
}

// MARK: - Sort Mode
enum StatSortMode {
    case winRate, netPoints
}

// MARK: - KPI Card
struct KPICard: View {
    let icon: String
    let iconColor: Color
    let value: String
    let label: String

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 30, height: 30)
                Image(systemName: icon)
                    .font(.system(size: 13))
                    .foregroundStyle(iconColor)
            }

            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundStyle(Color.appTextPrimary)
                    .contentTransition(.numericText())
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.appTextSecondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.appCardBorder, lineWidth: 1)
        )
    }
}

// MARK: - StatsViewModel
@MainActor
class StatsViewModel: ObservableObject {
    @Published var stats: [PlayerStat] = []
    @Published var teamPairs: [TeamPairStat] = []
    @Published var isLoading = false
    @Published var selectedGroupId: Int? = nil
    @Published var totalGames = 0
    @Published var completedGames = 0
    @Published var errorMessage: String? = nil

    private var currentRange = "all"

    func load(range: String, groupId: Int?) async {
        currentRange = range
        selectedGroupId = groupId
        isLoading = true
        errorMessage = nil

        do {
            var params: [String: String] = ["range": range]
            if let gid = groupId {
                params["group_id"] = "\(gid)"
            }

            struct StatsResponse: Decodable {
                let ok: Bool?
                let stats: [PlayerStat]?
                let players: [PlayerStat]?
                let teamPairs: [TeamPairStat]?
                let totalGames: Int?
                let completedGames: Int?
                let total_games: Int?
                let completed_games: Int?
                let team_pairs: [TeamPairStat]?
            }

            let r: StatsResponse = try await APIClient.shared.get("stats/players", params: params)
            let list = r.stats ?? r.players ?? []
            self.stats = list
            self.teamPairs = r.teamPairs ?? r.team_pairs ?? []
            self.totalGames = r.totalGames ?? r.total_games ?? 0
            self.completedGames = r.completedGames ?? r.completed_games ?? 0
#if DEBUG
            print("[Stats] range=\(range) gid=\(groupId ?? -1) -> players=\(list.count) total=\(self.totalGames) completed=\(self.completedGames)")
#endif
        } catch {
            self.errorMessage = error.localizedDescription
#if DEBUG
            print("[Stats] load error: \(error)")
#endif
        }

        isLoading = false
    }
}
