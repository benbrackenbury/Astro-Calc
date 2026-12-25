//
//  HelpViewController.swift
//  AstroCalc
//
//  Created by Ben Brackenbury on 14/04/2023.
//  Copyright © 2023 Ben Brackenbury. All rights reserved.
//

import UIKit

final class HelpViewController: UIViewController {
    private let contentViews: [UIView]
    private let spacing: CGFloat
    private let onContentSizeCategoryChange: (() -> Void)?

    init(
        spacing: CGFloat = 32,
        contentViews: [UIView],
        onContentSizeCategoryChange: (() -> Void)? = nil
    ) {
        self.spacing = spacing
        self.contentViews = contentViews
        self.onContentSizeCategoryChange = onContentSizeCategoryChange
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .systemBackground
        title = "How this works"
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .done,
            target: self,
            action: #selector(dismissSelf)
        )

        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        let stackView = UIStackView(arrangedSubviews: contentViews)
        stackView.axis = .vertical
        stackView.alignment = .fill
        stackView.spacing = spacing
        stackView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stackView)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            stackView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            stackView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 16),
            stackView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -16),
            stackView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -16),
            stackView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -32),
        ])

        if onContentSizeCategoryChange != nil {
            registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: HelpViewController, _) in
                self.onContentSizeCategoryChange?()
            }
        }
    }

    @objc private func dismissSelf() {
        dismiss(animated: true)
    }

    static func shutterSpeedHelp() -> HelpViewController {
        let introLabel = makeBodyLabel(
            text: "When taking pictures of the night sky, a maximum shutter speed exists, influenced by focal length and sensor crop factor."
        )

        let ruleLabel = makeBodyLabel(text: nil)
        let formulaPrefixLabel = makeBodyLabel(text: "Max shutter speed =")
        let formulaLabel = makeBodyLabel(text: "500 / (crop * focal length)")

        let applyDynamicFonts = {
            let bodyFont = UIFont.preferredFont(forTextStyle: .body)
            let boldDescriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .body)
                .withSymbolicTraits(.traitBold)
            let boldFont = boldDescriptor.map { UIFont(descriptor: $0, size: 0) } ?? bodyFont
            let ruleText = NSMutableAttributedString(
                string: "To calculate this we use the ",
                attributes: [.font: bodyFont]
            )
            ruleText.append(NSAttributedString(string: "500 Rule", attributes: [.font: boldFont]))
            ruleText.append(NSAttributedString(string: ":", attributes: [.font: bodyFont]))
            ruleLabel.attributedText = ruleText

            if let italicDescriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .body)
                .withSymbolicTraits(.traitItalic) {
                formulaLabel.font = UIFont(descriptor: italicDescriptor, size: 0)
            } else {
                formulaLabel.font = bodyFont
            }
        }
        applyDynamicFonts()

        let formulaStack = UIStackView(arrangedSubviews: [formulaPrefixLabel, formulaLabel])
        formulaStack.axis = .vertical
        formulaStack.alignment = .leading
        formulaStack.spacing = 5

        return HelpViewController(
            contentViews: [introLabel, ruleLabel, formulaStack],
            onContentSizeCategoryChange: applyDynamicFonts
        )
    }

    private static func makeBodyLabel(text: String?) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: .body)
        label.textColor = .label
        label.numberOfLines = 0
        label.adjustsFontForContentSizeCategory = true
        return label
    }
}
