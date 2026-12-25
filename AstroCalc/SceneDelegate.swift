//
//  SceneDelegate.swift
//  AstroCalc
//
//  Created by Ben Brackenbury on 13/01/2024.
//  Copyright © 2024 Ben Brackenbury. All rights reserved.
//

import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let window = UIWindow(windowScene: windowScene)
        window.tintColor = UIColor(named: "AccentColor")
        window.overrideUserInterfaceStyle = AppTheme.current.userInterfaceStyle
        window.rootViewController = RootTabBarController()
        window.makeKeyAndVisible()
        self.window = window
    }
}
