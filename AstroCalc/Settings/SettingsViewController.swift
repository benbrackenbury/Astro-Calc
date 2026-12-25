//
//  SettingsViewController.swift
//  AstroCalc
//
//  Created by Ben Brackenbury on 12/04/2023.
//

import StoreKit
import UIKit

final class SettingsViewController: UITableViewController {
    private enum Section: Int, CaseIterable {
        case general
        case appearance
        case about
        case advanced
    }

    private let defaults: UserDefaults

    let defaultTabButton = UIButton(type: .system)
    let themeButton = UIButton(type: .system)

    private lazy var defaultTabCell = makeMenuPickerCell(
        title: "Default Tab",
        button: defaultTabButton,
        accessibilityHint: "The tab shown when the app launches."
    )
    private lazy var themeCell = makeMenuPickerCell(
        title: "Theme",
        button: themeButton,
        accessibilityHint: "Changes the app appearance between system, light, and dark."
    )

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        super.init(style: .insetGrouped)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Settings"
        navigationItem.largeTitleDisplayMode = .automatic

        configureMenuButton(
            defaultTabButton,
            accessibilityLabel: "Default Tab",
            accessibilityHint: "The tab shown when the app launches."
        )
        configureMenuButton(
            themeButton,
            accessibilityLabel: "Theme",
            accessibilityHint: "Changes the app appearance between system, light, and dark."
        )
        rebuildMenus()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSettingsReset),
            name: .astroCalcDidResetSettings,
            object: nil
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        rebuildMenus()
    }

    // MARK: - Table View Data Source

    override func numberOfSections(in tableView: UITableView) -> Int {
        Section.allCases.count
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        guard let section = Section(rawValue: section) else { return 0 }
        switch section {
        case .general, .appearance, .advanced:
            return 1
        case .about:
            return 3
        }
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        guard let section = Section(rawValue: section) else { return nil }
        switch section {
        case .general:
            return "General"
        case .appearance:
            return "Appearance"
        case .about:
            return "About"
        case .advanced:
            return "Advanced"
        }
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let section = Section(rawValue: indexPath.section) else { return UITableViewCell() }
        switch (section, indexPath.row) {
        case (.general, 0):
            return defaultTabCell
        case (.appearance, 0):
            return themeCell
        case (.about, 0):
            return makeValueCell(title: "App", value: Bundle.appDisplayName)
        case (.about, 1):
            return makeValueCell(title: "Version", value: Bundle.appVersion)
        case (.about, 2):
            return makeActionCell(title: "Review \(Bundle.appDisplayName)")
        case (.advanced, 0):
            return makeDisclosureCell(title: "Advanced")
        default:
            return UITableViewCell()
        }
    }

    // MARK: - Table View Delegate

    override func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        guard let section = Section(rawValue: indexPath.section) else { return false }
        switch (section, indexPath.row) {
        case (.about, 2), (.advanced, 0):
            return true
        default:
            return false
        }
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let section = Section(rawValue: indexPath.section) else { return }
        switch (section, indexPath.row) {
        case (.about, 2):
            if let windowScene = view.window?.windowScene {
                AppStore.requestReview(in: windowScene)
            }
        case (.advanced, 0):
            navigationController?.pushViewController(AdvancedSettingsViewController(), animated: true)
        default:
            break
        }
    }

    // MARK: - Menu & Cell Builders

    private func rebuildMenus() {
        let selectedTab = AppTab.storedDefault(in: defaults)
        let tabActions = AppTab.allCases
            .filter { $0 != .settings }
            .map { tab in
                UIAction(
                    title: tab.title,
                    image: UIImage(systemName: tab.iconName),
                    state: tab == selectedTab ? .on : .off
                ) { [weak self] _ in
                    guard let self else { return }
                    self.defaults.set(tab.rawValue, forKey: AppTab.storageKey)
                    self.rebuildMenus()
                }
            }
        var tabConfig = defaultTabButton.configuration ?? makeMenuButtonConfiguration()
        tabConfig.title = selectedTab.title
        defaultTabButton.configuration = tabConfig
        defaultTabButton.menu = UIMenu(children: tabActions)

        let selectedTheme = AppTheme.stored(in: defaults)
        let themeActions = AppTheme.allCases.map { theme in
            UIAction(
                title: theme.title,
                state: theme == selectedTheme ? .on : .off
            ) { [weak self] _ in
                guard let self else { return }
                AppTheme.set(theme, in: self.defaults)
                self.rebuildMenus()
            }
        }
        var themeConfig = themeButton.configuration ?? makeMenuButtonConfiguration()
        themeConfig.title = selectedTheme.title
        themeButton.configuration = themeConfig
        themeButton.menu = UIMenu(children: themeActions)
    }

    private func makeMenuButtonConfiguration() -> UIButton.Configuration {
        var config = UIButton.Configuration.plain()
        config.baseForegroundColor = .secondaryLabel
        config.indicator = .popup
        config.contentInsets = .zero
        return config
    }

    private func configureMenuButton(_ button: UIButton, accessibilityLabel: String, accessibilityHint: String) {
        button.configuration = makeMenuButtonConfiguration()
        button.showsMenuAsPrimaryAction = true
        button.changesSelectionAsPrimaryAction = true
        button.contentHorizontalAlignment = .trailing
        button.accessibilityLabel = accessibilityLabel
        button.accessibilityHint = accessibilityHint
        button.setContentHuggingPriority(.required, for: .horizontal)
    }

    private func makeMenuPickerCell(title: String, button: UIButton, accessibilityHint: String) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        cell.selectionStyle = .none

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .preferredFont(forTextStyle: .body)
        titleLabel.textColor = .label
        titleLabel.adjustsFontForContentSizeCategory = true

        if button.configuration == nil {
            configureMenuButton(button, accessibilityLabel: title, accessibilityHint: accessibilityHint)
        }

        let stack = UIStackView(arrangedSubviews: [titleLabel, button])
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false

        cell.contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.topAnchor),
            stack.leadingAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.bottomAnchor),
        ])
        return cell
    }

    private func makeValueCell(title: String, value: String) -> UITableViewCell {
        let cell = UITableViewCell(style: .value1, reuseIdentifier: nil)
        var config = UIListContentConfiguration.valueCell()
        config.text = title
        config.secondaryText = value
        cell.contentConfiguration = config
        cell.selectionStyle = .none
        return cell
    }

    private func makeActionCell(title: String) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        var config = cell.defaultContentConfiguration()
        config.text = title
        config.textProperties.color = view.tintColor
        cell.contentConfiguration = config
        return cell
    }

    private func makeDisclosureCell(title: String) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        var config = cell.defaultContentConfiguration()
        config.text = title
        cell.contentConfiguration = config
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    @objc private func handleSettingsReset() {
        rebuildMenus()
    }
}

extension Bundle {
    static var appDisplayName: String {
        let displayName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
        let bundleName = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String
        return displayName ?? bundleName ?? "Astro Calc"
    }

    static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown"
    }
}
