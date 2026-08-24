//
//  ColorValueSliderView.swift
//  LightChaser
//

import RxRelay
import RxSwift
import SnapKit
import UIKit

final class ColorValueSliderView: UIView {

    private let valueRelay = PublishRelay<Float>()
    private let valueTextFormatter: (Float) -> String

    var valueObservable: Observable<Float> { valueRelay.asObservable() }
    var value: Float { slider.value }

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
        label.textAlignment = .right
        label.adjustsFontSizeToFitWidth = true
        return label
    }()

    init(title: String, minimumValue: Float, maximumValue: Float, value: Float, tintColor: UIColor, valueTextFormatter: @escaping (Float) -> String) {
        self.valueTextFormatter = valueTextFormatter
        super.init(frame: .zero)
        titleLabel.text = title
        slider.minimumValue = minimumValue
        slider.maximumValue = maximumValue
        slider.tintColor = tintColor
        setupView()
        setupConstraints()
        updateValue(value)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func updateValue(_ value: Float) {
        slider.value = min(max(value, slider.minimumValue), slider.maximumValue)
        valueLabel.text = valueTextFormatter(slider.value)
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
}

extension ColorValueSliderView {

    @objc private func didChangeValue(_ sender: UISlider) {
        valueLabel.text = valueTextFormatter(sender.value)
        valueRelay.accept(sender.value)
    }
}
