import SwiftUI

// MARK: - TileColor

enum TileColor: CaseIterable {
    case red, blue, yellow, black

    var color: Color {
        switch self {
        case .red:    return Color(hex: "E53E3E")
        case .blue:   return Color(hex: "2B6CB0")
        case .yellow: return Color(hex: "D69E2E")
        case .black:  return Color(hex: "2D3748")
        }
    }

    var lightColor: Color {
        switch self {
        case .red:    return Color(hex: "FC8181")
        case .blue:   return Color(hex: "63B3ED")
        case .yellow: return Color(hex: "F6E05E")
        case .black:  return Color(hex: "718096")
        }
    }

    var shadowColor: Color {
        switch self {
        case .red:    return Color(hex: "E53E3E").opacity(0.4)
        case .blue:   return Color(hex: "2B6CB0").opacity(0.4)
        case .yellow: return Color(hex: "D69E2E").opacity(0.4)
        case .black:  return Color(hex: "2D3748").opacity(0.4)
        }
    }
}

// MARK: - OkeyTile Model

struct OkeyTile {
    let number: Int       // 1-13; 0 = joker/false joker
    let color: TileColor
    let isOkey: Bool      // the special okey (joker) tile
    let isFaceDown: Bool  // shows wooden back
}

// MARK: - OkeyTileView

struct OkeyTileView: View {
    let tile: OkeyTile
    var size: TileSize = .medium

    enum TileSize {
        case small, medium, large

        var width: CGFloat {
            switch self {
            case .small:  return 22
            case .medium: return 34
            case .large:  return 50
            }
        }

        var height: CGFloat {
            switch self {
            case .small:  return 30
            case .medium: return 46
            case .large:  return 66
            }
        }

        var fontSize: CGFloat {
            switch self {
            case .small:  return 10
            case .medium: return 15
            case .large:  return 22
            }
        }

        var cornerRadius: CGFloat {
            switch self {
            case .small:  return 3
            case .medium: return 5
            case .large:  return 8
            }
        }

        var borderWidth: CGFloat {
            switch self {
            case .small:  return 0.5
            case .medium: return 1
            case .large:  return 1.5
            }
        }
    }

    var body: some View {
        ZStack {
            if tile.isFaceDown {
                faceDownTile
            } else if tile.isOkey {
                okeyTile
            } else {
                regularTile
            }
        }
        .frame(width: size.width, height: size.height)
        .shadow(color: .black.opacity(0.40), radius: 2, x: 0.5, y: 1.5)
    }

    // MARK: Regular numbered tile — cream/ivory face with colored number

