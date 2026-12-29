import Foundation
import Testing
import UIKit
@testable import AstroCalc

struct UIKitAppTests {
    private func makeIsolatedDefaults() -> (UserDefaults, String) {
        let suiteName = "com.benbrackenbury.AstroCalcTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return (defaults, suiteName)
    }

    @Test func rootTabBarControllerCreatesShutterSpeedAndSettingsTabs() {
        let controller = RootTabBarController()
        controller.loadViewIfNeeded()

        #expect(controller.viewControllers?.count == 2)
        #expect(controller.viewControllers?[0].tabBarItem.title == AppTab.shutterSpeed.title)
        #expect(controller.viewControllers?[1].tabBarItem.title == AppTab.settings.title)
    }

    @Test func shutterSpeedViewControllerUpdatesAndResets() {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let controller = ShutterSpeedViewController(defaults: defaults)
        controller.loadViewIfNeeded()

        #expect(controller.focalLength == ShutterSpeedCalculator.defaultFocalLength)
        #expect(controller.tableView(controller.tableView, numberOfRowsInSection: 1) == 1)

        controller.updateFocalLength(50)
        #expect(controller.focalLength == 50)
        let expectedTenSeconds = "\(10.0.formatted(.number.precision(.fractionLength(2)))) seconds"
        #expect(controller.resultValueLabel.text == expectedTenSeconds)

        controller.setSensorCropped(true, animated: false)
        controller.updateSensorCrop(1.5)
        #expect(controller.tableView(controller.tableView, numberOfRowsInSection: 1) == 2)
        #expect(abs(controller.shutterSpeed - (500.0 / 75.0)) < 0.0001)

        // Verify persisted focal length, cropped state, and crop factor restore on a fresh controller.
        let restored = ShutterSpeedViewController(defaults: defaults)
        restored.loadViewIfNeeded()
        #expect(restored.focalLength == 50)
        #expect(restored.isCropped == 1)
        #expect(restored.sensorCrop == 1.5)
        #expect(restored.tableView(restored.tableView, numberOfRowsInSection: 1) == 2)

        controller.resetToDefault()
        #expect(controller.focalLength == ShutterSpeedCalculator.defaultFocalLength)
        #expect(controller.isCropped == 0)
        #expect(controller.sensorCrop == ShutterSpeedCalculator.defaultCropFactor)
        #expect(controller.tableView(controller.tableView, numberOfRowsInSection: 1) == 1)
    }

    @Test func lensComparisonTracksSensorAndKeepsTheSelectionWhenFolded() throws {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let controller = ShutterSpeedViewController(defaults: defaults)
        let view = try #require(controller.view)
        let lenses = controller.comparisons
        func resize(width: CGFloat, height: CGFloat, regular: Bool) {
            controller.traitOverrides.horizontalSizeClass = regular ? .regular : .compact
            view.frame = CGRect(x: 0, y: 0, width: width, height: height)
            view.setNeedsLayout()
            view.layoutIfNeeded()
        }

        resize(width: 466, height: 678, regular: false)
        #expect(lenses.isHidden)
        #expect(controller.tableView.numberOfSections == 4)
        resize(width: 951, height: 669, regular: true)
        #expect(!lenses.isHidden)
        #expect(controller.tableView.numberOfSections == 3)
        #expect(lenses.frame.minX >= controller.tableView.frame.maxX)
        #expect(lenses.frame.height == view.bounds.height)
        let index = IndexPath(row: 5, section: 0)
        let cell = try #require(lenses.cellForRow(at: index))
        #expect(cell.accessibilityLabel == "50 millimeters")
        #expect(cell.accessibilityValue == "\(10.0.formatted(.number.precision(.fractionLength(2)))) seconds")
        controller.setSensorCropped(true, animated: false)
        controller.updateSensorCrop(1.5)
        #expect(cell.accessibilityValue == "\((500.0 / 75.0).formatted(.number.precision(.fractionLength(2)))) seconds")

        controller.tableView(lenses, didSelectRowAt: index)
        #expect(controller.focalLength == 50)
        #expect(cell.accessoryType == .checkmark)
        #expect(controller.resultValueLabel.text == cell.accessibilityValue)

        resize(width: 350, height: 669, regular: false)
        #expect(lenses.isHidden)
        #expect(controller.focalLength == 50)
        #expect(controller.sensorCrop == 1.5)
        #expect(controller.tableView.frame.width == view.bounds.width)
        let foldedLens = controller.tableView(controller.tableView, cellForRowAt: IndexPath(row: 5, section: 3))
        #expect(foldedLens.accessoryType == .checkmark)
        resize(width: 669, height: 951, regular: true)
        #expect(!lenses.isHidden)
        #expect(lenses.cellForRow(at: index)?.accessoryType == .checkmark)
        controller.resetToDefault()
        #expect(lenses.cellForRow(at: index)?.accessoryType == UITableViewCell.AccessoryType.none)
        #expect(controller.focalLength == ShutterSpeedCalculator.defaultFocalLength)

        controller.traitOverrides.preferredContentSizeCategory = .accessibilityExtraLarge
        resize(width: 951, height: 669, regular: true)
        #expect(lenses.isHidden)
        #expect(controller.tableView.numberOfSections == 4)
    }

