//
//  ColorBoxView.swift
//  LightChaser
//

import RxRelay
import RxSwift
import SnapKit
import UIKit

final class ColorBoxView: UIView {

    struct ColorBoxValue: Equatable {
        let hue: CGFloat
        let saturation: CGFloat
        let brightness: CGFloat
    }

    enum Layout {
        static let horizontalMargin: CGFloat = 15
        static let verticalMargin: CGFloat = 15
        static let hueTouchContainerTopMargin: CGFloat = 16
        static let hueTouchContainerHeight: CGFloat = 20
    }
    
    private let colorValueRelay = PublishRelay<ColorBoxValue>()

    var colorValueObservable: Observable<ColorBoxValue> { colorValueRelay.asObservable() }

    private lazy var saturationBrightnessView: UIView = {
        let view = UIView()
        view.layer.cornerRadius = 4
        view.clipsToBounds = true
        return view
    }()

    private lazy var saturationGradientLayer: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.colors = [UIColor.white.cgColor, UIColor.white.withAlphaComponent(0).cgColor]
        layer.startPoint = CGPoint(x: 0, y: 0.5)
        layer.endPoint = CGPoint(x: 1, y: 0.5)
        return layer
    }()

    private lazy var brightnessGradientLayer: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.colors = [UIColor.black.withAlphaComponent(0).cgColor, UIColor.black.cgColor]
        layer.startPoint = CGPoint(x: 0.5, y: 0)
        layer.endPoint = CGPoint(x: 0.5, y: 1)
        return layer
    }()

    private lazy var colorIndicatorView = makeIndicatorView(size: 32)

    private lazy var hueSliderView: UIView = {
        let view = UIView()
        view.layer.cornerRadius = 4
        view.clipsToBounds = true
        view.isUserInteractionEnabled = false
        return view
    }()

    private lazy var hueTouchContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .clear
        return view
    }()

    private lazy var hueGradientLayer: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.colors = [
            UIColor.red.cgColor,
            UIColor.yellow.cgColor,
            UIColor.green.cgColor,
            UIColor.cyan.cgColor,
            UIColor.blue.cgColor,
            UIColor.magenta.cgColor,
            UIColor.red.cgColor
        ]
        layer.startPoint = CGPoint(x: 0, y: 0.5)
        layer.endPoint = CGPoint(x: 1, y: 0.5)
        return layer
    }()

    private lazy var hueIndicatorView = makeIndicatorView(size: 28)

    private var hue: CGFloat = 0.2
    private var saturation: CGFloat = 1
    private var brightness: CGFloat = 1

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        setupView()
        setupConstraints()
        setupGestures()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func updateColorBoxValue(_ value: ColorBoxValue) {
        hue = value.hue.clamp0_1
        saturation = value.saturation.clamp0_1
        brightness = value.brightness.clamp0_1
        updateAppearance()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        saturationGradientLayer.frame = saturationBrightnessView.bounds
        brightnessGradientLayer.frame = saturationBrightnessView.bounds
        hueGradientLayer.frame = hueSliderView.bounds
        updateAppearance()
    }

    private func setupView() {
        addSubview(saturationBrightnessView)
        addSubview(colorIndicatorView)
        addSubview(hueTouchContainerView)
        addSubview(hueSliderView)
        addSubview(hueIndicatorView)
        saturationBrightnessView.layer.addSublayer(saturationGradientLayer)
        saturationBrightnessView.layer.addSublayer(brightnessGradientLayer)
        hueSliderView.layer.addSublayer(hueGradientLayer)
    }

    private func setupConstraints() {
        saturationBrightnessView.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(Layout.verticalMargin)
            make.leading.trailing.equalToSuperview().inset(Layout.horizontalMargin)
            make.height.equalTo(saturationBrightnessView.snp.width)
        }
        hueTouchContainerView.snp.makeConstraints { make in
            make.top.equalTo(saturationBrightnessView.snp.bottom).offset(Layout.hueTouchContainerTopMargin)
            make.leading.trailing.equalTo(saturationBrightnessView)
            make.height.equalTo(Layout.hueTouchContainerHeight)
            make.bottom.lessThanOrEqualToSuperview().inset(Layout.verticalMargin)
        }
        hueSliderView.snp.makeConstraints { make in
            make.centerY.equalTo(hueTouchContainerView)
            make.leading.trailing.equalTo(hueTouchContainerView)
            make.height.equalTo(10)
        }
        colorIndicatorView.snp.makeConstraints { make in
            make.size.equalTo(32)
        }
        hueIndicatorView.snp.makeConstraints { make in
            make.size.equalTo(28)
        }
    }

    private func setupGestures() {
        let colorTapGesture = UITapGestureRecognizer(target: self, action: #selector(didTapColorArea(_:)))
        let colorPanGesture = UIPanGestureRecognizer(target: self, action: #selector(didPanColorArea(_:)))
        saturationBrightnessView.addGestureRecognizer(colorTapGesture)
        saturationBrightnessView.addGestureRecognizer(colorPanGesture)

        let hueTapGesture = UITapGestureRecognizer(target: self, action: #selector(didTapHueSlider(_:)))
        let huePanGesture = UIPanGestureRecognizer(target: self, action: #selector(didPanHueSlider(_:)))
        hueTouchContainerView.addGestureRecognizer(hueTapGesture)
        hueTouchContainerView.addGestureRecognizer(huePanGesture)
    }

    private func updateColorArea(at location: CGPoint) {
        let bounds = saturationBrightnessView.bounds
        guard bounds.width > 0, bounds.height > 0 else { return }

        saturation = (location.x / bounds.width).clamp0_1
        brightness = (1 - location.y / bounds.height).clamp0_1
        updateAppearance()
        colorValueRelay.accept(currentValue)
    }

    private func updateHue(at location: CGPoint) {
        let width = hueTouchContainerView.bounds.width
        guard width > 0 else { return }

        hue = (location.x / width).clamp0_1
        updateAppearance()
        colorValueRelay.accept(currentValue)
    }

    private func updateAppearance() {
        saturationBrightnessView.backgroundColor = UIColor(hue: hue, saturation: 1, brightness: 1, alpha: 1)
        let colorFrame = saturationBrightnessView.frame
        colorIndicatorView.center = CGPoint(
            x: colorFrame.minX + saturation * colorFrame.width,
            y: colorFrame.minY + (1 - brightness) * colorFrame.height
        )
        colorIndicatorView.backgroundColor = UIColor(hue: hue, saturation: saturation, brightness: brightness, alpha: 1)

        let hueFrame = hueSliderView.frame
        hueIndicatorView.center = CGPoint(x: hueFrame.minX + hue * hueFrame.width, y: hueFrame.midY)
        hueIndicatorView.backgroundColor = UIColor(hue: hue, saturation: 1, brightness: 1, alpha: 1)
    }

    private func makeIndicatorView(size: CGFloat) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.layer.cornerRadius = size / 2
        view.layer.borderWidth = 2
        view.layer.borderColor = UIColor.white.cgColor
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOpacity = 0.25
        view.layer.shadowRadius = 2
        view.layer.shadowOffset = .zero
        return view
    }

    private var currentValue: ColorBoxValue {
        ColorBoxValue(hue: hue, saturation: saturation, brightness: brightness)
    }

}

extension ColorBoxView {

    @objc private func didTapColorArea(_ gesture: UITapGestureRecognizer) {
        updateColorArea(at: gesture.location(in: saturationBrightnessView))
    }

    @objc private func didPanColorArea(_ gesture: UIPanGestureRecognizer) {
        updateColorArea(at: gesture.location(in: saturationBrightnessView))
        if gesture.state == .ended {
            colorValueRelay.accept(currentValue)
        }
    }

    @objc private func didTapHueSlider(_ gesture: UITapGestureRecognizer) {
        updateHue(at: gesture.location(in: hueTouchContainerView))
    }

    @objc private func didPanHueSlider(_ gesture: UIPanGestureRecognizer) {
        updateHue(at: gesture.location(in: hueTouchContainerView))
        if gesture.state == .ended {
            colorValueRelay.accept(currentValue)
        }
    }
}
