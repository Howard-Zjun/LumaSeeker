//
//  ColorAdjustmentView.swift
//  LightChaser
//

import RxSwift
import SnapKit
import UIKit

final class ColorAdjustmentView: UIView {

    private lazy var currentColorTitleLabel = makeLabel(text: "颜色效果", font: .preferredFont(forTextStyle: .title2))

    private lazy var colorPreviewView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemGray
        view.layer.cornerRadius = 12
        return view
    }()

    private lazy var colorRGBLabel = makeColorValueLabel()
    private lazy var colorHEXLabel = makeColorValueLabel()

    private lazy var colorInfoStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [colorRGBLabel, colorHEXLabel])
        stackView.axis = .vertical
        stackView.spacing = 4
        stackView.alignment = .leading
        return stackView
    }()

    private lazy var modeContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .secondarySystemBackground
        view.layer.cornerRadius = 16
        return view
    }()

    private lazy var modeStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: AdjustmentMode.allCases.map(makeModeButton))
        stackView.axis = .vertical
        stackView.spacing = 8
        stackView.distribution = .fillEqually
        return stackView
    }()

    private lazy var contentContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .secondarySystemBackground
        view.layer.cornerRadius = 16
        view.clipsToBounds = true
        return view
    }()

    private lazy var colorWheelView = ColorWheelView()
    private lazy var colorBoxView = ColorBoxView()
    private lazy var rgbSlidersView = RGBSlidersView()

    private let disposeBag = DisposeBag()

    private var modeButtons: [AdjustmentMode: UIButton] = [:]
    private var selectedMode: AdjustmentMode = .wheel {
        didSet { renderSelectedMode() }
    }

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        setupView()
        setupConstraints()
        bindControlValues()
        updateColorValue(ColorValue(red: 128, green: 128, blue: 128))
        renderSelectedMode()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func setupView() {
        backgroundColor = .mainBackground
        addSubview(currentColorTitleLabel)
        addSubview(colorPreviewView)
        addSubview(colorInfoStackView)
        addSubview(modeContainerView)
        addSubview(contentContainerView)
        modeContainerView.addSubview(modeStackView)
        contentContainerView.addSubview(colorWheelView)
        contentContainerView.addSubview(colorBoxView)
        contentContainerView.addSubview(rgbSlidersView)
    }

    private func setupConstraints() {
        currentColorTitleLabel.snp.makeConstraints { make in
            make.top.equalTo(safeAreaLayoutGuide).offset(24)
            make.leading.equalToSuperview().inset(24)
        }
        colorPreviewView.snp.makeConstraints { make in
            make.top.equalTo(currentColorTitleLabel.snp.bottom).offset(12)
            make.leading.equalTo(currentColorTitleLabel)
            make.width.equalTo(128)
            make.height.equalTo(52)
        }
        colorInfoStackView.snp.makeConstraints { make in
            make.centerY.equalTo(colorPreviewView)
            make.leading.equalTo(colorPreviewView.snp.trailing).offset(12)
            make.trailing.lessThanOrEqualToSuperview().inset(24)
        }
        modeContainerView.snp.makeConstraints { make in
            make.top.equalTo(colorPreviewView.snp.bottom).offset(24)
            make.leading.equalToSuperview().inset(24)
            make.width.equalTo(72)
            make.height.equalTo(156)
        }
        modeStackView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(10)
        }
        contentContainerView.snp.makeConstraints { make in
            make.top.equalTo(modeContainerView)
            make.bottom.equalTo(safeAreaLayoutGuide).inset(24)
            make.leading.equalTo(modeContainerView.snp.trailing).offset(16)
            make.trailing.equalToSuperview().inset(24)
        }
        [colorWheelView, colorBoxView, rgbSlidersView].forEach { controlView in
            controlView.snp.makeConstraints { make in
                make.edges.equalToSuperview()
            }
        }
    }

    private func makeModeButton(mode: AdjustmentMode) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(mode.title, for: .normal)
        button.titleLabel?.font = .preferredFont(forTextStyle: .headline)
        button.layer.cornerRadius = 10
        button.addTarget(self, action: #selector(didTapModeButton(_:)), for: .touchUpInside)
        button.accessibilityIdentifier = mode.title
        modeButtons[mode] = button
        return button
    }

    private func makeLabel(text: String, font: UIFont) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = font
        label.textColor = .titleTextColor
        return label
    }

    private func makeColorValueLabel() -> UILabel {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textColor = .detailTextColor
        return label
    }

    private func bindControlValues() {
        colorWheelView.colorValueObservable
            .subscribe(onNext: { [weak self] value in
                guard let self else { return }
                self.updateColorValue(ColorValue(
                    hue: value.hue,
                    saturation: value.saturation,
                    brightness: value.brightness
                ))
            })
            .disposed(by: disposeBag)

        colorBoxView.colorValueObservable
            .subscribe(onNext: { [weak self] value in
                self?.updateColorValue(ColorValue(
                    hue: value.hue,
                    saturation: value.saturation,
                    brightness: value.brightness
                ))
            })
            .disposed(by: disposeBag)

        rgbSlidersView.rgbValueObservable
            .subscribe(onNext: { [weak self] value in
                guard let self else { return }
                updateColorValue(ColorValue(rgbValue: value))
            })
            .disposed(by: disposeBag)
    }

    private func updateColorValue(_ value: ColorValue) {
        currentColorValue = value
        colorPreviewView.backgroundColor = value.color
        colorRGBLabel.text = value.rgbText
        colorHEXLabel.text = value.hexText
        colorWheelView.updateColorWheelValue(value.colorWheelValue)
        colorBoxView.updateColorBoxValue(value.colorBoxValue)
        rgbSlidersView.updateRGBValue(value.rgbValue0_255)
    }

    private func renderSelectedMode() {
        colorWheelView.isHidden = selectedMode != .wheel
        colorBoxView.isHidden = selectedMode != .box
        rgbSlidersView.isHidden = selectedMode != .rgb
        modeButtons.forEach { mode, button in
            button.backgroundColor = mode == selectedMode ? .systemBackground : .clear
            button.setTitleColor(mode == selectedMode ? .label : .secondaryLabel, for: .normal)
        }
    }

    private var currentColorValue = ColorValue(red: 128, green: 128, blue: 128)
}

