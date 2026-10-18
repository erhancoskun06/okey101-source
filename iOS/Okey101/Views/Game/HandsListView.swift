import SwiftUI

// MARK: - HandsListView

struct HandsListView: View {
    let hands: [Hand]
    let game: Game
    var onEdit: (Hand) -> Void
    var onDelete: (Hand) -> Void

    private var sortedHands: [Hand] {
        hands.sorted { $0.handNo > $1.handNo }
    }

    private var durations: [Int: Int] {
        GameLogicService.handDurations(game: game, hands: hands)
    }

    var body: some View {
        VStack(spacing: 0) {
            if hands.isEmpty {
                EmptyHandsView()
            } else {
                // Section header
                HStack(alignment: .center) {
                    HStack(spacing: 6) {
                        Image(systemName: "rectangle.stack.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.appTextTertiary)
                        Text("Oynanan Eller")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.appTextTertiary)
                            .textCase(.uppercase)
                            .kerning(0.5)
                    }
                    Spacer()
                    // Progress bar + count
                    HStack(spacing: 8) {
                        HandProgressBar(current: hands.count, total: game.handLimit)
                            .frame(width: 60, height: 4)
                        Text("\(hands.count)/\(game.handLimit)")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.appPrimaryLight)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.appPrimary.opacity(0.15))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Color.appPrimary.opacity(0.3), lineWidth: 1))
                    }
                }
                .padding(.bottom, 12)

                LazyVStack(spacing: 8) {
                    ForEach(sortedHands) { hand in
                        HandRowView(hand: hand, game: game, duration: durations[hand.id])
                            .contextMenu {
                                Button {
                                    onEdit(hand)
                                } label: {
                                    Label("Düzenle", systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                        onDelete(hand)
                                    }
                                } label: {
                                    Label("Eli Sil", systemImage: "trash")
                                }
                            }
                            .onTapGesture { onEdit(hand) }
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .move(edge: .top)),
                                removal: .opacity.combined(with: .move(edge: .trailing))
                            ))
                    }
                }
            }
        }
    }
}

// MARK: - HandProgressBar

struct HandProgressBar: View {
    let current: Int
    let total: Int

    private var progress: Double {
        guard total > 0 else { return 0 }
        return min(Double(current) / Double(total), 1.0)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.appCardBorder)
                RoundedRectangle(cornerRadius: 2)
                    .fill(LinearGradient.primaryGradient)
                    .frame(width: geo.size.width * progress)
                    .animation(.spring(response: 0.5, dampingFraction: 0.7), value: progress)
            }
        }
    }
}

// MARK: - EmptyHandsView

struct EmptyHandsView: View {
    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.appPrimary.opacity(0.08))
                    .frame(width: 70, height: 70)
                Image(systemName: "rectangle.stack.badge.plus")
                    .font(.system(size: 28, weight: .light))
                    .foregroundStyle(Color.appTextTertiary)
            }

            VStack(spacing: 6) {
                Text("Henüz el girilmedi")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.appTextSecondary)
                Text("Yukarıdaki butona basarak\nilk eli girin")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.appTextTertiary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.lg)
                .stroke(
                    Color.appCardBorder.opacity(0.8),
                    style: StrokeStyle(lineWidth: 1, dash: [6, 4])
                )
        )
    }
}

// MARK: - HandRowView

struct HandRowView: View {
    let hand: Hand
    let game: Game
    var duration: Int? = nil