    private var regularTile: some View {
        ZStack {
            // Base ivory gradient
            RoundedRectangle(cornerRadius: size.cornerRadius)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: "FEFCE8"), Color(hex: "FEF3C7"), Color(hex: "FDE68A").opacity(0.4)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Very subtle inner highlight at top
            RoundedRectangle(cornerRadius: size.cornerRadius - 1)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.6), Color.clear],
                        startPoint: .top,
                        endPoint: .center
                    )
                )
                .padding(.horizontal, 1)
                .padding(.top, 1)
                .padding(.bottom, size.height * 0.5)

            // Small number top-left (medium and large only)
            if size != .small {
                Text("\(tile.number)")
                    .font(.system(size: size.fontSize * 0.48, weight: .bold, design: .rounded))
                    .foregroundStyle(tile.color.color)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.leading, 2.5)
                    .padding(.top, 2)
            }

            // Main centered number
            Text("\(tile.number)")
                .font(.system(size: size.fontSize, weight: .black, design: .rounded))
                .foregroundStyle(tile.color.color)
                .shadow(color: tile.color.color.opacity(0.15), radius: 1, x: 0, y: 0.5)

            // Dot accent below number (large only — traditional Turkish tile detail)
            if size == .large {
                Circle()
                    .fill(tile.color.color.opacity(0.25))
                    .frame(width: 3.5, height: 3.5)
                    .offset(y: 17)
            }
        }
        .overlay(
            // Thin colored border reflecting tile color
            RoundedRectangle(cornerRadius: size.cornerRadius)
                .stroke(
                    tile.color.color.opacity(0.18),
                    lineWidth: size.borderWidth
                )
        )
        .overlay(
            // Outer edge — light amber border like a real tile
            RoundedRectangle(cornerRadius: size.cornerRadius)
                .stroke(
                    Color(hex: "D97706").opacity(0.12),
                    lineWidth: size.borderWidth * 0.5
                )
        )
    }

    // MARK: Okey / joker tile — golden star design

    private var okeyTile: some View {
        ZStack {
            // Golden ivory base
            RoundedRectangle(cornerRadius: size.cornerRadius)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: "FFFBEB"), Color(hex: "FEF3C7")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Inner glow
            RoundedRectangle(cornerRadius: size.cornerRadius - 1)
                .fill(
                    RadialGradient(
                        colors: [Color(hex: "F59E0B").opacity(0.18), Color.clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: size.width
                    )
                )

            // Star icon
            Image(systemName: "star.fill")
                .font(.system(size: size.fontSize * 0.85, weight: .black))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(hex: "F59E0B"), Color(hex: "D97706")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: Color(hex: "F59E0B").opacity(0.5), radius: 3)

            // "OK" micro label (large size only)
            if size == .large {
                Text("OK")
                    .font(.system(size: 7, weight: .black, design: .rounded))
                    .foregroundStyle(Color(hex: "D97706").opacity(0.8))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                    .padding(.leading, 3)
                    .padding(.bottom, 2)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: size.cornerRadius)
                .stroke(Color(hex: "F59E0B").opacity(0.55), lineWidth: size.borderWidth * 1.5)
        )
    }

    // MARK: Face-down tile — wooden back

    private var faceDownTile: some View {
        ZStack {
            // Base wood gradient
            RoundedRectangle(cornerRadius: size.cornerRadius)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: "92400E"), Color(hex: "7C2D12"), Color(hex: "92400E")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Wood grain texture — fine vertical lines
            Canvas { context, size in
                let stripeCount = Int(size.width / 4)
                for i in 0..<stripeCount {
                    let x = CGFloat(i) * 4.0 + 1.5
                    var path = Path()
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x + 2, y: size.height))
                    context.stroke(
                        path,
                        with: .color(Color(hex: "A16207").opacity(0.22)),
                        lineWidth: 0.8
                    )
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: size.cornerRadius))

            // Center diamond emblem
            if size != .small {
                Image(systemName: "diamond.fill")
                    .font(.system(size: size.fontSize * 0.55))
                    .foregroundStyle(Color(hex: "F59E0B").opacity(0.35))
            }

            // Subtle top sheen
            RoundedRectangle(cornerRadius: size.cornerRadius - 1)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.12), Color.clear],
                        startPoint: .top,
                        endPoint: .center
                    )
                )
                .padding(1)
        }
        .overlay(
            RoundedRectangle(cornerRadius: size.cornerRadius)
                .stroke(Color(hex: "7C2D12"), lineWidth: size.borderWidth)
        )
    }
}

// MARK: - OkeyRackView
// A full rack (tahta) showing 1–14 tiles on a dark wooden board.

struct OkeyRackView: View {
    let tiles: [OkeyTile]
    var showBack: Bool = false

    var body: some View {
        ZStack {
            // Rack wood base
            RoundedRectangle(cornerRadius: 10)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: "3B1505"), Color(hex: "292524"), Color(hex: "3B1505")],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            // Subtle top sheen on rack
            RoundedRectangle(cornerRadius: 9)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.05), Color.clear],
                        startPoint: .top,
                        endPoint: .center
                    )
                )
                .padding(1)

            // Tile slots groove
            RoundedRectangle(cornerRadius: 7)
                .fill(Color.black.opacity(0.25))
                .frame(height: 50)
                .padding(.horizontal, 6)

            // Tiles
            HStack(spacing: 3) {
                ForEach(0..<tiles.count, id: \.self) { i in
                    let displayTile: OkeyTile = showBack
                        ? OkeyTile(number: 0, color: .red, isOkey: false, isFaceDown: true)
                        : tiles[i]
                    OkeyTileView(tile: displayTile, size: .medium)
                        .rotation3DEffect(
                            .degrees(Double(i - tiles.count / 2) * 1.2),
                            axis: (x: 0, y: 1, z: 0)
                        )
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color(hex: "7C2D12"), lineWidth: 2)
        )
        .shadow(color: .black.opacity(0.5), radius: 6, x: 0, y: 3)
    }
}

