import SwiftUI

// MARK: - Dynamic Color Helper (Obsidian theme: light / dark)
private func dyn(light: String, dark: String) -> Color {
    Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(Color(hex: dark))
            : UIColor(Color(hex: light))
    })
}

private func themed(obsidian: Color, okeyTable: String) -> Color {
    currentColorTheme == .okeyTable ? Color(hex: okeyTable) : obsidian
}

// MARK: - Colors
// Obsidian Royale: warm parchment (light) / midnight indigo (dark)
// Okey Masası:     deep forest green with amber-gold accents
extension Color {
    // Surfaces
    static var appBg: Color {
        themed(obsidian: dyn(light: "C4B9A4", dark: "12151D"), okeyTable: "0E2218")
    }
    static var appSurface: Color {
        themed(obsidian: dyn(light: "D4C9B8", dark: "1B202C"), okeyTable: "152C20")
    }
    static var appCard: Color {
        themed(obsidian: dyn(light: "E2D8CA", dark: "242A38"), okeyTable: "1C3828")
    }
    static var appCardElev: Color {
        themed(obsidian: dyn(light: "ECE4D6", dark: "2E3548"), okeyTable: "244533")
    }
    static var appCardBorder: Color {
        themed(obsidian: dyn(light: "B4A48E", dark: "3A4258"), okeyTable: "2D5A3C")
    }

    // Brand
    static var appPrimary: Color {
        themed(obsidian: dyn(light: "8B5E28", dark: "6366F1"), okeyTable: "C8913A")
    }
    static var appPrimaryLight: Color {
        themed(obsidian: dyn(light: "A87838", dark: "818CF8"), okeyTable: "DBA84E")
    }
    static var appPrimaryDark: Color {
        themed(obsidian: dyn(light: "6A4418", dark: "4338CA"), okeyTable: "A87530")
    }
    static var appAccent: Color {
        themed(obsidian: dyn(light: "3D7DAA", dark: "22D3EE"), okeyTable: "52B87A")
    }
    static var appGold: Color {
        themed(obsidian: dyn(light: "C89020", dark: "D4A574"), okeyTable: "E8C468")
    }
    static var appGoldDark: Color {
        themed(obsidian: dyn(light: "A07018", dark: "B8895A"), okeyTable: "C8A448")
    }
    static var appSuccess: Color {
        themed(obsidian: dyn(light: "2E7845", dark: "10B981"), okeyTable: "3DAD7A")
    }
    static var appDanger: Color {
        themed(obsidian: dyn(light: "C02828", dark: "F87171"), okeyTable: "E86060")
    }

    // Text hierarchy
    static var appTextPrimary: Color {
        themed(obsidian: dyn(light: "2C1E08", dark: "F5F6FA"), okeyTable: "EEF6F0")
    }
    static var appTextSecondary: Color {
        themed(obsidian: dyn(light: "6A5038", dark: "AEB6C7"), okeyTable: "8EB89C")
    }
    static var appTextTertiary: Color {
        themed(obsidian: dyn(light: "9A8064", dark: "6E768B"), okeyTable: "527A60")
    }

    // Team colors
    static var teamA: Color {
        themed(obsidian: dyn(light: "6B8DAA", dark: "7DA0BE"), okeyTable: "5C9BD6")
    }
    static var teamADark: Color {
        themed(obsidian: dyn(light: "4A6680", dark: "5878A0"), okeyTable: "3878B8")
    }
    static var teamB: Color {
        themed(obsidian: dyn(light: "B0707A", dark: "C28891"), okeyTable: "E07878")
    }
    static var teamBDark: Color {
        themed(obsidian: dyn(light: "864F58", dark: "9A6770"), okeyTable: "C05858")
    }

