import SwiftUI
import UIKit

@main
struct Okey101App: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var auth = AuthService.shared
    @StateObject private var theme = ThemeManager.shared

    init() {
        // Transparent navigation bar appearance — text follows current trait
        let navBarAppearance = UINavigationBarAppearance()
        navBarAppearance.configureWithTransparentBackground()
        navBarAppearance.backgroundColor = .clear
        let dynamicLabel = UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(Color(hex: "F5F6FA"))
                : UIColor(Color(hex: "0F172A"))
        }
        navBarAppearance.titleTextAttributes = [
            .foregroundColor: dynamicLabel,
            .font: UIFont.systemFont(ofSize: 17, weight: .semibold)
        ]
        navBarAppearance.largeTitleTextAttributes = [
            .foregroundColor: dynamicLabel
        ]
        UINavigationBar.appearance().standardAppearance   = navBarAppearance
        UINavigationBar.appearance().compactAppearance    = navBarAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navBarAppearance
        UINavigationBar.appearance().tintColor            = UIColor(Color.appPrimary)

        // Tab bar hidden (we use custom tab bar)
        UITabBar.appearance().isHidden = true
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if auth.isLoggedIn {
                    MainTabView()
                } else {
                    OnboardingView()
                }
            }
            .adaptiveWidth()
            // Force full re-render on color theme change so Color.app* pick up new values
            .id(theme.colorTheme)
            .preferredColorScheme(theme.colorTheme == .okeyTable ? .dark : theme.mode.colorScheme)
            .onAppear {
                auth.checkAuth()
                if auth.isLoggedIn { PushService.shared.start() }
                theme.applyToWindows()
            }
            .environmentObject(auth)
            .environmentObject(theme)
        }
    }
}
