//
//  ColorValueSliderView.swift
//  LightChaser
//

import RxRelay
import RxSwift
import SnapKit
import UIKit

struct ColorValueInputRequest {
    let title: String
    let initialValue: Int
    let minimumValue: Int
    let maximumValue: Int
    let onConfirm: (Int) -> Void
}

final class ColorValueSliderView: UIView {

    private let valueTextFormatter: (Int) -> String
    private let valueStep: Int?

    private let valueRelay = PublishRelay<Int>()
    var valueObservable: Observable<Int> { valueRelay.asObservable() }

    private let inputRequestRelay = PublishRelay<ColorValueInputRequest>()
    var inputRequestObservable: Observable<ColorValueInputRequest> { inputRequestRelay.asObservable() }

    var value: Int { Int(slider.value) }

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.textColor = .label
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        return label
    }()

    private lazy var slider: UISlider = {
        let slider = UISlider()
        slider.minimumTrackTintColor = .clear
        slider.maximumTrackTintColor = .clear
        slider.addTarget(self, action: #selector(didChangeValue(_:)), for: .valueChanged)
        return slider
    }()

    private lazy var gradientLayer: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.startPoint = CGPoint(x: 0, y: 0.5)
        layer.endPoint = CGPoint(x: 1, y: 0.5)
        layer.cornerRadius = 2
        layer.isHidden = true
        return layer
    }()

    private lazy var valueLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textColor = .detailTextColor
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.isUserInteractionEnabled = true
        label.backgroundColor = .systemBackground
        label.layer.cornerRadius = 4
        label.clipsToBounds = true
        return label
    }()

    init(
        title: String,
        minimumValue: Int,
        maximumValue: Int,
        value: Int,
        tintColor: UIColor,
        valueStep: Int? = nil,
        valueTextFormatter: @escaping (Int) -> String
    ) {
        self.valueTextFormatter = valueTextFormatter
        self.valueStep = valueStep
        super.init(frame: .zero)
        titleLabel.text = title
        slider.minimumValue = Float(minimumValue)
        slider.maximumValue = Float(maximumValue)
        slider.tintColor = tintColor
        setupView()
        setupConstraints()
        updateValue(value)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func updateValue(_ value: Int) {
        applyValue(value, emitsEvent: false)
    }

    func updateGradientColors(_ colors: [UIColor]) {
        gradientLayer.colors = colors.map(\.cgColor)
        gradientLayer.isHidden = colors.count < 2
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let trackRect = slider.trackRect(forBounds: slider.bounds)
        gradientLayer.frame = slider.convert(trackRect, to: self)
        gradientLayer.cornerRadius = gradientLayer.bounds.height / 2
    }

    private func setupView() {
        addSubview(titleLabel)
        layer.addSublayer(gradientLayer)
        addSubview(slider)
        addSubview(valueLabel)
        valueLabel.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(didTapValueLabel)))
    }

    private func setupConstraints() {
        titleLabel.snp.makeConstraints { make in
            make.leading.equalToSuperview()
            make.centerY.equalToSuperview()
            make.width.equalTo(36)
        }
        slider.snp.makeConstraints { make in
            make.leading.equalTo(titleLabel.snp.trailing).offset(12)
            make.centerY.equalToSuperview()
        }
        valueLabel.snp.makeConstraints { make in
            make.leading.equalTo(slider.snp.trailing).offset(12)
            make.trailing.equalToSuperview()
            make.centerY.equalToSuperview()
            make.width.equalTo(36)
        }
    }

    private func normalizedValue(_ value: Int) -> Int {
        let minimumValue = Int(slider.minimumValue)
        let maximumValue = Int(slider.maximumValue)
        let clampedValue = min(max(value, minimumValue), maximumValue)
        guard let valueStep, valueStep > 0 else { return clampedValue }
        return ((clampedValue - minimumValue) / valueStep) * valueStep + minimumValue
    }

    private func applyValue(_ value: Int, emitsEvent: Bool) {
        let normalizedValue = normalizedValue(value)
        slider.value = Float(normalizedValue)
        valueLabel.text = valueTextFormatter(normalizedValue)

        if emitsEvent {
            valueRelay.accept(normalizedValue)
        }
    }

    private func requestValueInput() {
        let request = ColorValueInputRequest(
            title: titleLabel.text ?? NSLocalizedString(
                "colorAdjustment.valueInput.defaultTitle",
                comment: "Default manual value input title"
            ),
            initialValue: value,
            minimumValue: Int(slider.minimumValue),
            maximumValue: Int(slider.maximumValue)
        ) { [weak self] value in
            self?.applyValue(value, emitsEvent: true)
        }
        inputRequestRelay.accept(request)
    }
}

extension ColorValueSliderView {

    @objc private func didChangeValue(_ sender: UISlider) {
        applyValue(Int(sender.value), emitsEvent: true)
    }

    @objc private func didTapValueLabel() {
        requestValueInput()
    }
}
