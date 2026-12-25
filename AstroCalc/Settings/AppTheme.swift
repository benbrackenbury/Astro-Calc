//
//  AppTheme.swift
//  AstroCalc
//
//  Created by Ben Brackenbury on 12/04/2023.
//

import UIKit

enum AppTheme: String, CaseIterable, Identifiable, Codable {
    static let storageKey = "appTheme"

    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var id: String { rawValue }

    var title: String { rawValue }

    var userInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }

    static var current: AppTheme {
        get { stored(in: .standard) }
        set { set(newValue, in: .standard) }
    }

    static func set(_ theme: AppTheme, in defaults: UserDefaults = .standard) {
        defaults.set(theme.rawValue, forKey: storageKey)
        if defaults === UserDefaults.standard {
            applyToAllWindows()
        }
    }

    static func stored(in defaults: UserDefaults) -> AppTheme {
        guard let rawValue = defaults.string(forKey: storageKey),
              let theme = AppTheme(rawValue: rawValue) else {
            return .system
        }
        return theme
    }

    static func applyToAllWindows() {
        let style = current.userInterfaceStyle
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = style
            }
        }
    }
}

extension Notification.Name {
    static let astroCalcDidResetSettings = Notification.Name("com.benbrackenbury.AstroCalc.didResetSettings")
}
