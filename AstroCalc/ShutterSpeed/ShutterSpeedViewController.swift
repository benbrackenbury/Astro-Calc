//
//  ShutterSpeedViewController.swift
//  AstroCalc
//
//  Created by Ben Brackenbury on 17/06/2020.
//

import UIKit

final class ShutterSpeedViewController: UITableViewController {
    private enum Section: Int, CaseIterable {
        case focalLength
        case sensorCrop
        case result
    }

    private enum StorageKey {
        static let focalLength = "focalLength"
        static let isCropped = "isCropped"
        static let sensorCrop = "sensorCrop"
    }

    private let defaults: UserDefaults

    private(set) var focalLength: Double = ShutterSpeedCalculator.defaultFocalLength
    private(set) var isCropped: Int = 0
    private(set) var sensorCrop: Double = ShutterSpeedCalculator.defaultCropFactor

    private var usesCropSensor: Bool { isCropped == 1 }

    private var effectiveCropFactor: Double {
        usesCropSensor ? sensorCrop : ShutterSpeedCalculator.fullFrameCropFactor
    }

    var shutterSpeed: Double {
        ShutterSpeedCalculator.maximumShutterSpeed(
            focalLength: focalLength,
            cropFactor: effectiveCropFactor
        )
    }

    private var sensorCropFooterText: String {
        usesCropSensor
            ? "Crop factor is applied to focal length in the 500 rule."
            : "Full-frame sensors use a crop factor of 1."
    }

    private lazy var moreBarButtonItem: UIBarButtonItem = {
        let resetAction = UIAction(
            title: "Reset Values",
            image: UIImage(systemName: "arrow.counterclockwise"),
            attributes: .destructive
        ) { [weak self] _ in
            self?.presentResetConfirmation()
        }
        let item = UIBarButtonItem(
            title: "More",
            image: UIImage(systemName: "ellipsis.circle"),
            menu: UIMenu(children: [resetAction])
        )
        return item
    }()

    private lazy var helpBarButtonItem: UIBarButtonItem = {
        let item = UIBarButtonItem(
            image: UIImage(systemName: "info.circle"),
            style: .plain,
            target: self,
            action: #selector(presentHelp)
        )
        item.accessibilityLabel = "Help"
        return item
    }()

    private let focalLengthValueLabel = UILabel()
    private let focalLengthStepper = UIStepper()
    private let focalLengthSlider = UISlider()
    private let sensorSegmentedControl = UISegmentedControl(items: ["Full", "Cropped"])
    private let cropFactorValueLabel = UILabel()
    private let cropFactorStepper = UIStepper()
    let resultValueLabel = UILabel()

    private lazy var focalLengthStepperCell = makeStepperCell(
        title: "Focal length",
        valueLabel: focalLengthValueLabel,
        stepper: focalLengthStepper
    )
    private lazy var focalLengthSliderCell = makeSliderCell()
    private lazy var sensorTypeCell = makeSensorTypeCell()
    private lazy var cropFactorStepperCell = makeStepperCell(
        title: "Crop factor",
        valueLabel: cropFactorValueLabel,
        stepper: cropFactorStepper
    )
    private lazy var resultCell = makeResultCell()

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

        title = "Shutter Speed"
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.rightBarButtonItems = [moreBarButtonItem, helpBarButtonItem]

        tableView.allowsSelection = false
        tableView.keyboardDismissMode = .onDrag