    private func formattedTime(_ iso: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: iso) {
            let rel = RelativeDateTimeFormatter()
            rel.unitsStyle = .abbreviated
            return rel.localizedString(for: date, relativeTo: Date())
        }
        return ""
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header: hand number chip + footer info
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 6) {
                    Text("EL")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(Color.appPrimaryLight.opacity(0.8))
                        .kerning(0.5)
                    Text("\(hand.handNo)")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.appPrimaryLight)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.appPrimary.opacity(0.15))
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.appPrimary.opacity(0.3), lineWidth: 1))

                if let duration {
                    HStack(spacing: 4) {
                        Image(systemName: "timer")
                            .font(.system(size: 10))
                        Text(GameLogicService.formatDuration(duration))
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(Color.appGold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.appGold.opacity(0.12))
                    .clipShape(Capsule())
                }

                Spacer(minLength: 0)

                if hand.enteredByName != nil || !hand.createdAt.isEmpty {
                    HStack(spacing: 5) {
                        if let name = hand.enteredByName {
                            Image(systemName: "person.fill")
                                .font(.system(size: 9))
                            Text(name)
                                .font(.system(size: 11))
                                .lineLimit(1)
                        }
                        if !hand.createdAt.isEmpty {
                            Text("•").font(.system(size: 10))
                            Text(formattedTime(hand.createdAt))
                                .font(.system(size: 11))
                        }
                    }
                    .foregroundStyle(Color.appTextTertiary)
                }
            }

            // Score display — full width
            if game.mode == .team {
                HStack(spacing: 0) {
                    TeamScoreCell(
                        name: game.teamAName,
                        score: hand.teamAPoints,
                        color: Color.teamA,
                        alignment: .leading
                    )
                    Text("VS")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(Color.appTextTertiary)
                        .kerning(1)
                        .padding(.horizontal, 12)
                    TeamScoreCell(
                        name: game.teamBName,
                        score: hand.teamBPoints,
                        color: Color.teamB,
                        alignment: .trailing
                    )
                }
            } else {
                HStack(spacing: 8) {
                    ForEach(1...game.activePlayerCount, id: \.self) { i in
                        SoloHandScore(
                            name: String(game.playerName(at: i).prefix(6)),
                            score: hand.points(for: i),
                            hasBaaj: hand.baraj(for: i),
                            hasFinished: hand.finished(for: i),
                            playerIndex: i
                        )
                    }
                }
            }

            // Badges row — team mode: split left (A) / right (B)
            if game.mode == .team {
                let teamABaraj = [1, 2].filter { hand.baraj(for: $0) }
                let teamBBaraj = [3, 4].filter { hand.baraj(for: $0) }
                let aFinished = hand.teamAFinished == 1
                let bFinished = hand.teamBFinished == 1
                let teamADouble = [1, 2].filter { hand.isDouble(for: $0) }
                let teamBDouble = [3, 4].filter { hand.isDouble(for: $0) }
                let aFinisher = [1, 2].first { hand.finished(for: $0) }
                let bFinisher = [3, 4].first { hand.finished(for: $0) }
                if !teamABaraj.isEmpty || !teamBBaraj.isEmpty || !teamADouble.isEmpty || !teamBDouble.isEmpty || aFinished || bFinished {
                    HStack(alignment: .top, spacing: 10) {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(teamABaraj, id: \.self) { i in
                                BadgeChip(
                                    icon: "exclamationmark.triangle.fill",
                                    text: "\(game.playerName(at: i)) Baraj",
                                    color: Color.appDanger
                                )
                            }
                            ForEach(teamADouble, id: \.self) { i in
                                BadgeChip(
                                    icon: "2.circle.fill",
                                    text: "\(game.playerName(at: i)) Çift",
                                    color: Color.appGold
                                )
                            }
                            if aFinished {
                                BadgeChip(
                                    icon: "flag.fill",
                                    text: aFinisher.map { "\(game.playerName(at: $0)) bitirdi" } ?? "\(game.teamAName) bitirdi",
                                    color: Color.teamA
                                )
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        VStack(alignment: .trailing, spacing: 6) {
                            ForEach(teamBBaraj, id: \.self) { i in
                                BadgeChip(
                                    icon: "exclamationmark.triangle.fill",
                                    text: "\(game.playerName(at: i)) Baraj",
                                    color: Color.appDanger
                                )
                            }
                            ForEach(teamBDouble, id: \.self) { i in
                                BadgeChip(
                                    icon: "2.circle.fill",
                                    text: "\(game.playerName(at: i)) Çift",
                                    color: Color.appGold
                                )
                            }
                            if bFinished {
                                BadgeChip(
                                    icon: "flag.fill",
                                    text: bFinisher.map { "\(game.playerName(at: $0)) bitirdi" } ?? "\(game.teamBName) bitirdi",
                                    color: Color.teamB
                                )
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
            } else {
                let hasBaraj = (1...game.activePlayerCount).contains { hand.baraj(for: $0) }
                if hasBaraj {
                    FlowBadgeRow {
                        ForEach(1...game.activePlayerCount, id: \.self) { i in
                            if hand.baraj(for: i) {
                                BadgeChip(
                                    icon: "exclamationmark.triangle.fill",
                                    text: "\(game.playerName(at: i)) Baraj",
                                    color: Color.appDanger
                                )
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.lg)
                .stroke(Color.appCardBorder, lineWidth: 1)
        )
        .contentShape(Rectangle())
    }
}

// MARK: - TeamScoreCell

struct TeamScoreCell: View {
    let name: String
    let score: Int
    let color: Color
    let alignment: HorizontalAlignment

    var body: some View {
        VStack(alignment: alignment, spacing: 4) {
            HStack(spacing: 6) {
                if alignment == .leading {
                    Circle().fill(color).frame(width: 7, height: 7)
                }
                Text(name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.appTextSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if alignment == .trailing {
                    Circle().fill(color).frame(width: 7, height: 7)
                }
            }
            Text(score < 0 ? "\(score)" : "+\(score)")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(Color.appTextPrimary)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
    }
}

// MARK: - BadgeChip

struct BadgeChip: View {
    let icon: String
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10))
            Text(text)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(color.opacity(0.12))
        .clipShape(Capsule())
        .fixedSize(horizontal: true, vertical: false)
    }
}

// MARK: - FlowBadgeRow (wraps to next line if needed)

struct FlowBadgeRow<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        FlowLayout(spacing: 6) { content }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var rows: [[CGSize]] = [[]]
        var rowWidth: CGFloat = 0
        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if rowWidth + size.width + (rows.last!.isEmpty ? 0 : spacing) > maxWidth {
                rows.append([size])
                rowWidth = size.width
            } else {
                if !rows[rows.count - 1].isEmpty { rowWidth += spacing }
                rows[rows.count - 1].append(size)
                rowWidth += size.width
            }
        }
        let height = rows.reduce(CGFloat(0)) { acc, row in
            acc + (row.map { $0.height }.max() ?? 0) + spacing
        } - spacing
        return CGSize(width: maxWidth == .infinity ? rows.flatMap { $0 }.map { $0.width }.reduce(0, +) : maxWidth,
                      height: max(height, 0))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            sub.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - ScorePill

struct ScorePill: View {
    let label: String
    let score: Int
    let color: Color

    var body: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.appTextSecondary)
                .lineLimit(1)
            Text(score < 0 ? "\(score)" : "+\(score)")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(Color.appTextPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.appCardElev)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.appCardBorder, lineWidth: 1)
        )
    }
}

// MARK: - SoloHandScore

struct SoloHandScore: View {
    let name: String
    let score: Int
    let hasBaaj: Bool
    let hasFinished: Bool
    let playerIndex: Int

    var body: some View {
        VStack(spacing: 4) {
            Text(name)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.appTextSecondary)
                .lineLimit(1)
            Text("\(score)")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(Color.appTextPrimary)
            HStack(spacing: 4) {
                if hasBaaj {
                    Circle().fill(Color.appDanger).frame(width: 5, height: 5)
                }
                if hasFinished {
                    Circle().fill(Color.appSuccess).frame(width: 5, height: 5)
                }
            }
            .frame(height: 5)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(Color.appCardElev)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.appCardBorder, lineWidth: 1))
    }
}
