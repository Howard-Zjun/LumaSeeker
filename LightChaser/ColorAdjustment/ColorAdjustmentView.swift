//
//  ColorAdjustmentView.swift
//  LightChaser
//

import RxCocoa
import RxSwift
import SnapKit
import UIKit
import MyBaseExtension

protocol ColorAdjustmentViewDelegate: AnyObject {
    func colorAdjustmentView(_ colorAdjustmentView: ColorAdjustmentView, didTapSaveColor color: ColorValue)
}

final class ColorAdjustmentView: UIView {

    weak var delegate: ColorAdjustmentViewDelegate?

    private enum Layout {
        static let horizontalMargin: CGFloat = 24
        static let modeContainerWidth: CGFloat = 72
    }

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

    private lazy var saveColorButton = makeActionButton(title: "保存")

    private lazy var modeContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .contentBackground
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
        view.backgroundColor = .contentBackground
        view.layer.cornerRadius = 16
        view.clipsToBounds = true
        return view
    }()

    private lazy var historyTitleLabel = makeLabel(text: "编辑历史记录", font: .preferredFont(forTextStyle: .headline))

    private lazy var historyCollectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumLineSpacing = 12
        layout.minimumInteritemSpacing = 12
        layout.itemSize = CGSize(width: 56, height: 56)

        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.showsVerticalScrollIndicator = false
        collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "HistoryColorCell")
        return collectionView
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
        bindActions()
        updateColorValue(ColorValue(red: 128, green: 128, blue: 128))
        renderSelectedMode()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func setupView() {
        backgroundColor = .mainBackground
        addSubview(currentColorTitleLabel)
        addSubview(colorPreviewView)
        addSubview(colorInfoStackView)
        addSubview(saveColorButton)
        addSubview(modeContainerView)
        addSubview(contentContainerView)
        addSubview(historyTitleLabel)
        addSubview(historyCollectionView)
        modeContainerView.addSubview(modeStackView)
        contentContainerView.addSubview(colorWheelView)
        contentContainerView.addSubview(colorBoxView)
        contentContainerView.addSubview(rgbSlidersView)
    }

    private func setupConstraints() {
        currentColorTitleLabel.snp.makeConstraints { make in
            make.top.equalTo(safeAreaLayoutGuide).offset(24)
            make.leading.equalToSuperview().inset(Layout.horizontalMargin)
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
            make.trailing.lessThanOrEqualTo(saveColorButton.snp.leading).offset(-12)
        }
        saveColorButton.snp.makeConstraints { make in
            make.centerY.equalTo(colorPreviewView)
            make.trailing.equalToSuperview().inset(24)
        }
        modeContainerView.snp.makeConstraints { make in
            make.top.equalTo(colorPreviewView.snp.bottom).offset(24)
            make.leading.equalToSuperview().inset(Layout.horizontalMargin)
            make.width.equalTo(Layout.modeContainerWidth)
            make.height.equalTo(156)
        }
        modeStackView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(10)
        }
        contentContainerView.snp.makeConstraints { make in
            make.top.equalTo(modeContainerView)
            let leadingMargin: CGFloat = 16
            let contentWidth = UIScreen.main.bounds.width - 2 * Layout.horizontalMargin - Layout.modeContainerWidth - leadingMargin
            let colorWheelMaxHeight = contentWidth - ColorWheelView.Layout.horizontalMargin * 2 + ColorWheelView.Layout.verticalMargin * 2 + ColorWheelView.Layout.brightnessSliderTopMargin + ColorWheelView.Layout.brightnessSliderHeight
            let colorBoxMaxHeight = contentWidth - ColorBoxView.Layout.horizontalMargin * 2 + ColorBoxView.Layout.verticalMargin * 2 + ColorBoxView.Layout.hueTouchContainerTopMargin + ColorBoxView.Layout.hueTouchContainerHeight
            make.height.equalTo(max(colorWheelMaxHeight, colorBoxMaxHeight))
            make.leading.equalTo(modeContainerView.snp.trailing).offset(leadingMargin)
            make.trailing.equalToSuperview().inset(Layout.horizontalMargin)
        }
        historyTitleLabel.snp.makeConstraints { make in
            make.top.equalTo(contentContainerView.snp.bottom).offset(24)
            make.leading.equalToSuperview().inset(Layout.horizontalMargin)
        }
        historyCollectionView.snp.makeConstraints { make in
            make.top.equalTo(historyTitleLabel.snp.bottom).offset(12)
            make.leading.trailing.equalToSuperview().inset(Layout.horizontalMargin)
            make.bottom.equalTo(safeAreaLayoutGuide).inset(24)
            make.height.greaterThanOrEqualTo(56)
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
        label.font = .preferredFont(forTextStyle: .caption2)
        label.textColor = .detailTextColor
        return label
    }

    private func makeActionButton(title: String) -> UIButton {
        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        configuration.cornerStyle = .medium
        return UIButton(configuration: configuration)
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

    private func bindActions() {
        saveColorButton.addTarget(self, action: #selector(didTapSaveColor), for: .touchUpInside)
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

    func displayColor(_ color: ColorValue) {
        updateColorValue(color)
    }

    func reloadHistory() {
        historyCollectionView.reloadData()
    }

    func highlightHistoryItem(at index: Int) {
        guard index >= 0,
              let dataSource = historyCollectionView.dataSource,
              dataSource.collectionView(historyCollectionView, numberOfItemsInSection: 0) > index else {
            return
        }
        let indexPath = IndexPath(item: index, section: 0)
        historyCollectionView.reloadData()
        historyCollectionView.layoutIfNeeded()
        historyCollectionView.scrollToItem(at: indexPath, at: .top, animated: false)
        historyCollectionView.layoutIfNeeded()

        DispatchQueue.main.async { [weak self] in
            guard let self,
                  let cell = self.historyCollectionView.cellForItem(at: indexPath) else {
                return
            }
            self.showSpotlightHighlight(around: cell.contentView)
        }
    }

    func setHistoryDataSource(_ dataSource: UICollectionViewDataSource) {
        historyCollectionView.dataSource = dataSource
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

    @objc private func didTapSaveColor() {
        delegate?.colorAdjustmentView(self, didTapSaveColor: currentColorValue)
    }

    @objc private func didTapModeButton(_ sender: UIButton) {
        guard let mode = AdjustmentMode.allCases.first(where: { $0.title == sender.accessibilityIdentifier }) else { return }
        selectedMode = mode
    }

}

extension ColorAdjustmentView {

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
