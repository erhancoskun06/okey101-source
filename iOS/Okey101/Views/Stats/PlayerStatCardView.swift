import SwiftUI

// MARK: - PlayerStatCardView
struct PlayerStatCardView: View {
    let stat: PlayerStat
    let rank: Int
    var maxNegNet: Int = 1
    var maxPosNet: Int = 1

    @State private var animateBar = false

    private var netDisplay: String {
        stat.netPoints > 0 ? "+\(stat.netPoints)" : "\(stat.netPoints)"
    }
    private var netColor: Color {
        stat.netPoints < 0 ? Color.appSuccess : (stat.netPoints > 0 ? Color.softWarn : Color.appTextSecondary)
    }

    var body: some View {
        VStack(spacing: 14) {
            if rank == 1 { championBanner }
            headerRow
            winRateBar
            statsGrid
        }
        .padding(rank == 1 ? 18 : 16)
        .background(
            ZStack {
                Color.appCard
                if rank == 1 {
                    LinearGradient(
                        colors: [Color.appGold.opacity(0.18), Color.appGold.opacity(0.04)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                }
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.lg)
                .stroke(
                    rank == 1 ? Color.appGold.opacity(0.7) : Color.appCardBorder,
                    lineWidth: rank == 1 ? 2 : 1
                )
        )
        .shadow(
            color: rank == 1 ? Color.appGold.opacity(0.28) : .clear,
            radius: rank == 1 ? 22 : 0, y: 6
        )
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(Double(rank - 1) * 0.08)) {
                animateBar = true
            }
        }
    }

    var championBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "crown.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.appGold)
            Text("Şampiyon")
                .font(.system(size: 12, weight: .black))
                .foregroundStyle(Color.appGold)
                .textCase(.uppercase)
                .tracking(1.2)
            Spacer()
            Text("#1")
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundStyle(Color.appGold)
        }
    }

    var headerRow: some View {
        HStack(spacing: 12) {
            if rank != 1 {
                Text("#\(rank)")
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundStyle(rankTextColor)
                    .frame(width: 28)
            }

            ZStack(alignment: .top) {
                PlayerAvatarView(name: stat.name, size: rank == 1 ? 64 : 46)
                    .overlay(
                        Circle()
                            .stroke(rank == 1 ? Color.appGold : Color.clear, lineWidth: 2.5)
                    )
                if rank == 1 {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color.appGold, Color.appGoldDark],
                                startPoint: .top, endPoint: .bottom
                            )
                        )
                        .shadow(color: Color.appGold.opacity(0.6), radius: 6, y: 2)
                        .offset(y: -22)
                }
            }
            .padding(.top, rank == 1 ? 10 : 0)

            VStack(alignment: .leading, spacing: 3) {
                Text(stat.name)
                    .font(.system(size: rank == 1 ? 19 : 16, weight: rank == 1 ? .bold : .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                    .lineLimit(1)

                HStack(spacing: 4) {
                    Image(systemName: "gamecontroller")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.appTextTertiary)
                    Text("\(stat.gamesCompleted) oyun")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appTextSecondary)
                    Text("•")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appTextTertiary)
                    Image(systemName: "trophy")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.appTextTertiary)
                    Text("\(stat.wins) kazanma")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appTextSecondary)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(netDisplay)
                    .font(.system(size: rank == 1 ? 32 : 26, weight: .black, design: .rounded))
                    .foregroundStyle(netColor)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                Text("net puan")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Color.appTextTertiary)
            }
        }
    }

    var winRateBar: some View {
        GeometryReader { geo in
            let half = geo.size.width / 2
            let scale: Int = stat.netPoints < 0 ? max(maxNegNet, 1) : max(maxPosNet, 1)
            let ratio = CGFloat(min(Double(abs(stat.netPoints)) / Double(scale), 1.0))
            let fillWidth = animateBar ? half * ratio : 0
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.appCardBorder)
                    .frame(height: 7)

                if stat.netPoints < 0 {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.appSuccess)
                        .frame(width: fillWidth, height: 7)
                        .offset(x: half - fillWidth)
                        .animation(.spring(response: 0.6, dampingFraction: 0.7), value: animateBar)
                } else if stat.netPoints > 0 {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.softWarn)
                        .frame(width: fillWidth, height: 7)
                        .offset(x: half)
                        .animation(.spring(response: 0.6, dampingFraction: 0.7), value: animateBar)
                }

                Rectangle()
                    .fill(Color.appTextTertiary)
                    .frame(width: 1.5, height: 12)
                    .offset(x: half - 0.75, y: -2.5)
            }
        }
        .frame(height: 7)
    }

    var statsGrid: some View {
        HStack(spacing: 0) {
            StatCell(
                label: "Ort El",
                value: String(format: "%.1f", stat.avgHandNet),
                valueColor: stat.avgHandNet < 0 ? Color.appSuccess : Color.softWarn,
                icon: "number.circle"
            )
            StatDivider()
            StatCell(
                label: "Baraj",
                value: "\(stat.barajCount)",
                valueColor: Color.softWarn,
                icon: "xmark.circle"
            )
            StatDivider()
            StatCell(
                label: "Kazanma",
                value: String(format: "%.0f%%", stat.winRate),
                valueColor: stat.winRate >= 60 ? Color.appSuccess :
                            stat.winRate >= 40 ? Color.appGold : Color.appTextSecondary,
                icon: "trophy.fill"
            )
        }
        .padding(.top, 4)
    }

    var rankTextColor: Color {
        switch rank {
        case 1: return Color.appGold
        case 2: return Color.appTextSecondary
        case 3: return Color.appGoldDark
        default: return Color.appTextTertiary
        }
    }
}

// MARK: - StatCell
struct StatCell: View {
    let label: String
    let value: String
    let valueColor: Color
    let icon: String

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundStyle(Color.appTextTertiary)

            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(valueColor)
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Color.appTextTertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - StatDivider
struct StatDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.appCardBorder)
            .frame(width: 1, height: 44)
    }
}

#if DEBUG
#Preview {
    ScrollView {
        VStack(spacing: 12) {
            PlayerStatCardView(
                stat: PlayerStat(
                    name: "Ali Demir",
                    gamesTotal: 10,
                    gamesCompleted: 8,
                    wins: 5,
                    winRate: 62.5,
                    handsTotal: 120,
                    netPoints: -245,
                    avgHandNet: -28.1,
                    barajCount: 3,
                    finishedCount: 2,
                    teamFinishedHands: 15
                ),
                rank: 1,
                maxNegNet: 245,
                maxPosNet: 180
            )
            PlayerStatCardView(
                stat: PlayerStat(
                    name: "Zeynep Kaya",
                    gamesTotal: 8,
                    gamesCompleted: 7,
                    wins: 3,
                    winRate: 42.8,
                    handsTotal: 95,
                    netPoints: 180,
                    avgHandNet: 25.7,
                    barajCount: 1,
                    finishedCount: 5,
                    teamFinishedHands: 12
                ),
                rank: 2,
                maxNegNet: 245,
                maxPosNet: 180
            )
        }
        .padding()
    }
    .background(Color.appBg)
}
#endif