        configureControls()
        loadStoredValues()
        syncUI()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSettingsReset),
            name: .astroCalcDidResetSettings,
            object: nil
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshFromDefaultsIfNeeded()
    }

    // MARK: - Table View Data Source

    override func numberOfSections(in tableView: UITableView) -> Int {
        Section.allCases.count
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        guard let section = Section(rawValue: section) else { return 0 }
        switch section {
        case .focalLength:
            return 2
        case .sensorCrop:
            return usesCropSensor ? 2 : 1
        case .result:
            return 1
        }
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        guard let section = Section(rawValue: section) else { return nil }
        switch section {
        case .focalLength:
            return "Focal Length"
        case .sensorCrop:
            return "Sensor Crop"
        case .result:
            return nil
        }
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        guard let section = Section(rawValue: section), section == .sensorCrop else { return nil }
        return sensorCropFooterText
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let section = Section(rawValue: indexPath.section) else { return UITableViewCell() }
        switch (section, indexPath.row) {
        case (.focalLength, 0):
            return focalLengthStepperCell
        case (.focalLength, 1):
            return focalLengthSliderCell
        case (.sensorCrop, 0):
            return sensorTypeCell
        case (.sensorCrop, 1):
            return cropFactorStepperCell
        case (.result, 0):
            return resultCell
        default:
            return UITableViewCell()
        }
    }

    // MARK: - Setup

    private func configureControls() {
        focalLengthValueLabel.font = Self.monospacedDigitFont(forTextStyle: .body)
        focalLengthValueLabel.textColor = .secondaryLabel
        focalLengthValueLabel.adjustsFontForContentSizeCategory = true
        focalLengthValueLabel.setContentHuggingPriority(.required, for: .horizontal)

        focalLengthStepper.minimumValue = ShutterSpeedCalculator.minimumFocalLength
        focalLengthStepper.maximumValue = ShutterSpeedCalculator.maximumFocalLength
        focalLengthStepper.stepValue = 1
        focalLengthStepper.accessibilityLabel = "Focal length"
        focalLengthStepper.addTarget(self, action: #selector(focalLengthStepperChanged(_:)), for: .valueChanged)

        focalLengthSlider.minimumValue = Float(ShutterSpeedCalculator.minimumFocalLength)
        focalLengthSlider.maximumValue = Float(ShutterSpeedCalculator.maximumFocalLength)
        focalLengthSlider.addTarget(self, action: #selector(focalLengthSliderChanged(_:)), for: .valueChanged)

        sensorSegmentedControl.accessibilityLabel = "Sensor type"
        sensorSegmentedControl.addTarget(self, action: #selector(sensorTypeChanged(_:)), for: .valueChanged)

        cropFactorValueLabel.font = Self.monospacedDigitFont(forTextStyle: .body)
        cropFactorValueLabel.textColor = .secondaryLabel
        cropFactorValueLabel.adjustsFontForContentSizeCategory = true
        cropFactorValueLabel.setContentHuggingPriority(.required, for: .horizontal)

        cropFactorStepper.minimumValue = ShutterSpeedCalculator.minimumCropFactor
        cropFactorStepper.maximumValue = ShutterSpeedCalculator.maximumCropFactor
        cropFactorStepper.stepValue = ShutterSpeedCalculator.cropFactorStep
        cropFactorStepper.accessibilityLabel = "Crop factor"
        cropFactorStepper.addTarget(self, action: #selector(cropFactorStepperChanged(_:)), for: .valueChanged)

        resultValueLabel.font = Self.monospacedDigitFont(forTextStyle: .largeTitle, weight: .bold)
        resultValueLabel.textColor = .label
        resultValueLabel.textAlignment = .center
        resultValueLabel.numberOfLines = 0
        resultValueLabel.adjustsFontForContentSizeCategory = true
    }

    private func makeStepperCell(title: String, valueLabel: UILabel, stepper: UIStepper) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .preferredFont(forTextStyle: .body)
        titleLabel.textColor = .label
        titleLabel.adjustsFontForContentSizeCategory = true

        let stack = UIStackView(arrangedSubviews: [titleLabel, valueLabel, stepper])
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 12
        stack.setCustomSpacing(8, after: titleLabel)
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

    private func makeSliderCell() -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        cell.accessibilityElementsHidden = true

        let minLabel = UILabel()
        minLabel.text = "\(Int(ShutterSpeedCalculator.minimumFocalLength))"
        minLabel.font = .preferredFont(forTextStyle: .caption1)
        minLabel.textColor = .secondaryLabel
        minLabel.adjustsFontForContentSizeCategory = true

        let maxLabel = UILabel()
        maxLabel.text = "\(Int(ShutterSpeedCalculator.maximumFocalLength))"
        maxLabel.font = .preferredFont(forTextStyle: .caption1)
        maxLabel.textColor = .secondaryLabel
        maxLabel.adjustsFontForContentSizeCategory = true

        let stack = UIStackView(arrangedSubviews: [minLabel, focalLengthSlider, maxLabel])
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 10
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

    private func makeSensorTypeCell() -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        sensorSegmentedControl.translatesAutoresizingMaskIntoConstraints = false
        cell.contentView.addSubview(sensorSegmentedControl)

        NSLayoutConstraint.activate([
            sensorSegmentedControl.topAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.topAnchor),
            sensorSegmentedControl.leadingAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.leadingAnchor),
            sensorSegmentedControl.trailingAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.trailingAnchor),
            sensorSegmentedControl.bottomAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.bottomAnchor),
        ])
        return cell
    }

    private func makeResultCell() -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        cell.isAccessibilityElement = true
        cell.accessibilityLabel = "Maximum shutter speed"
        cell.accessibilityTraits = .updatesFrequently

        let titleLabel = UILabel()
        titleLabel.text = "Maximum shutter speed"
        titleLabel.font = .preferredFont(forTextStyle: .subheadline)
        titleLabel.textColor = .secondaryLabel
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0
        titleLabel.adjustsFontForContentSizeCategory = true

        let stack = UIStackView(arrangedSubviews: [titleLabel, resultValueLabel])
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false

        cell.contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.topAnchor, constant: 8),
            stack.leadingAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.bottomAnchor, constant: -8),
        ])
        return cell
    }

    // MARK: - State & Persistence

    private func loadStoredValues() {
        let storedFocal = defaults.object(forKey: StorageKey.focalLength) != nil
            ? defaults.double(forKey: StorageKey.focalLength)
            : ShutterSpeedCalculator.defaultFocalLength
        let safeFocal = storedFocal.isNaN ? ShutterSpeedCalculator.defaultFocalLength : storedFocal
        focalLength = min(
            max(safeFocal.rounded(), ShutterSpeedCalculator.minimumFocalLength),
            ShutterSpeedCalculator.maximumFocalLength
        )

        let storedIsCropped = defaults.object(forKey: StorageKey.isCropped) != nil
            ? defaults.integer(forKey: StorageKey.isCropped)
            : 0
        isCropped = storedIsCropped == 1 ? 1 : 0

        let storedCrop = defaults.object(forKey: StorageKey.sensorCrop) != nil
            ? defaults.double(forKey: StorageKey.sensorCrop)
            : ShutterSpeedCalculator.defaultCropFactor
        let safeCrop = storedCrop.isNaN ? ShutterSpeedCalculator.defaultCropFactor : storedCrop
        sensorCrop = min(
            max((safeCrop * 10).rounded() / 10, ShutterSpeedCalculator.minimumCropFactor),
            ShutterSpeedCalculator.maximumCropFactor
        )
    }

    private func refreshFromDefaultsIfNeeded() {
        let wasCropped = usesCropSensor
        loadStoredValues()
        syncUI()
        if wasCropped != usesCropSensor {
            if view.window != nil {
                tableView.reloadSections(IndexSet(integer: Section.sensorCrop.rawValue), with: .none)
            } else {
                tableView.reloadData()
            }
        }
    }

    private func syncUI() {
        focalLengthStepper.value = focalLength
        focalLengthSlider.value = Float(focalLength)
        focalLengthValueLabel.text = "\(focalLength.formatted(.number.precision(.fractionLength(0)))) mm"
        focalLengthStepper.accessibilityValue = "\(Int(focalLength)) millimeters"

        sensorSegmentedControl.selectedSegmentIndex = isCropped

        cropFactorStepper.value = sensorCrop
        let formattedCrop = sensorCrop.formatted(.number.precision(.fractionLength(1)))
        cropFactorValueLabel.text = formattedCrop
        cropFactorStepper.accessibilityValue = formattedCrop

        updateResultDisplay()
    }

    private func updateResultDisplay() {
        let formatted = "\(shutterSpeed.formatted(.number.precision(.fractionLength(2)))) seconds"
        resultValueLabel.text = formatted
        resultCell.accessibilityValue = formatted
    }

    // MARK: - Actions

    @objc private func focalLengthStepperChanged(_ sender: UIStepper) {
        updateFocalLength(sender.value)
    }

    @objc private func focalLengthSliderChanged(_ sender: UISlider) {
        let stepped = Double(sender.value.rounded())
        sender.value = Float(stepped)
        updateFocalLength(stepped)
    }

    func updateFocalLength(_ value: Double) {
        let clamped = min(
            max(value.rounded(), ShutterSpeedCalculator.minimumFocalLength),
            ShutterSpeedCalculator.maximumFocalLength
        )
        focalLength = clamped
        defaults.set(clamped, forKey: StorageKey.focalLength)
        focalLengthStepper.value = clamped
        focalLengthSlider.value = Float(clamped)
        focalLengthValueLabel.text = "\(clamped.formatted(.number.precision(.fractionLength(0)))) mm"
        focalLengthStepper.accessibilityValue = "\(Int(clamped)) millimeters"
        updateResultDisplay()
    }

    @objc private func sensorTypeChanged(_ sender: UISegmentedControl) {
        setSensorCropped(sender.selectedSegmentIndex == 1, animated: true)
    }

    func setSensorCropped(_ cropped: Bool, animated: Bool) {
        let newValue = cropped ? 1 : 0
        guard newValue != isCropped else { return }

        isCropped = newValue
        defaults.set(newValue, forKey: StorageKey.isCropped)
        sensorSegmentedControl.selectedSegmentIndex = newValue
        updateResultDisplay()

        guard view.window != nil else {
            tableView.reloadData()
            return
        }

        let indexPath = IndexPath(row: 1, section: Section.sensorCrop.rawValue)
        let animation: UITableView.RowAnimation = animated ? .automatic : .none
        tableView.performBatchUpdates {
            if usesCropSensor {
                tableView.insertRows(at: [indexPath], with: animation)
            } else {
                tableView.deleteRows(at: [indexPath], with: animation)
            }
            if let footerView = tableView.footerView(forSection: Section.sensorCrop.rawValue) {
                var config = UIListContentConfiguration.footer()
                config.text = sensorCropFooterText
                footerView.contentConfiguration = config
            }
        }
    }

    @objc private func cropFactorStepperChanged(_ sender: UIStepper) {
        updateSensorCrop(sender.value)
    }

    func updateSensorCrop(_ value: Double) {
        let rounded = (value * 10).rounded() / 10
        let clamped = min(
            max(rounded, ShutterSpeedCalculator.minimumCropFactor),
            ShutterSpeedCalculator.maximumCropFactor
        )
        sensorCrop = clamped
        defaults.set(clamped, forKey: StorageKey.sensorCrop)
        cropFactorStepper.value = clamped
        let formatted = clamped.formatted(.number.precision(.fractionLength(1)))
        cropFactorValueLabel.text = formatted
        cropFactorStepper.accessibilityValue = formatted
        updateResultDisplay()
    }

    @objc private func presentHelp() {
        let helpController = HelpViewController.shutterSpeedHelp()
        let navigationController = UINavigationController(rootViewController: helpController)
        if let sheet = navigationController.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
            sheet.prefersScrollingExpandsWhenScrolledToEdge = true
        }
        present(navigationController, animated: true)
    }

    private func presentResetConfirmation() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)

        let alert = UIAlertController(
            title: "Reset form values?",
            message: nil,
            preferredStyle: .actionSheet
        )
        alert.addAction(UIAlertAction(title: "Reset to default", style: .destructive) { [weak self] _ in
            self?.resetToDefault()
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.popoverPresentationController?.barButtonItem = moreBarButtonItem
        present(alert, animated: true)
    }

    func resetToDefault() {
        let wasCropped = usesCropSensor
        focalLength = ShutterSpeedCalculator.defaultFocalLength
        isCropped = 0
        sensorCrop = ShutterSpeedCalculator.defaultCropFactor

        defaults.set(focalLength, forKey: StorageKey.focalLength)
        defaults.set(isCropped, forKey: StorageKey.isCropped)
        defaults.set(sensorCrop, forKey: StorageKey.sensorCrop)

        syncUI()
        if wasCropped {
            if view.window != nil {
                tableView.reloadSections(IndexSet(integer: Section.sensorCrop.rawValue), with: .automatic)
            } else {
                tableView.reloadData()
            }
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    @objc private func handleSettingsReset() {
        refreshFromDefaultsIfNeeded()
    }

    private static func monospacedDigitFont(
        forTextStyle style: UIFont.TextStyle,
        weight: UIFont.Weight = .regular
    ) -> UIFont {
        let baseSize = UIFontDescriptor.preferredFontDescriptor(
            withTextStyle: style,
            compatibleWith: UITraitCollection(preferredContentSizeCategory: .large)
        ).pointSize
        let baseFont = UIFont.monospacedDigitSystemFont(ofSize: baseSize, weight: weight)
        return UIFontMetrics(forTextStyle: style).scaledFont(for: baseFont)
    }
}