extension ColorAdjustmentView {

    @objc private func didTapModeButton(_ sender: UIButton) {
        guard let mode = AdjustmentMode.allCases.first(where: { $0.title == sender.accessibilityIdentifier }) else { return }
        selectedMode = mode
    }
}

extension ColorAdjustmentView {

    struct ColorValue {
        let hue: CGFloat
        let saturation: CGFloat
        let brightness: CGFloat

        var color: UIColor {
            UIColor(hue: hue, saturation: saturation, brightness: brightness, alpha: 1)
        }

        var colorWheelValue: ColorWheelView.ColorWheelValue {
            return ColorWheelView.ColorWheelValue(
                hue: hue,
                saturation: saturation,
                brightness: brightness
            )
        }

        var colorBoxValue: ColorBoxView.ColorBoxValue {
            return ColorBoxView.ColorBoxValue(
                hue: hue,
                saturation: saturation,
                brightness: brightness
            )
        }

        var rgbValue0_1: (red: CGFloat, green: CGFloat, blue: CGFloat, brightness: CGFloat)  {
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            var alpha: CGFloat = 0
            color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            return (red, green, blue, brightness)
        }
        
        var rgbValue0_255: RGBSlidersView.RGBValue {
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            var alpha: CGFloat = 0
            color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            return RGBSlidersView.RGBValue(
                red: Int((red * 255).rounded()),
                green: Int((green * 255).rounded()),
                blue: Int((blue * 255).rounded()),
                brightness: brightness
            )
        }

        var rgbText: String {
            let value = rgbValue0_255
            return "RGB  \(value.red), \(value.green), \(value.blue)"
        }

        var hexText: String {
            let value = rgbValue0_255
            return String(format: "HEX  #%02X%02X%02X", value.red, value.green, value.blue)
        }

        init(hue: CGFloat, saturation: CGFloat, brightness: CGFloat) {
            self.hue = Self.clamp(hue)
            self.saturation = Self.clamp(saturation)
            self.brightness = Self.clamp(brightness)
        }

        init(red: Int, green: Int, blue: Int) {
            self.init(rgbValue: RGBSlidersView.RGBValue(red: red, green: green, blue: blue, brightness: 1))
        }

        init(rgbValue: RGBSlidersView.RGBValue) {
            let color = UIColor(
                red: CGFloat(Self.clamp(rgbValue.red)) / 255,
                green: CGFloat(Self.clamp(rgbValue.green)) / 255,
                blue: CGFloat(Self.clamp(rgbValue.blue)) / 255,
                alpha: 1
            )

            var convertedHue: CGFloat = 0
            var convertedSaturation: CGFloat = 0
            var ignoredBrightness: CGFloat = 0
            var alpha: CGFloat = 0
            color.getHue(
                &convertedHue,
                saturation: &convertedSaturation,
                brightness: &ignoredBrightness,
                alpha: &alpha
            )

            hue = convertedHue
            saturation = convertedSaturation
            brightness = Self.clamp(rgbValue.brightness)
        }

        private static func clamp(_ value: CGFloat) -> CGFloat {
            min(max(value, 0), 1)
        }

        private static func clamp(_ value: Int) -> Int {
            min(max(value, 0), 255)
        }
    }

    private enum AdjustmentMode: CaseIterable {
        case wheel
        case box
        case rgb

        var title: String {
            switch self {
            case .wheel: "色盘"
            case .box: "Box"
            case .rgb: "RGB"
            }
        }
    }
}