    @Test func narrowStepperRowsGrowAndShrinkWithTextSize() throws {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let controller = ShutterSpeedViewController(defaults: defaults)
        // Dynamic Type only propagates to the stepper stacks in a window.
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let host = UIViewController()
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        let view = try #require(controller.view)
        let table = controller.tableView
        host.addChild(controller)
        host.view.addSubview(view)
        controller.didMove(toParent: host)
        view.frame = CGRect(x: 0, y: 0, width: 372, height: 720)
        controller.setSensorCropped(true, animated: false)
        controller.updateSensorCrop(1.5)
        controller.updateFocalLength(37)

        func heights(at size: UIContentSizeCategory) -> [CGFloat] {
            controller.traitOverrides.preferredContentSizeCategory = size
            controller.updateTraitsIfNeeded()
            view.setNeedsLayout()
            view.layoutIfNeeded()
            table.layoutIfNeeded()
            return [IndexPath(row: 0, section: 0), IndexPath(row: 1, section: 1)].map {
                table.rectForRow(at: $0).height
            }
        }

        let original = heights(at: .large)
        let larger = heights(at: .accessibilityExtraLarge)
        #expect(larger[0] > original[0])
        #expect(larger[1] > original[1])
        #expect(heights(at: .large) == original)
        #expect(controller.focalLength == 37)
        #expect(controller.sensorCrop == 1.5)
        #expect(controller.comparisons.isHidden)
    }

    @Test func comparisonPanesUseBothSidesOfAnOffCenterFold() {
        let book = ShutterSpeedViewController.comparisonPanes(
            in: CGRect(x: 64, y: 44, width: 887, height: 589),
            division: CGRect(x: 453, y: 0, width: 44, height: 669),
            direction: .rightToLeft
        )
        #expect(book.calculator.minX == 497)
        #expect(book.calculator.maxX == 951)
        #expect(book.lenses.minX == 64)
        #expect(book.lenses.maxX == 453)

        let tabletop = ShutterSpeedViewController.comparisonPanes(
            in: CGRect(x: 0, y: 95, width: 669, height: 822),
            division: CGRect(x: 0, y: 451, width: 669, height: 48),
            direction: .leftToRight
        )
        #expect(tabletop.calculator.maxY == 451)
        #expect(tabletop.lenses.minY == 499)
        #expect(tabletop.lenses.maxY == 917)
    }

    @Test func selectingALensRevealsTheResultInShortWindows() throws {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let controller = ShutterSpeedViewController(defaults: defaults)
        let view = try #require(controller.view)
        view.frame = CGRect(x: 0, y: 0, width: 678, height: 300)
        controller.setSensorCropped(true, animated: false)
        view.layoutIfNeeded()
        let result = IndexPath(row: 0, section: 2)
        let calculator = controller.tableView
        #expect(!controller.comparisons.isHidden)
        #expect(!calculator.bounds.intersects(calculator.rectForRow(at: result)))
        controller.updateFocalLength(40)
        let reading = try #require(controller.resultValueLabel.text)
        #expect(controller.navigationItem.title?.contains(reading) == true)
        UIView.performWithoutAnimation {
            controller.tableView(controller.comparisons, didSelectRowAt: IndexPath(row: 1, section: 0))
        }
        #expect(calculator.bounds.contains(calculator.rectForRow(at: result)))
        view.frame = CGRect(x: 0, y: 0, width: 466, height: 678)
        view.setNeedsLayout()
        view.layoutIfNeeded()
        #expect(controller.navigationItem.title == controller.title)
    }

    @Test func appThemeMapsToUIUserInterfaceStyle() {
        #expect(AppTheme.system.userInterfaceStyle == .unspecified)
        #expect(AppTheme.light.userInterfaceStyle == .light)
        #expect(AppTheme.dark.userInterfaceStyle == .dark)

        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        #expect(AppTheme.stored(in: defaults) == .system)
        AppTheme.set(.dark, in: defaults)
        #expect(AppTheme.stored(in: defaults) == .dark)
    }

    @Test func settingsAndHelpViewControllersLoadCleanly() {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        AppTheme.set(.dark, in: defaults)
        let settings = SettingsViewController(defaults: defaults)
        settings.loadViewIfNeeded()
        #expect(settings.numberOfSections(in: settings.tableView) == 4)
        _ = settings.tableView(settings.tableView, cellForRowAt: IndexPath(row: 0, section: 0))
        _ = settings.tableView(settings.tableView, cellForRowAt: IndexPath(row: 0, section: 1))
        #expect(settings.defaultTabButton.configuration?.title == AppTab.shutterSpeed.title)
        #expect(settings.themeButton.configuration?.title == AppTheme.dark.title)

        let advanced = AdvancedSettingsViewController()
        advanced.loadViewIfNeeded()
        #expect(advanced.tableView(advanced.tableView, numberOfRowsInSection: 0) == 1)

        let help = HelpViewController.shutterSpeedHelp()
        help.loadViewIfNeeded()
        #expect(help.title == "How this works")
    }
}