    // Soft warning tint
    static var softWarn: Color {
        themed(obsidian: dyn(light: "DCB5B9", dark: "E8C8CC"), okeyTable: "D4A0A0")
    }

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:  (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:  (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:  (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(.sRGB,
                  red: Double(r) / 255,
                  green: Double(g) / 255,
                  blue: Double(b) / 255,
                  opacity: Double(a) / 255)
    }
}

// MARK: - Gradients
extension LinearGradient {
    static var primaryGradient: LinearGradient {
        LinearGradient(colors: [Color.appPrimary, Color.appPrimaryLight],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var primaryDeep: LinearGradient {
        LinearGradient(colors: [Color.appPrimaryDark, Color.appPrimary],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var teamAGradient: LinearGradient {
        LinearGradient(colors: [Color.teamA, Color.teamADark],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var teamBGradient: LinearGradient {
        LinearGradient(colors: [Color.teamB, Color.teamBDark],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var goldGradient: LinearGradient {
        LinearGradient(colors: [Color.appGold, Color.appGoldDark],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var darkGradient: LinearGradient {
        LinearGradient(colors: [Color.appBg, Color.appSurface],
                       startPoint: .top, endPoint: .bottom)
    }
    static var cardGradient: LinearGradient {
        LinearGradient(colors: [Color.appCardElev, Color.appCard],
                       startPoint: .top, endPoint: .bottom)
    }
    static var heroGradient: LinearGradient {
        // okeyTable: use surface tint so the header stays dark green, not amber
        let topColor = currentColorTheme == .okeyTable
            ? Color.appSurface.opacity(0.6)
            : Color.appPrimary.opacity(0.18)
        return LinearGradient(colors: [topColor, Color.appBg],
                              startPoint: .top, endPoint: .bottom)
    }
}

// MARK: - Typography  (refined premium hierarchy)
extension Font {
    /// Big numeric displays — rounded heavy. Use with `.kerning(-0.5)` for tightness.
    static func numericFont(size: CGFloat, weight: Font.Weight = .heavy) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
    /// Display headlines — default sans, heavy, tight tracking on the call site.
    static func displayFont(size: CGFloat) -> Font {
        .system(size: size, weight: .heavy, design: .default)
    }
    /// Section title — bold default sans
    static func titleFont(size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .default)
    }
    /// Body text — refined regular
    static func bodyFont(size: CGFloat) -> Font {
        .system(size: size, weight: .regular, design: .default)
    }
    /// Small caps style label — combine with `.textCase(.uppercase)` and `.kerning(1.2)`
    static func labelFont(size: CGFloat) -> Font {
        .system(size: size, weight: .semibold, design: .default)
    }
    /// Score / large numeric value — backwards compat alias
    static func scoreFont(size: CGFloat) -> Font {
        .system(size: size, weight: .heavy, design: .rounded)
    }
}

// MARK: - Premium text modifiers
extension Text {
    /// Big display number/value — tight tracking, rounded, heavy
    func displayNumber(size: CGFloat = 32) -> some View {
        self.font(.numericFont(size: size))
            .kerning(-0.6)
            .foregroundStyle(Color.appTextPrimary)
            .contentTransition(.numericText())
    }
    /// Refined display headline (e.g. group name, screen title)
    func displayTitle(size: CGFloat = 22) -> some View {
        self.font(.displayFont(size: size))
            .kerning(-0.3)
            .foregroundStyle(Color.appTextPrimary)
    }
    /// Section header chip — uppercase tracked label
    func sectionLabel() -> some View {
        self.font(.labelFont(size: 11))
            .kerning(1.4)
            .textCase(.uppercase)
            .foregroundStyle(Color.appTextTertiary)
    }
}

// MARK: - Spacing
struct Spacing {
    static let xs: CGFloat  = 4
    static let sm: CGFloat  = 8
    static let md: CGFloat  = 16
    static let lg: CGFloat  = 24
    static let xl: CGFloat  = 32
    static let xxl: CGFloat = 48
}

// MARK: - Corner Radius (refined — bigger curves for premium feel)
struct Radius {
    static let sm: CGFloat  = 10
    static let md: CGFloat  = 14
    static let lg: CGFloat  = 18
    static let xl: CGFloat  = 24
    static let xxl: CGFloat = 32
}

// MARK: - Animation
extension Animation {
    static let smooth = Animation.spring(response: 0.35, dampingFraction: 0.7)
    static let snappy = Animation.spring(response: 0.25, dampingFraction: 0.8)
    static let bouncy = Animation.spring(response: 0.45, dampingFraction: 0.6)
}

// MARK: - AppCard
struct AppCard<Content: View>: View {
    var padding: CGFloat
    var showAccent: Bool
    var accentGradient: LinearGradient
    @ViewBuilder let content: () -> Content

    init(
        padding: CGFloat = Spacing.md,
        showAccent: Bool = false,
        accentGradient: LinearGradient = .primaryGradient,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.padding = padding
        self.showAccent = showAccent
        self.accentGradient = accentGradient
        self.content = content
    }

    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: Radius.lg)
                .fill(Color.appCard)
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.lg)
                        .stroke(Color.appCardBorder, lineWidth: 1)
                )

            if showAccent {
                accentGradient
                    .frame(height: 3)
                    .clipShape(
                        UnevenRoundedRectangle(
                            topLeadingRadius: Radius.lg,
                            bottomLeadingRadius: 0,
                            bottomTrailingRadius: 0,
                            topTrailingRadius: Radius.lg
                        )
                    )
                    .frame(maxHeight: .infinity, alignment: .top)
            }

            content()
                .padding(padding)
        }
    }
}

// MARK: - PrimaryButton
struct PrimaryButton: View {
    let title: String
    var icon: String? = nil
    var isLoading: Bool = false
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                        .scaleEffect(0.85)
                } else {
                    if let icon {
                        Image(systemName: icon)
                            .font(.system(size: 16, weight: .semibold))
                    }
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                Group {
                    if isDisabled {
                        Color.appTextTertiary
                    } else {
                        LinearGradient.primaryGradient
                    }
                }
            )
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .shadow(
                color: isDisabled ? .clear : Color.appPrimary.opacity(0.4),
                radius: 12, y: 4
            )
        }
        .disabled(isDisabled || isLoading)
        .animation(.snappy, value: isLoading)
        .animation(.snappy, value: isDisabled)
    }
}

// MARK: - SecondaryButton
struct SecondaryButton: View {
    let title: String
    var icon: String? = nil
    var isLoading: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(Color.appPrimary)
                        .scaleEffect(0.85)
                } else {
                    if let icon {
                        Image(systemName: icon)
                            .font(.system(size: 16, weight: .semibold))
                    }
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .foregroundStyle(Color.appPrimary)
            .background(Color.appPrimary.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.md)
                    .stroke(Color.appPrimary.opacity(0.4), lineWidth: 1)
            )
        }
        .disabled(isLoading)
        .animation(.snappy, value: isLoading)
    }
}

