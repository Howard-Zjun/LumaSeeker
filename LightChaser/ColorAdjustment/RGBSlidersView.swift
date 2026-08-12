//
//  RGBSlidersView.swift
//  LightChaser
//

import SnapKit
import UIKit

final class RGBSlidersView: UIView {

    private lazy var stackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [makeSliderRow(title: "R"), makeSliderRow(title: "G"), makeSliderRow(title: "B")])
        stackView.axis = .vertical
        stackView.spacing = 24
        return stackView
    }()

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        addSubview(stackView)
        stackView.snp.makeConstraints { make in
            make.centerY.equalToSuperview()
            make.leading.trailing.equalToSuperview().inset(28)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func makeSliderRow(title: String) -> UIStackView {
        let label = UILabel()
        label.text = title
        label.font = .preferredFont(forTextStyle: .headline)
        label.textColor = .label
        label.textAlignment = .center

        let slider = UISlider()
        slider.minimumValue = 0
        slider.maximumValue = 255
        slider.value = 128
        slider.tintColor = color(for: title)

        let valueLabel = UILabel()
        valueLabel.text = "128"
        valueLabel.font = .preferredFont(forTextStyle: .subheadline)
        valueLabel.textColor = .secondaryLabel
        valueLabel.textAlignment = .right

        let row = UIStackView(arrangedSubviews: [label, slider, valueLabel])
        row.axis = .horizontal
        row.spacing = 12
        row.alignment = .center
        label.snp.makeConstraints { make in
            make.width.equalTo(20)
        }
        valueLabel.snp.makeConstraints { make in
            make.width.equalTo(32)
        }
        return row
    }

    private func color(for title: String) -> UIColor {
        switch title {
        case "R": .systemRed
        case "G": .systemGreen
        default: .systemBlue
        }
    }
}