// MARK: - ScoreboardTileDecoration
// A decorative row of face-up tiles used as visual flourish in score cards.

struct ScoreboardTileDecoration: View {
    let playerIndex: Int
    var count: Int = 14

    var tileColor: TileColor {
        [TileColor.blue, .red, .yellow, .black][playerIndex % 4]
    }

    // Use a stable seed so tiles don't jitter on re-render
    private func jitter(for index: Int) -> Double {
        let vals: [Double] = [-3, 2, -1.5, 3, -2, 1, -3, 2.5, -1, 3, -2.5, 1.5, -1, 2]
        return vals[index % vals.count]
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<count, id: \.self) { i in
                OkeyTileView(
                    tile: OkeyTile(number: (i % 13) + 1, color: tileColor, isOkey: false, isFaceDown: false),
                    size: .small
                )
                .opacity(Double(i + 1) / Double(count) * 0.65 + 0.3)
                .rotationEffect(.degrees(jitter(for: i)))
                .offset(y: i % 2 == 0 ? -1.0 : 1.0)
            }
        }
    }
}

// MARK: - FloatingTilesBackground
// Scattered, very low-opacity tiles drifting in the background.

struct FloatingTilesBackground: View {

    struct FloatingTile: Identifiable {
        let id = UUID()
        let x: CGFloat
        let y: CGFloat
        let rotation: Double
        let opacity: Double
        let number: Int
        let color: TileColor
        let size: OkeyTileView.TileSize
    }

    // Static tiles generated once — deterministic layout
    private let tiles: [FloatingTile] = {
        let xs: [CGFloat]    = [0.05, 0.2, 0.38, 0.55, 0.72, 0.88, 0.12, 0.45, 0.65, 0.80, 0.28, 0.92]
        let ys: [CGFloat]    = [0.06, 0.18, 0.32, 0.48, 0.14, 0.62, 0.75, 0.85, 0.55, 0.28, 0.70, 0.40]
        let rots: [Double]   = [-20, 12, -8, 25, -15, 18, -22, 7, -5, 20, -12, 16]
        let ops: [Double]    = [0.07, 0.05, 0.08, 0.06, 0.09, 0.05, 0.07, 0.06, 0.08, 0.05, 0.07, 0.06]
        let sizes: [OkeyTileView.TileSize] = [.large, .medium, .large, .medium, .large, .medium,
                                               .large, .medium, .large, .medium, .large, .medium]
        return (0..<12).map { i in
            FloatingTile(
                x: xs[i],
                y: ys[i],
                rotation: rots[i],
                opacity: ops[i],
                number: (i % 13) + 1,
                color: TileColor.allCases[i % 4],
                size: sizes[i]
            )
        }
    }()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(tiles) { t in
                    OkeyTileView(
                        tile: OkeyTile(number: t.number, color: t.color, isOkey: false, isFaceDown: false),
                        size: t.size
                    )
                    .rotationEffect(.degrees(t.rotation))
                    .position(x: t.x * geo.size.width, y: t.y * geo.size.height)
                    .opacity(t.opacity)
                }
            }
        }
        .allowsHitTesting(false)
        .clipped()
    }
}

// MARK: - MiniTileStack
// A small fanned stack of tiles (used to represent a player's hand visually).

struct MiniTileStack: View {
    var count: Int = 4
    var tileColor: TileColor
    var faceDown: Bool = true

    private let angles: [Double] = [-8, -3, 3, 8]
    private let offsets: [CGFloat] = [-6, -2, 2, 6]

    var body: some View {
        ZStack {
            ForEach(0..<min(count, 4), id: \.self) { i in
                OkeyTileView(
                    tile: OkeyTile(number: (i % 13) + 1, color: tileColor, isOkey: false, isFaceDown: faceDown),
                    size: .small
                )
                .rotationEffect(.degrees(angles[i]))
                .offset(x: offsets[i])
                .zIndex(Double(i))
            }
        }
        .frame(width: 36, height: 30)
    }
}