// MARK: - AppTextField
struct AppTextField: View {
    let label: String
    var placeholder: String = ""
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    var isSecure: Bool = false
    var leadingIcon: String? = nil
    var autoCapitalization: TextInputAutocapitalization = .sentences
    var submitLabel: SubmitLabel = .done

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.appTextSecondary)

            HStack(spacing: Spacing.sm) {
                if let icon = leadingIcon {
                    Image(systemName: icon)
                        .font(.system(size: 16))
                        .foregroundStyle(Color.appTextTertiary)
                }

                if isSecure {
                    SecureField(placeholder, text: $text)
                        .font(.system(size: 16))
                        .foregroundStyle(Color.appTextPrimary)
                        .tint(Color.appPrimary)
                        .submitLabel(submitLabel)
                } else {
                    TextField(placeholder, text: $text)
                        .font(.system(size: 16))
                        .foregroundStyle(Color.appTextPrimary)
                        .tint(Color.appPrimary)
                        .keyboardType(keyboardType)
                        .textInputAutocapitalization(autoCapitalization)
                        .submitLabel(submitLabel)
                }
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, 14)
            .background(Color.appSurface)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.md)
                    .stroke(Color.appCardBorder, lineWidth: 1)
            )
        }
    }
}

// MARK: - AppToggle
struct AppToggle: View {
    let label: String
    var description: String? = nil
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.appTextPrimary)
                if let desc = description {
                    Text(desc)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appTextSecondary)
                }
            }
            Spacer()
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(Color.appPrimary)
        }
        .padding(.vertical, Spacing.xs)
    }
}

// MARK: - BadgeView
struct BadgeView: View {
    let text: String
    var color: Color = Color.appPrimary
    var textColor: Color = .white
    var fontSize: CGFloat = 11

    var body: some View {
        Text(text)
            .font(.system(size: fontSize, weight: .semibold))
            .foregroundStyle(textColor)
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, 3)
            .background(color.opacity(0.2))
            .overlay(
                Capsule()
                    .stroke(color.opacity(0.5), lineWidth: 1)
            )
            .clipShape(Capsule())
    }
}

// MARK: - LoadingView
struct LoadingView: View {
    var message: String = "Yükleniyor..."
    @State private var dotCount = 0

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()

            VStack(spacing: Spacing.lg) {
                ZStack {
                    Circle()
                        .fill(Color.appPrimary.opacity(0.15))
                        .frame(width: 80, height: 80)
                    Circle()
                        .trim(from: 0, to: 0.7)
                        .stroke(
                            LinearGradient.primaryGradient,
                            style: StrokeStyle(lineWidth: 3, lineCap: .round)
                        )
                        .frame(width: 56, height: 56)
                        .rotationEffect(.degrees(Double(dotCount) * 36))
                        .animation(
                            .linear(duration: 1).repeatForever(autoreverses: false),
                            value: dotCount
                        )
                }

                Text(message)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.appTextSecondary)
            }
        }
        .onAppear {
            dotCount = 10
        }
    }
}

// MARK: - EmptyStateView
struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ZStack {
                Circle()
                    .fill(Color.appPrimary.opacity(0.1))
                    .frame(width: 88, height: 88)
                Image(systemName: icon)
                    .font(.system(size: 36, weight: .light))
                    .foregroundStyle(Color.appPrimary.opacity(0.7))
            }

            VStack(spacing: Spacing.sm) {
                Text(title)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                    .multilineTextAlignment(.center)
                Text(subtitle)
                    .font(.system(size: 14))
                    .foregroundStyle(Color.appTextSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }

            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.appPrimary)
                        .padding(.horizontal, Spacing.lg)
                        .padding(.vertical, Spacing.sm + 2)
                        .background(Color.appPrimary.opacity(0.12))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.appPrimary.opacity(0.3), lineWidth: 1))
                }
            }
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - SectionHeader
struct SectionHeader: View {
    let title: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.appTextTertiary)
                .textCase(.uppercase)
                .kerning(0.5)
            Spacer()
            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.appPrimary)
                }
            }
        }
    }
}

