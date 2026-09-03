//
//  RGBSlidersView.swift
//  LightChaser
//

import RxRelay
import RxSwift
import SnapKit
import UIKit
import MyBaseExtension

final class RGBSlidersView: UIView {

    private let disposeBag = DisposeBag()

    private let rgbValueRelay = PublishRelay<ColorValue>()
    var rgbValueObservable: Observable<ColorValue> { rgbValueRelay.asObservable() }
    var inputRequestObservable: Observable<ColorValueInputRequest> {
        Observable.merge(
            redSliderView.inputRequestObservable,
            greenSliderView.inputRequestObservable,
            blueSliderView.inputRequestObservable
        )
    }

    private lazy var redSliderView = makeSliderView(title: "R", color: .systemRed)
    private lazy var greenSliderView = makeSliderView(title: "G", color: .systemGreen)
    private lazy var blueSliderView = makeSliderView(title: "B", color: .systemBlue)
    private lazy var stackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [redSliderView, greenSliderView, blueSliderView])
        stackView.axis = .vertical
        stackView.distribution = .equalSpacing
        return stackView
    }()

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        setupView()
        setupConstraints()
        bindSliderValues()
        updateRGBValue(RGBColorValue(red: 255, green: 255, blue: 255))
    }
    
    private func setupView() {
        addSubview(stackView)
    }
    
    private func setupConstraints() {
        stackView.snp.makeConstraints { make in
            make.top.bottom.equalToSuperview().inset(24)
            make.leading.trailing.equalToSuperview().inset(10)
        }
        stackView.arrangedSubviews.forEach { sliderView in
            sliderView.snp.makeConstraints { make in
                make.height.equalTo(24)
            }
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func updateRGBValue(_ value: ColorValue) {
        redSliderView.updateValue(value.red)
        greenSliderView.updateValue(value.green)
        blueSliderView.updateValue(value.blue)
        updateSliderGradients()
    }

    private func makeSliderView(title: String, color: UIColor) -> ColorValueSliderView {
        ColorValueSliderView(
            title: title,
            minimumValue: 0,
            maximumValue: 255,
            value: 255,
            tintColor: color,
            valueStep: 1,
            valueTextFormatter: { String($0) }
        )
    }

    private func bindSliderValues() {
        Observable.merge(
            redSliderView.valueObservable,
            greenSliderView.valueObservable,
            blueSliderView.valueObservable
        )
            .subscribe(onNext: { [weak self] _ in
                guard let self else { return }
                updateSliderGradients()
                rgbValueRelay.accept(currentRGBValue)
            })
            .disposed(by: disposeBag)
    }

    private var currentRGBValue: RGBColorValue {
        RGBColorValue(
            red: redSliderView.value,
            green: greenSliderView.value,
            blue: blueSliderView.value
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
            red: CGFloat(red.clamp0_255) / 255,
            green: CGFloat(green.clamp0_255) / 255,
            blue: CGFloat(blue.clamp0_255) / 255,
            alpha: 1
        )
    }

}
