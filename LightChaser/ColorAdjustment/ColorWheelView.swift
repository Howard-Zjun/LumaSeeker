//
//  ColorWheelView.swift
//  LightChaser
//

import RxRelay
import RxSwift
import SnapKit
import UIKit

final class ColorWheelView: UIView {

    struct ColorWheelValue: Equatable {
        let hue: CGFloat
        let saturation: CGFloat
    }

    private let colorValueRelay = PublishRelay<ColorWheelValue>()
    var colorValueObservable: Observable<ColorWheelValue> { colorValueRelay.asObservable() }

    private lazy var imageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(named: "HSIBg"))
        imageView.contentMode = .scaleAspectFit
        imageView.isUserInteractionEnabled = true
        return imageView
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

    private var hue: CGFloat = 0
    private var saturation: CGFloat = 0

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        addSubview(imageView)
        addSubview(indicatorView)
        imageView.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.leading.trailing.equalToSuperview().inset(24)
            make.height.equalTo(imageView.snp.width)
        }
        indicatorView.snp.makeConstraints { make in
            make.size.equalTo(28)
        }
        setupGestures()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func updateColorWheelValue(_ value: ColorWheelValue) {
        hue = min(max(value.hue, 0), 1)
        saturation = min(max(value.saturation, 0), 1)
        updateIndicatorPosition()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateIndicatorPosition()
    }

    private func setupGestures() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(didTapColorWheel(_:)))
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(didPanColorWheel(_:)))
        addGestureRecognizer(tapGesture)
        addGestureRecognizer(panGesture)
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
        colorValueRelay.accept(ColorWheelValue(hue: hue, saturation: saturation))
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
        indicatorView.backgroundColor = UIColor(hue: hue, saturation: saturation, brightness: 1, alpha: 1)
    }
}

extension ColorWheelView {

    @objc private func didTapColorWheel(_ gesture: UITapGestureRecognizer) {
        updateColor(at: gesture.location(in: self))
    }

    @objc private func didPanColorWheel(_ gesture: UIPanGestureRecognizer) {
        updateColor(at: gesture.location(in: self))
        if gesture.state == .ended {
            colorValueRelay.accept(ColorWheelValue(hue: hue, saturation: saturation))
        }
    }
}
