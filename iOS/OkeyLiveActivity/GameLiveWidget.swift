import ActivityKit
import SwiftUI
import WidgetKit

@main
struct GameLiveWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: GameActivityAttributes.self) { context in
            GameActivityCard(context: context)
                .activityBackgroundTint(Color(red: 0.06, green: 0.17, blue: 0.14))
                .widgetURL(context.attributes.gameURL)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    GameActivityCard(context: context)
                }
            } compactLeading: {
                Image(systemName: "suit.club.fill").foregroundStyle(.yellow)
            } compactTrailing: {
                Text("\(context.state.remainingHands) el").monospacedDigit()
            } minimal: {
                Image(systemName: "suit.club.fill").foregroundStyle(.yellow)
            }
            .widgetURL(context.attributes.gameURL)
        }
    }
}

private struct GameActivityCard: View {
    let context: ActivityViewContext<GameActivityAttributes>

    private var state: GameActivityAttributes.ContentState { context.state }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Okey 101", systemImage: "suit.club.fill")
                    .font(.subheadline.bold())
                Spacer()
                if state.completed {
                    Text("Oyun bitti")
                } else if context.isStale {
                    Text("Son bilinen skor")
                }
            }
            .font(.caption)
            .foregroundStyle(.yellow)

            HStack(spacing: 12) {
                GeometryReader { proxy in
                    ZStack {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(.white.opacity(0.10))
                            .overlay {
                                RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(0.25))
                            }
                            .frame(width: proxy.size.width * 0.35, height: 43)

                        ForEach(Array(state.seats.enumerated()), id: \.offset) { index, player in
                            let angle = Double(index) * 2 * Double.pi / Double(state.seats.count) - Double.pi / 2
                            let name = state.players.indices.contains(player - 1) ? state.players[player - 1] : ""
                            let dealer = player == state.dealer && !state.completed
                            let color = context.attributes.isTeam && player > 2 ? Color.pink : Color.cyan
                            HStack(spacing: 3) {
                                Image(systemName: dealer ? "suit.club.fill" : "circle.fill")
                                    .foregroundStyle(dealer ? .yellow : color)
                                    .font(.system(size: dealer ? 10 : 5))
                                Text(name).lineLimit(1)
                            }
                            .font(.caption2.weight(dealer ? .bold : .medium))
                            .frame(width: proxy.size.width * 0.46)
                            .position(
                                x: proxy.size.width * (0.5 + cos(angle) * 0.26),
                                y: proxy.size.height * (0.5 + sin(angle) * 0.37)
                            )
                            .accessibilityLabel(dealer ? "\(name), dağıtan oyuncu" : name)
                        }
                    }
                }
                .frame(height: 95)

                VStack(alignment: .leading, spacing: 5) {
                    if !state.completed, state.players.indices.contains(state.dealer - 1) {
                        metric("Dağıtan", state.players[state.dealer - 1])
                    }
                    metric("Fark", "\(state.difference)")
                    metric("Kalan el", "\(state.remainingHands)")
                }
                .frame(maxWidth: 105, alignment: .leading)
            }
        }
        .padding(12)
        .foregroundStyle(.white)
    }

    private func metric(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(title).foregroundStyle(.white.opacity(0.74))
            Text(value).fontWeight(.bold).lineLimit(1).monospacedDigit()
        }
        .font(.caption2)
        .accessibilityElement(children: .combine)
    }
}
