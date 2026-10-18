import SwiftUI

// MARK: - MainTabView
struct MainTabView: View {
    @State private var selectedTab: Int = 0
    @ObservedObject private var router = NotificationRouter.shared
    @ObservedObject private var tabBarState = TabBarVisibility.shared
    // Track which tabs have been opened — only create a view the first time it's selected
    @State private var loadedTabs: Set<Int> = [0]

    var body: some View {
        ZStack(alignment: .bottom) {
            // Lazy tab container — only renders tabs that have been visited
            ZStack {
                if loadedTabs.contains(0) {
                    GroupListView()
                        .opacity(selectedTab == 0 ? 1 : 0)
                        .allowsHitTesting(selectedTab == 0)
                }
                if loadedTabs.contains(1) {
                    RulesView()
                        .opacity(selectedTab == 1 ? 1 : 0)
                        .allowsHitTesting(selectedTab == 1)
                }
                if loadedTabs.contains(2) {
                    ProfileView()
                        .opacity(selectedTab == 2 ? 1 : 0)
                        .allowsHitTesting(selectedTab == 2)
                }
            }
            .ignoresSafeArea(edges: .bottom)
            .onChange(of: selectedTab) { newTab in
                loadedTabs.insert(newTab)
            }

            // Custom floating tab bar
            if tabBarState.isVisible {
                CustomTabBar(selectedTab: $selectedTab)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .background(Color.appBg.ignoresSafeArea())
        .ignoresSafeArea(.keyboard)
        .onAppear {
#if DEBUG
            // Store-screenshot helper: `-UIMockOpenGame` opens the seeded game right away
            if ProcessInfo.processInfo.arguments.contains("-UIMockOpenGame") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    router.game = GameLink(gameId: 501, groupId: 1)
                }
            }
#endif
            // A notification tapped while the app was closed sets the link before this view exists;
            // SwiftUI does not present a cover that already has a value on first render, so re-set it.
            if let pending = router.game {
                router.game = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { router.game = pending }
            }
        }
        .fullScreenCover(item: $router.game) { link in
            NavigationStack {
                GameDetailView(gameId: link.gameId, groupId: link.groupId)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button {
                                router.game = nil
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "xmark")
                                    Text("Kapat")
                                }
                                .font(.system(size: 15, weight: .semibold))
                            }
                        }
                    }
            }
            .adaptiveWidth()
        }
    }
}

// MARK: - CustomTabBar
struct CustomTabBar: View {
    @Binding var selectedTab: Int

    private struct TabItem {
        let icon: String
        let selectedIcon: String
        let label: String
    }

    private let items: [TabItem] = [
        TabItem(icon: "house",          selectedIcon: "house.fill",          label: "Gruplar"),
        TabItem(icon: "book",           selectedIcon: "book.fill",           label: "Kurallar"),
        TabItem(icon: "person.circle",  selectedIcon: "person.circle.fill",  label: "Profil")
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<items.count, id: \.self) { index in
                TabBarItem(
                    icon: items[index].icon,
                    selectedIcon: items[index].selectedIcon,
                    label: items[index].label,
                    isSelected: selectedTab == index
                ) {
                    withAnimation(.snappy) { selectedTab = index }
                }
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.top, 12)
        .padding(.bottom, 28)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: Radius.xxl)
                    .fill(Color.appCard)
                RoundedRectangle(cornerRadius: Radius.xxl)
                    .stroke(Color.appCardBorder, lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.2), radius: 16, y: -4)
        )
        .padding(.horizontal, Spacing.md)
        .padding(.bottom, 8)
    }
}

// MARK: - TabBarItem
private struct TabBarItem: View {
    let icon: String
    let selectedIcon: String
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                ZStack {
                    if isSelected {
                        RoundedRectangle(cornerRadius: Radius.sm)
                            .fill(Color.appPrimary.opacity(0.18))
                            .frame(width: 44, height: 30)
                            .matchedGeometryEffect(id: "tabHighlight", in: tabNS)
                    }
                    Image(systemName: isSelected ? selectedIcon : icon)
                        .font(.system(size: 19, weight: isSelected ? .semibold : .regular))
                        .foregroundStyle(
                            isSelected
                                ? LinearGradient.primaryGradient
                                : LinearGradient(
                                    colors: [Color.appTextTertiary],
                                    startPoint: .top, endPoint: .bottom
                                )
                        )
                        .scaleEffect(isSelected ? 1.08 : 1.0)
                        .animation(.bouncy, value: isSelected)
                }
                .frame(height: 30)

                Text(label)
                    .font(.system(size: 10, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? Color.appPrimary : Color.appTextTertiary)
            }
            .frame(maxWidth: .infinity)
            .animation(.snappy, value: isSelected)
        }
        .buttonStyle(.plain)
    }

    @Namespace private var tabNS
}

// MARK: - TabBar Visibility (shared state — reliable across NavigationStack pushes)
final class TabBarVisibility: ObservableObject {
    static let shared = TabBarVisibility()
    @Published var isVisible: Bool = true
    /// Number of screens currently asking for the tab bar to be hidden.
    /// A counter (instead of a plain flag) keeps the bar hidden when a pushed screen appears
    /// before the previous screen's onDisappear runs.
    private var hiders = 0
    private init() {}

    func addHider() {
        hiders += 1
        update()
    }

    func removeHider() {
        hiders = max(0, hiders - 1)
        update()
    }

    private func update() {
        let visible = hiders == 0
        if visible != isVisible {
            withAnimation(.snappy) { isVisible = visible }
        }
    }
}

extension View {
    /// Hide the custom tab bar while this view is on screen.
    /// Works inside NavigationStack pushes (unlike PreferenceKey).
    func hideTabBar(_ hidden: Bool = true) -> some View {
        modifier(HideTabBarModifier(hide: hidden))
    }
}

private struct HideTabBarModifier: ViewModifier {
    let hide: Bool
    @State private var registered = false

    func body(content: Content) -> some View {
        content
            .onAppear { sync() }
            .onDisappear { unregister() }
            .onChange(of: hide) { _ in sync() }
    }

    private func sync() {
        if hide && !registered {
            registered = true
            TabBarVisibility.shared.addHider()
        } else if !hide && registered {
            unregister()
        }
    }

    private func unregister() {
        guard registered else { return }
        registered = false
        TabBarVisibility.shared.removeHider()
    }
}

// Backwards-compat shim for any remaining preference-key references
struct TabBarVisibilityKey: PreferenceKey {
    static let defaultValue: Bool = true
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = nextValue() }
}

// Real view implementations live in their own files:
// - Views/Group/GroupListView.swift
// - Views/Stats/StatsView.swift
// - Views/Rules/RulesView.swift
// - Views/Auth/ProfileView.swift
// - Views/Auth/OnboardingView.swift
