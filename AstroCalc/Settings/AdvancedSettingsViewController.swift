//
//  AdvancedSettingsViewController.swift
//  AstroCalc
//
//  Created by Ben Brackenbury on 12/04/2023.
//

import UIKit

final class AdvancedSettingsViewController: UITableViewController {
    init() {
        super.init(style: .insetGrouped)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Advanced"
        navigationItem.largeTitleDisplayMode = .never
    }

    // MARK: - Table View Data Source

    override func numberOfSections(in tableView: UITableView) -> Int {
        1
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        1
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        "Restores theme, default tab, and shutter speed inputs to their original values."
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        var config = cell.defaultContentConfiguration()
        config.text = "Reset Settings"
        config.textProperties.color = .systemRed
        cell.contentConfiguration = config
        return cell
    }

    // MARK: - Table View Delegate

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        presentResetConfirmation(from: tableView.cellForRow(at: indexPath))
    }

    private func presentResetConfirmation(from sourceCell: UITableViewCell?) {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)

        let alert = UIAlertController(
            title: "Reset Settings?",
            message: "This cannot be undone.",
            preferredStyle: .actionSheet
        )
        alert.addAction(UIAlertAction(title: "Reset", style: .destructive) { [weak self] _ in
            self?.resetUserDefaults()
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        if let popover = alert.popoverPresentationController, let sourceView = sourceCell ?? tableView {
            popover.sourceView = sourceView
            popover.sourceRect = sourceView.bounds
        }
        present(alert, animated: true)
    }

    private func resetUserDefaults() {
        guard let bundleID = Bundle.main.bundleIdentifier else { return }
        UserDefaults.standard.removePersistentDomain(forName: bundleID)
        AppTheme.applyToAllWindows()
        NotificationCenter.default.post(name: .astroCalcDidResetSettings, object: nil)

        UINotificationFeedbackGenerator().notificationOccurred(.success)

        let confirmation = UIAlertController(
            title: "Settings have been reset to defaults",
            message: nil,
            preferredStyle: .alert
        )
        confirmation.addAction(UIAlertAction(title: "OK", style: .cancel))
        present(confirmation, animated: true)
    }
}
