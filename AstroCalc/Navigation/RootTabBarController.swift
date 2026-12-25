//
//  RootTabBarController.swift
//  AstroCalc
//
//  Created by Ben Brackenbury on 14/04/2023.
//  Copyright © 2023 Ben Brackenbury. All rights reserved.
//

import UIKit

final class RootTabBarController: UITabBarController {
    override func viewDidLoad() {
        super.viewDidLoad()

        let shutterSpeedController = UINavigationController(rootViewController: ShutterSpeedViewController())
        shutterSpeedController.tabBarItem = UITabBarItem(
            title: AppTab.shutterSpeed.title,
            image: UIImage(systemName: AppTab.shutterSpeed.iconName),
            tag: AppTab.shutterSpeed.rawValue
        )

        let settingsController = UINavigationController(rootViewController: SettingsViewController())
        settingsController.navigationBar.prefersLargeTitles = true
        settingsController.tabBarItem = UITabBarItem(
            title: AppTab.settings.title,
            image: UIImage(systemName: AppTab.settings.iconName),
            tag: AppTab.settings.rawValue
        )

        viewControllers = [shutterSpeedController, settingsController]
        selectedIndex = AppTab.storedDefault().rawValue
        tabBarMinimizeBehavior = .onScrollDown
    }
}
