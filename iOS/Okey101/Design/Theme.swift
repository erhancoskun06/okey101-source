import SwiftUI
import UIKit

// Non-isolated mirror — updated by ThemeManager, read by Color.app* static vars
nonisolated(unsafe) var currentColorTheme: ColorTheme = .obsidian

// MARK: - Color Theme (palette)
enum ColorTheme: String, CaseIterable, Identifiable {
    case obsidian  = "obsidian"   // Mevcut koyu/açık indigo teması
    case okeyTable = "okeyTable"  // Okey masası yeşili

    var id: String { rawValue }

    var label: String {
        switch self {
        case .obsidian:  return "Obsidian"
        case .okeyTable: return "Okey Masası"
        }
    }

    var icon: String {
        switch self {
        case .obsidian:  return "moon.stars.fill"
        case .okeyTable: return "leaf.fill"
        }
    }

    // Preview swatches shown in the picker
    var swatchColors: [String] {
        switch self {
        case .obsidian:  return ["12151D", "6366F1", "22D3EE"]
        case .okeyTable: return ["0E2218", "C8913A", "52B87A"]
        }
    }
}

// MARK: - Theme Mode (light / dark / system — only for Obsidian)
enum ThemeMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "Sistem"
        case .light:  return "Açık"
        case .dark:   return "Koyu"
        }
    }

    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.fill"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }

    var uiStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

// MARK: - Theme Manager
@MainActor
final class ThemeManager: ObservableObject {
    static let shared = ThemeManager()

    private static let modeKey                = "okey101.themeMode"
    private static let colorThemeKey          = "okey101.colorTheme"
    private static let greenMigrationKey      = "okey101.greenDefaultMigrationApplied"

    @Published var colorTheme: ColorTheme {
        didSet {
            currentColorTheme = colorTheme  // keep global mirror in sync
            UserDefaults.standard.set(colorTheme.rawValue, forKey: Self.colorThemeKey)
            applyToWindows()
        }
    }

    @Published var mode: ThemeMode {
        didSet {
            UserDefaults.standard.set(mode.rawValue, forKey: Self.modeKey)
            applyToWindows()
        }
    }

    private init() {
        let defaults = UserDefaults.standard
        let rawMode  = defaults.string(forKey: Self.modeKey) ?? ThemeMode.dark.rawValue
        // One-time migration: any user (including existing ones who picked
        // another theme before this update) gets switched to Okey Masası once.
        // After this they can switch back manually and the choice will stick.
        let migrated = defaults.bool(forKey: Self.greenMigrationKey)
        let rawTheme: String
        if migrated {
            rawTheme = defaults.string(forKey: Self.colorThemeKey) ?? ColorTheme.okeyTable.rawValue
        } else {
            rawTheme = ColorTheme.okeyTable.rawValue
            defaults.set(rawTheme, forKey: Self.colorThemeKey)
            defaults.set(true, forKey: Self.greenMigrationKey)
        }
        self.mode        = ThemeMode(rawValue: rawMode) ?? .dark
        self.colorTheme  = ColorTheme(rawValue: rawTheme) ?? .okeyTable
        currentColorTheme = self.colorTheme  // sync global mirror on startup
    }

    /// Resolves the correct UIUserInterfaceStyle for the current theme + mode combination.
    func applyToWindows() {
        // Okey Masası is always dark
        let style: UIUserInterfaceStyle = colorTheme == .okeyTable ? .dark : mode.uiStyle
        for scene in UIApplication.shared.connectedScenes {
            guard let ws = scene as? UIWindowScene else { continue }
            for window in ws.windows {
                window.overrideUserInterfaceStyle = style
            }
        }
    }
}