// MARK: - AnimatedScore
struct AnimatedScore: View {
    let value: Int
    var font: Font = .scoreFont(size: 28)
    var color: Color = .appTextPrimary
    var prefix: String = ""
    var suffix: String = ""
    @State private var displayValue: Int = 0

    var body: some View {
        Text("\(prefix)\(displayValue)\(suffix)")
            .font(font)
            .foregroundStyle(color)
            .contentTransition(.numericText())
            .onChange(of: value) { newValue in
                withAnimation(.smooth) {
                    displayValue = newValue
                }
            }
            .onAppear { displayValue = value }
    }
}

// MARK: - PlayerAvatarView
struct PlayerAvatarView: View {
    let name: String
    var size: CGFloat = 40
    var gradient: LinearGradient = .primaryGradient

    private var initial: String {
        String(name.trimmingCharacters(in: .whitespaces).prefix(1)).uppercased()
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(gradient)
            Text(initial.isEmpty ? "?" : initial)
                .font(.system(size: size * 0.42, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
    }
}

// MARK: - StatusBadge
enum GameStatusKind {
    case active, completed

    var label: String {
        switch self {
        case .active:    return "Devam Ediyor"
        case .completed: return "Tamamlandı"
        }
    }
    var color: Color {
        switch self {
        case .active:    return .appSuccess
        case .completed: return .appTextSecondary
        }
    }
    var icon: String {
        switch self {
        case .active:    return "circle.fill"
        case .completed: return "checkmark.circle.fill"
        }
    }
}

struct StatusBadge: View {
    let kind: GameStatusKind

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: kind.icon)
                .font(.system(size: 8))
            Text(kind.label)
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(kind.color)
        .padding(.horizontal, Spacing.sm)
        .padding(.vertical, 4)
        .background(kind.color.opacity(0.12))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(kind.color.opacity(0.3), lineWidth: 1))
    }
}

// MARK: - GlassCard
struct GlassCard<Content: View>: View {
    var cornerRadius: CGFloat = Radius.lg
    var padding: CGFloat = Spacing.md
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(.ultraThinMaterial)
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.appCardBorder.opacity(0.5),
                            Color.appCardBorder.opacity(0.2)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
            content()
                .padding(padding)
        }
    }
}

// MARK: - Divider Style
struct AppDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.appCardBorder)
            .frame(height: 1)
    }
}

// MARK: - Error Toast
struct ErrorToast: View {
    let message: String

    var body: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Color.appDanger)
            Text(message)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.appTextPrimary)
                .multilineTextAlignment(.leading)
            Spacer()
        }
        .padding(Spacing.md)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.md)
                .stroke(Color.appDanger.opacity(0.4), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.3), radius: 12, y: 4)
        .padding(.horizontal, Spacing.md)
    }
}

// MARK: - Success Toast
struct SuccessToast: View {
    let message: String

    var body: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Color.appSuccess)
            Text(message)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.appTextPrimary)
                .multilineTextAlignment(.leading)
            Spacer()
        }
        .padding(Spacing.md)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.md)
                .stroke(Color.appSuccess.opacity(0.4), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.3), radius: 12, y: 4)
        .padding(.horizontal, Spacing.md)
    }
}

// MARK: - Stat Item
struct StatItem: View {
    let label: String
    let value: String
    var valueColor: Color = .appTextPrimary
    var icon: String? = nil

    var body: some View {
        VStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 13))
                    .foregroundStyle(valueColor.opacity(0.8))
            }
            Text(value)
                .font(.scoreFont(size: 20))
                .foregroundStyle(valueColor)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.appTextSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - ShimmerView
struct ShimmerView: View {
    @State private var phase: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            LinearGradient(
                stops: [
                    .init(color: Color.appCard, location: 0),
                    .init(color: Color.appCardBorder.opacity(0.6), location: 0.45),
                    .init(color: Color.appCard, location: 1)
                ],
                startPoint: .init(x: phase - 0.5, y: 0),
                endPoint:   .init(x: phase + 0.5, y: 0)
            )
            .frame(width: w)
        }
        .onAppear {
            withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) {
                phase = 1.5
            }
        }
    }
}

struct ShimmerCard: View {
    var height: CGFloat = 80

    var body: some View {
        ShimmerView()
            .frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.lg)
                    .stroke(Color.appCardBorder, lineWidth: 1)
            )
    }
}
