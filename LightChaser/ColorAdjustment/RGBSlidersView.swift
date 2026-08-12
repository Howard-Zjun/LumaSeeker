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
    private let disposeBag = DisposeBag()

    var rgbValueObservable: Observable<RGBValue> { rgbValueRelay.asObservable() }

    private lazy var redSliderView = makeSliderView(title: "R", color: .systemRed)
    private lazy var greenSliderView = makeSliderView(title: "G", color: .systemGreen)
    private lazy var blueSliderView = makeSliderView(title: "B", color: .systemBlue)

    private lazy var stackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [redSliderView, greenSliderView, blueSliderView])
        stackView.axis = .vertical
        stackView.spacing = 24
        return stackView
    }()

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        setupView()
        setupConstraints()
        bindSliderValues()
        updateRGBValue(RGBValue(red: 128, green: 128, blue: 128))
    }
    
    private func setupView() {
        addSubview(stackView)
    }
    
    private func setupConstraints() {
        stackView.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(24)
            make.leading.trailing.equalToSuperview().inset(10)
        }
        stackView.arrangedSubviews.forEach { sliderView in
            sliderView.snp.makeConstraints { make in
                make.height.equalTo(24)
            }
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func updateRGBValue(_ value: RGBValue) {
        redSliderView.updateValue(Float(clamp(value.red)))
        greenSliderView.updateValue(Float(clamp(value.green)))
        blueSliderView.updateValue(Float(clamp(value.blue)))
        updateSliderGradients()
    }

    private func makeSliderView(title: String, color: UIColor) -> ColorValueSliderView {
        ColorValueSliderView(
            title: title,
            minimumValue: 0,
            maximumValue: 255,
            value: 128,
            tintColor: color,
            valueTextFormatter: { String(Int($0.rounded())) }
        )
    }

    private func bindSliderValues() {
        Observable.merge(redSliderView.valueObservable, greenSliderView.valueObservable, blueSliderView.valueObservable)
            .subscribe(onNext: { [weak self] _ in
                guard let self else { return }
                updateSliderGradients()
                rgbValueRelay.accept(currentRGBValue)
            })
            .disposed(by: disposeBag)
    }

    private var currentRGBValue: RGBValue {
        RGBValue(
            red: Int(redSliderView.value.rounded()),
            green: Int(greenSliderView.value.rounded()),
            blue: Int(blueSliderView.value.rounded())
        )
    }

    private func updateSliderGradients() {
        let value = currentRGBValue
        redSliderView.updateGradientColors([
            color(red: 0, green: value.green, blue: value.blue),
            color(red: 255, green: value.green, blue: value.blue)
        ])
        greenSliderView.updateGradientColors([
            color(red: value.red, green: 0, blue: value.blue),
            color(red: value.red, green: 255, blue: value.blue)
        ])
        blueSliderView.updateGradientColors([
            color(red: value.red, green: value.green, blue: 0),
            color(red: value.red, green: value.green, blue: 255)
        ])
    }

    private func color(red: Int, green: Int, blue: Int) -> UIColor {
        UIColor(
            red: CGFloat(clamp(red)) / 255,
            green: CGFloat(clamp(green)) / 255,
            blue: CGFloat(clamp(blue)) / 255,
            alpha: 1
        )
    }

    private func clamp(_ value: Int) -> Int {
        min(max(value, 0), 255)
    }
}
