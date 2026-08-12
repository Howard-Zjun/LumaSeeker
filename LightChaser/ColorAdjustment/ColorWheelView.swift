//
//  ColorWheelView.swift
//  LightChaser
//

import RxRelay
import RxSwift
import SnapKit
import UIKit
import MyBaseExtension

final class ColorWheelView: UIView {

    struct ColorWheelValue: Equatable {
        let hue: CGFloat
        let saturation: CGFloat
        let brightness: CGFloat
    }

    private let colorValueRelay = PublishRelay<ColorWheelValue>()
    var colorValueObservable: Observable<ColorWheelValue> { colorValueRelay.asObservable() }

    private lazy var imageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(named: "HSIBg"))
        imageView.contentMode = .scaleAspectFit
        imageView.isUserInteractionEnabled = true
        return imageView
    }()

    private lazy var brightnessMaskView: UIView = {
        let view = UIView()
        view.backgroundColor = .black
        view.isUserInteractionEnabled = false
        return view
    }()

    private lazy var indicatorView: UIView = {
        let view = UIView()
        view.backgroundColor = .clear
        view.layer.cornerRadius = 14
        view.layer.borderWidth = 3
        view.layer.borderColor = UIColor.white.cgColor
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOpacity = 0.25
        view.layer.shadowRadius = 2
        view.layer.shadowOffset = .zero
        return view
    }()

    private lazy var brightnessTitleLabel: UILabel = {
        let label = UILabel()
        label.text = "亮度"
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textColor = .secondaryLabel
        return label
    }()

    private lazy var brightnessSlider: UISlider = {
        let slider = UISlider()
        slider.minimumValue = 0
        slider.maximumValue = 1
        slider.value = 1
        slider.tintColor = .label
        slider.addTarget(self, action: #selector(didChangeBrightness(_:)), for: .valueChanged)
        return slider
    }()

    private var hue: CGFloat = 0
    private var saturation: CGFloat = 0
    private var brightness: CGFloat = 1

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        addSubview(imageView)
        imageView.addSubview(brightnessMaskView)
        addSubview(indicatorView)
        addSubview(brightnessTitleLabel)
        addSubview(brightnessSlider)
        imageView.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(24)
            make.leading.trailing.equalToSuperview().inset(24)
            make.height.equalTo(imageView.snp.width)
        }
        brightnessMaskView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        indicatorView.snp.makeConstraints { make in
            make.size.equalTo(28)
        }
        brightnessTitleLabel.snp.makeConstraints { make in
            make.top.equalTo(imageView.snp.bottom).offset(20)
            make.leading.equalTo(imageView)
            make.bottom.lessThanOrEqualToSuperview().inset(24)
        }
        brightnessSlider.snp.makeConstraints { make in
            make.centerY.equalTo(brightnessTitleLabel)
            make.leading.equalTo(brightnessTitleLabel.snp.trailing).offset(12)
            make.trailing.equalTo(imageView)
        }
        setupGestures()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func updateColorWheelValue(_ value: ColorWheelValue) {
        hue = min(max(value.hue, 0), 1)
        saturation = min(max(value.saturation, 0), 1)
        brightness = min(max(value.brightness, 0), 1)
        brightnessSlider.value = Float(brightness)
        updateIndicatorPosition()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        brightnessMaskView.layer.cornerRadius = imageView.mHeight * 0.5
        updateIndicatorPosition()
    }

    private func setupGestures() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(didTapColorWheel(_:)))
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(didPanColorWheel(_:)))
        addGestureRecognizer(tapGesture)
        addGestureRecognizer(panGesture)
    }

    private func makeImageMaskLayer() -> CALayer? {
        guard let image = UIImage(named: "HSIBg")?.cgImage else { return nil }

        let maskLayer = CALayer()
        maskLayer.contents = image
        maskLayer.contentsGravity = .resize
        return maskLayer
    }

    private func updateColor(at location: CGPoint) {
        let wheelFrame = imageView.frame
        guard wheelFrame.width > 0 else { return }

        let center = CGPoint(x: wheelFrame.midX, y: wheelFrame.midY)
        let radius = wheelFrame.width / 2
        let deltaX = location.x - center.x
        let deltaY = location.y - center.y
        let distance = hypot(deltaX, deltaY)
        let boundedDistance = min(distance, radius)
        let angle = atan2(-deltaY, deltaX)

        hue = angle < 0 ? angle / (2 * .pi) + 1 : angle / (2 * .pi)
        saturation = boundedDistance / radius
        updateIndicatorPosition()
        colorValueRelay.accept(currentValue)
    }

    private func updateIndicatorPosition() {
        let wheelFrame = imageView.frame
        guard wheelFrame.width > 0 else { return }

        let radius = wheelFrame.width / 2 * saturation
        let center = CGPoint(x: wheelFrame.midX, y: wheelFrame.midY)
        let position = CGPoint(
            x: center.x + radius * cos(hue * 2 * .pi),
            y: center.y - radius * sin(hue * 2 * .pi)
        )
        indicatorView.center = position
        indicatorView.backgroundColor = UIColor(hue: hue, saturation: saturation, brightness: brightness, alpha: 1)
        brightnessMaskView.alpha = 1 - brightness
    }

    private var currentValue: ColorWheelValue {
        ColorWheelValue(hue: hue, saturation: saturation, brightness: brightness)
    }
}

extension ColorWheelView {

    @objc private func didTapColorWheel(_ gesture: UITapGestureRecognizer) {
        updateColor(at: gesture.location(in: self))
    }

    @objc private func didPanColorWheel(_ gesture: UIPanGestureRecognizer) {
        updateColor(at: gesture.location(in: self))
        if gesture.state == .ended {
            colorValueRelay.accept(currentValue)
        }
    }

    @objc private func didChangeBrightness(_ sender: UISlider) {
        brightness = CGFloat(sender.value)
        updateIndicatorPosition()
        colorValueRelay.accept(currentValue)
    }
}
