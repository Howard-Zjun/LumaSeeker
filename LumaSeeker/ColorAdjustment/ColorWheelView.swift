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

    enum Layout {
        static let horizontalMargin: CGFloat = 15
        static let verticalMargin: CGFloat = 15
        static let brightnessSliderTopMargin: CGFloat = 20
        static let brightnessSliderHeight: CGFloat = 24
    }

    private let colorValueRelay = PublishRelay<ColorValue>()
    var colorValueObservable: Observable<ColorValue> { colorValueRelay.asObservable() }
    var inputRequestObservable: Observable<ColorValueInputRequest> { brightnessSliderView.inputRequestObservable }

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

    private lazy var brightnessSliderView = ColorValueSliderView(
        title: NSLocalizedString("colorAdjustment.brightness", comment: "Brightness slider title"),
        minimumValue: 0,
        maximumValue: 100,
        value: 100,
        tintColor: .label,
        valueTextFormatter: { "\($0)%" }
    )

    private let disposeBag = DisposeBag()

    private var hue = 0
    private var saturation = 0
    private var brightness = 100

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        setupView()
        setupConstraints()
        setupGestures()
        bindBrightnessSlider()
    }
    
    private func setupView() {
        addSubview(imageView)
        imageView.addSubview(brightnessMaskView)
        addSubview(indicatorView)
        addSubview(brightnessSliderView)
    }
    
    private func setupConstraints() {
        imageView.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(Layout.verticalMargin)
            make.leading.trailing.equalToSuperview().inset(Layout.horizontalMargin)
            make.height.equalTo(imageView.snp.width)
        }
        brightnessMaskView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        indicatorView.snp.makeConstraints { make in
            make.size.equalTo(28)
        }
        brightnessSliderView.snp.makeConstraints { make in
            make.top.equalTo(imageView.snp.bottom).offset(Layout.brightnessSliderTopMargin)
            make.leading.equalTo(imageView)
            make.trailing.equalTo(imageView)
            make.height.equalTo(Layout.brightnessSliderHeight)
            make.bottom.lessThanOrEqualToSuperview().inset(Layout.verticalMargin)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func updateColorWheelValue(_ value: ColorValue) {
        hue = value.hue.clamp0_360
        saturation = value.saturation.clamp0_100
        brightness = value.brightness.clamp0_100
        brightnessSliderView.updateValue(brightness)
        brightnessSliderView.updateGradientColors([.black, .init(hue: normalizedHue, saturation: normalizedSaturation, brightness: 1, alpha: 1)])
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

    private func bindBrightnessSlider() {
        brightnessSliderView.valueObservable
            .subscribe(onNext: { [weak self] value in
                guard let self else { return }
                brightness = value
                updateIndicatorPosition()
                colorValueRelay.accept(currentValue)
            })
            .disposed(by: disposeBag)
    }

    private func makeImageMaskLayer() -> CALayer? {
        guard let image = UIImage(named: "HSIBg")?.cgImage else { return nil }

        let maskLayer = CALayer()
        maskLayer.contents = image
        maskLayer.contentsGravity = .resize
        return maskLayer
    }

    private func updateIndicatorPosition() {
        brightnessMaskView.alpha = 1 - normalizedBrightness
        guard brightness > 0 else { return }

        let wheelFrame = imageView.frame
        guard wheelFrame.width > 0 else { return }

        let radius = wheelFrame.width / 2 * normalizedSaturation
        let center = CGPoint(x: wheelFrame.midX, y: wheelFrame.midY)
        let position = CGPoint(
            x: center.x + radius * cos(normalizedHue * 2 * .pi),
            y: center.y - radius * sin(normalizedHue * 2 * .pi)
        )
        indicatorView.center = position
        indicatorView.backgroundColor = UIColor(
            hue: normalizedHue,
            saturation: normalizedSaturation,
            brightness: normalizedBrightness,
            alpha: 1
        )
    }

    private var currentValue: HSBColorValue {
        HSBColorValue(
            hue: hue,
            saturation: saturation,
            brightness: brightness
        )
    }

    private var normalizedHue: CGFloat { CGFloat(hue) / 360 }
    private var normalizedSaturation: CGFloat { CGFloat(saturation) / 100 }
    private var normalizedBrightness: CGFloat { CGFloat(brightness) / 100 }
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

        let normalizedHue = angle < 0 ? angle / (2 * .pi) + 1 : angle / (2 * .pi)
        hue = Int(normalizedHue * 360).clamp0_360
        saturation = Int(boundedDistance / radius * 100).clamp0_100
        updateIndicatorPosition()
        colorValueRelay.accept(currentValue)
    }

}
