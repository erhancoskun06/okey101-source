import SwiftUI

// MARK: - AppCard Modifier
struct AppCardModifier: ViewModifier {
    var padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.appCard)
            .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.lg)
                    .stroke(Color.appCardBorder, lineWidth: 1)
            )
    }
}

// MARK: - Primary Button Style Modifier
struct PrimaryButtonStyleModifier: ViewModifier {
    var isDisabled: Bool

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                Group {
                    if isDisabled {
                        AnyView(Color.appTextTertiary)
                    } else {
                        AnyView(LinearGradient.primaryGradient)
                    }
                }
            )
            .foregroundStyle(isDisabled ? Color.appCard : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .shadow(
                color: isDisabled ? .clear : Color.appPrimary.opacity(0.4),
                radius: 12, y: 4
            )
    }
}

// MARK: - Shake Modifier (for invalid input feedback)
struct ShakeModifier: GeometryEffect {
    var amount: CGFloat = 8
    var shakesPerUnit: CGFloat = 3
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        let offset = amount * sin(animatableData * .pi * shakesPerUnit)
        return ProjectionTransform(CGAffineTransform(translationX: offset, y: 0))
    }
}

// MARK: - View Extensions
extension View {

    // Card container
    func appCard(padding: CGFloat = Spacing.md) -> some View {
        modifier(AppCardModifier(padding: padding))
    }

    // Full-screen dark background
    func appBackground() -> some View {
        background(Color.appBg.ignoresSafeArea())
    }

    // Primary button look without wrapping in a Button
    func primaryButtonStyle(isDisabled: Bool = false) -> some View {
        modifier(PrimaryButtonStyleModifier(isDisabled: isDisabled))
    }

    // Shake on invalid input
    func shake(trigger: Bool) -> some View {
        modifier(ShakeModifier(animatableData: trigger ? 1 : 0))
    }

    // Conditional modifier application
    @ViewBuilder
    func `if`<Transform: View>(
        _ condition: Bool,
        transform: (Self) -> Transform
    ) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }

    // Safe area bottom inset shortcut
    func bottomSafeAreaPadding(extra: CGFloat = 0) -> some View {
        padding(.bottom, (UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.windows.first?.safeAreaInsets.bottom ?? 0) + extra)
    }

    // Rounded top corners only
    func roundedTop(radius: CGFloat = Radius.xl) -> some View {
        clipShape(
            UnevenRoundedRectangle(
                topLeadingRadius:    radius,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius:   radius
            )
        )
    }
}

// MARK: - Navigation Bar Modifier
struct AppNavigationBarModifier: ViewModifier {
    let title: String
    var displayMode: NavigationBarItem.TitleDisplayMode = .inline

    func body(content: Content) -> some View {
        content
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(displayMode)
            .toolbarBackground(Color.appBg, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
    }
}

extension View {
    func appNavigationBar(title: String, displayMode: NavigationBarItem.TitleDisplayMode = .inline) -> some View {
        modifier(AppNavigationBarModifier(title: title, displayMode: displayMode))
    }
}

// MARK: - Score Color Helper
extension Int {
    /// Color for displaying a score: green if leading, red if trailing, white if tied.
    func scoreColor(comparedTo other: Int) -> Color {
        if self < other  { return Color.appSuccess }
        if self > other  { return Color.appDanger }
        return Color.appTextPrimary
    }
}

// MARK: - Date Formatting
extension String {
    /// Convert ISO8601 / MySQL datetime string to localized Turkish display string.
    func formattedAsDate(style: DateFormatter.Style = .medium) -> String {
        let formats = [
            "yyyy-MM-dd'T'HH:mm:ssZ",
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd"
        ]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: self) {
                formatter.dateStyle = style
                formatter.timeStyle = .none
                return formatter.string(from: date)
            }
        }
        return self
    }

    func formattedAsDateTime() -> String {
        let formats = [
            "yyyy-MM-dd'T'HH:mm:ssZ",
            "yyyy-MM-dd HH:mm:ss"
        ]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: self) {
                formatter.dateStyle = .short
                formatter.timeStyle = .short
                return formatter.string(from: date)
            }
        }
        return self
    }

    /// Relative time (e.g. "3 gün önce")
    func relativeTime() -> String {
        let formats = [
            "yyyy-MM-dd'T'HH:mm:ssZ",
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd"
        ]
        let formatter = DateFormatter()
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: self) {
                let rf = RelativeDateTimeFormatter()
                rf.locale = Locale(identifier: "tr_TR")
                rf.unitsStyle = .full
                return rf.localizedString(for: date, relativeTo: Date())
            }
        }
        return self
    }
}

// MARK: - Dismissable Sheet Helper
struct DismissButton: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 28))
                .foregroundStyle(Color.appTextTertiary)
        }
    }
}

// MARK: - presentationBackground compat (iOS 16.4+)
extension View {
    @ViewBuilder
    func presentationBackgroundCompat(_ color: Color) -> some View {
        if #available(iOS 16.4, *) {
            self.presentationBackground(color)
        } else {
            self
        }
    }
}

// MARK: - Keyboard Dismiss
extension View {
    func dismissKeyboardOnTap() -> some View {
        onTapGesture {
            UIApplication.shared.sendAction(
                #selector(UIResponder.resignFirstResponder),
                to: nil, from: nil, for: nil
            )
        }
    }
}

// MARK: - Press Events (used in GameDetailView AddHandButton)
extension View {
    func pressEvents(
        onPress: @escaping () -> Void,
        onRelease: @escaping () -> Void
    ) -> some View {
        simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in onPress() }
                .onEnded   { _ in onRelease() }
        )
    }
}

// MARK: - Score Color Helper
extension Int {
    var scoreColor: Color {
        self < 0 ? Color.appSuccess : .white
    }
}

// MARK: - Relative Date Formatter
extension String {
    func relativeDate() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        guard let date = formatter.date(from: self) else {
            formatter.dateFormat = "yyyy-MM-dd"
            guard let d2 = formatter.date(from: String(self.prefix(10))) else { return self }
            return Calendar.current.isDateInToday(d2) ? "Bugün" : RelativeDateTimeFormatter().localizedString(for: d2, relativeTo: Date())
        }
        if Calendar.current.isDateInToday(date) { return "Bugün" }
        let rel = RelativeDateTimeFormatter()
        rel.locale = Locale(identifier: "tr_TR")
        return rel.localizedString(for: date, relativeTo: Date())
    }
}


// MARK: - iPad: scaled phone layout

/// The app is designed for phone widths with fixed point sizes. On regular-width screens (iPad)
/// the layout is rendered at a phone-like logical width and scaled up so text and controls keep
/// a comfortable size, centered on the app background. Phones are unaffected.
struct AdaptiveWidthModifier: ViewModifier {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    /// Logical (pre-scale) width the layout is designed for
    var designWidth: CGFloat = 560
    var maxScale: CGFloat = 1.7

    func body(content: Content) -> some View {
        if horizontalSizeClass == .regular {
            GeometryReader { geo in
                let scale = max(1, min(geo.size.width / designWidth, geo.size.height / 800, maxScale))
                let logicalWidth = min(geo.size.width / scale, designWidth * 1.15)
                content
                    .frame(width: logicalWidth, height: geo.size.height / scale)
                    .scaleEffect(scale)
                    .frame(width: geo.size.width, height: geo.size.height)
            }
            .background(Color.appBg.ignoresSafeArea())
        } else {
            // iPhone: untouched
            content
        }
    }
}

extension View {
    func adaptiveWidth() -> some View {
        modifier(AdaptiveWidthModifier())
    }
}
