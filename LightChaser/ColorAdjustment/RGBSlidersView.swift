//
//  RGBSlidersView.swift
//  LightChaser
//

import RxRelay
import RxSwift
import SnapKit
import UIKit

final class RGBSlidersView: UIView {

    struct RGBValue: Equatable {
        let red: Int
        let green: Int
        let blue: Int
    }

    private let rgbValueRelay = PublishRelay<RGBValue>()

    var rgbValueObservable: Observable<RGBValue> { rgbValueRelay.asObservable() }

    private lazy var redSlider = makeSlider(color: .systemRed)
    private lazy var greenSlider = makeSlider(color: .systemGreen)
    private lazy var blueSlider = makeSlider(color: .systemBlue)

    private lazy var redValueLabel = makeValueLabel()
    private lazy var greenValueLabel = makeValueLabel()
    private lazy var blueValueLabel = makeValueLabel()

    private lazy var stackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [
            makeSliderRow(title: "R", slider: redSlider, valueLabel: redValueLabel),
            makeSliderRow(title: "G", slider: greenSlider, valueLabel: greenValueLabel),
            makeSliderRow(title: "B", slider: blueSlider, valueLabel: blueValueLabel)
        ])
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
        updateRGBValue(RGBValue(red: 128, green: 128, blue: 128))
        [redSlider, greenSlider, blueSlider].forEach {
            $0.addTarget(self, action: #selector(didChangeSliderValue(_:)), for: .valueChanged)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func updateRGBValue(_ value: RGBValue) {
        redSlider.value = Float(clamp(value.red))
        greenSlider.value = Float(clamp(value.green))
        blueSlider.value = Float(clamp(value.blue))
        updateValueLabels()
    }

    private func makeSliderRow(title: String, slider: UISlider, valueLabel: UILabel) -> UIStackView {
        let label = UILabel()
        label.text = title
        label.font = .preferredFont(forTextStyle: .headline)
        label.textColor = .label
        label.textAlignment = .center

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

    private func makeSlider(color: UIColor) -> UISlider {
        let slider = UISlider()
        slider.minimumValue = 0
        slider.maximumValue = 255
        slider.tintColor = color
        return slider
    }

    private func makeValueLabel() -> UILabel {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textColor = .secondaryLabel
        label.textAlignment = .right
        return label
    }

    private func updateValueLabels() {
        redValueLabel.text = String(currentRGBValue.red)
        greenValueLabel.text = String(currentRGBValue.green)
        blueValueLabel.text = String(currentRGBValue.blue)
    }

    private var currentRGBValue: RGBValue {
        RGBValue(
            red: Int(redSlider.value.rounded()),
            green: Int(greenSlider.value.rounded()),
            blue: Int(blueSlider.value.rounded())
        )
    }

    private func clamp(_ value: Int) -> Int {
        min(max(value, 0), 255)
    }
}

extension RGBSlidersView {

    @objc private func didChangeSliderValue(_ sender: UISlider) {
        updateValueLabels()
        rgbValueRelay.accept(currentRGBValue)
    }
}
