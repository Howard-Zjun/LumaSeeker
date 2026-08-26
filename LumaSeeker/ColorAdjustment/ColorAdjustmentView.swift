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
    func colorAdjustmentView(_ colorAdjustmentView: ColorAdjustmentView, didDeleteHistoryAt index: Int)
}

final class ColorAdjustmentView: UIView {

    weak var delegate: ColorAdjustmentViewDelegate?

    private enum Layout {
        static let horizontalMargin: CGFloat = 24
        static let modeContainerWidth: CGFloat = 72
        static let trashDropZoneRadius = UIScreen.main.bounds.width * 0.4
        static let trashDropZoneVisibleHeight = trashDropZoneRadius * 0.4
    }

    private lazy var currentColorTitleLabel = makeLabel(text: NSLocalizedString("colorAdjustment.colorEffect", comment: "Color effect section title"), font: .preferredFont(forTextStyle: .title2))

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

    private lazy var saveColorButton: UIButton = {
        let button = makeActionButton(title: NSLocalizedString("common.save", comment: "Save button"))
        button.addTarget(self, action: #selector(didTapSaveColor), for: .touchUpInside)
        return button
    }()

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

    private lazy var historyTitleLabel = makeLabel(text: NSLocalizedString("colorAdjustment.history", comment: "Color edit history section title"), font: .preferredFont(forTextStyle: .headline))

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
        collectionView.addGestureRecognizer(
            UILongPressGestureRecognizer(target: self, action: #selector(didLongPressHistoryColor(_:)))
        )
        return collectionView
    }()

    private lazy var trashDropZoneView: UIView = {
        let view = UIView()
        view.isHidden = true
        view.isUserInteractionEnabled = false
        return view
    }()

    private lazy var trashDropZoneShapeLayer: CAShapeLayer = {
        let layer = CAShapeLayer()
        layer.fillColor = UIColor.systemGray.withAlphaComponent(0.9).cgColor
        return layer
    }()

    private lazy var trashImageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(systemName: "trash.fill"))
        imageView.tintColor = .white
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    private lazy var colorWheelView = ColorWheelView()
    private lazy var colorBoxView = ColorBoxView()
    private lazy var rgbSlidersView = RGBSlidersView()

    private let disposeBag = DisposeBag()

    private var modeButtons: [AdjustmentMode: UIButton] = [:]
    private var selectedMode: AdjustmentMode = .wheel {
        didSet { renderSelectedMode() }
    }
    private var draggingHistoryIndexPath: IndexPath?
    private var draggingHistorySnapshotView: UIView?
    private var trashDropZonePath = UIBezierPath()

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        setupView()
        setupConstraints()
        bindControlValues()
        updateColorValue(ColorValue(red: 128, green: 128, blue: 128))
        renderSelectedMode()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let bounds = trashDropZoneView.bounds
        let radius = bounds.width / 2
        let path = UIBezierPath()
        path.move(to: CGPoint(x: 0, y: bounds.height))
        path.addLine(to: CGPoint(x: 0, y: radius))
        path.addArc(
            withCenter: CGPoint(x: bounds.midX, y: radius),
            radius: radius,
            startAngle: .pi,
            endAngle: 0,
            clockwise: true
        )
        path.addLine(to: CGPoint(x: bounds.width, y: bounds.height))
        path.close()
        trashDropZonePath = path
        trashDropZoneShapeLayer.path = path.cgPath
    }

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
        addSubview(trashDropZoneView)
        modeContainerView.addSubview(modeStackView)
        contentContainerView.addSubview(colorWheelView)
        contentContainerView.addSubview(colorBoxView)
        contentContainerView.addSubview(rgbSlidersView)
        trashDropZoneView.layer.addSublayer(trashDropZoneShapeLayer)
        trashDropZoneView.addSubview(trashImageView)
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
        configureTrashDropZone(in: self)
        trashImageView.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalToSuperview().multipliedBy(0.5)
            make.size.equalTo(28)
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
        button.titleLabel?.adjustsFontSizeToFitWidth = true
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

    @objc private func didLongPressHistoryColor(_ gesture: UILongPressGestureRecognizer) {
        let location = gesture.location(in: historyCollectionView)

        switch gesture.state {
        case .began:
            beginDraggingHistoryColor(at: location)
        case .changed:
            updateDraggingHistoryColor(at: gesture.location(in: draggingHistorySnapshotView?.superview))
        case .ended:
            finishDraggingHistoryColor(at: gesture.location(in: draggingHistorySnapshotView?.superview))
        case .cancelled, .failed:
            cancelDraggingHistoryColor()
        default:
            break
        }
    }
}

// MARK: - 删除历史色块
private extension ColorAdjustmentView {

    func beginDraggingHistoryColor(at location: CGPoint) {
        guard let indexPath = historyCollectionView.indexPathForItem(at: location),
              let cell = historyCollectionView.cellForItem(at: indexPath) else {
            return
        }

        let presentationContainer = window ?? self
        let snapshotView = cell.contentView.snapshotView(afterScreenUpdates: false) ?? UIView()
        snapshotView.frame = historyCollectionView.convert(cell.frame, to: presentationContainer)
        snapshotView.layer.cornerRadius = cell.contentView.layer.cornerRadius
        snapshotView.layer.shadowColor = UIColor.black.cgColor
        snapshotView.layer.shadowOpacity = 0.22
        snapshotView.layer.shadowRadius = 8
        snapshotView.layer.shadowOffset = CGSize(width: 0, height: 4)

        presentationContainer.addSubview(snapshotView)
        cell.isHidden = true
        draggingHistoryIndexPath = indexPath
        draggingHistorySnapshotView = snapshotView
        showTrashDropZone()
        presentationContainer.bringSubviewToFront(snapshotView)
    }

    func updateDraggingHistoryColor(at location: CGPoint) {
        guard let snapshotView = draggingHistorySnapshotView else { return }
        snapshotView.center = location
        let isOverTrash = isDraggingOverTrash(at: location)
        renderTrashDropZone(isHighlighted: isOverTrash)
        snapshotView.transform = isOverTrash ? CGAffineTransform(scaleX: 0.82, y: 0.82) : .identity
    }

    func finishDraggingHistoryColor(at location: CGPoint) {
        guard let indexPath = draggingHistoryIndexPath else {
            cancelDraggingHistoryColor()
            return
        }

        if isDraggingOverTrash(at: location) {
            draggingHistorySnapshotView?.removeFromSuperview()
            historyCollectionView.cellForItem(at: indexPath)?.isHidden = false
            delegate?.colorAdjustmentView(self, didDeleteHistoryAt: indexPath.item)
            resetHistoryDraggingState()
        } else {
            cancelDraggingHistoryColor()
        }
    }

    func cancelDraggingHistoryColor() {
        guard let snapshotView = draggingHistorySnapshotView,
              let indexPath = draggingHistoryIndexPath,
              let cell = historyCollectionView.cellForItem(at: indexPath) else {
            resetHistoryDraggingState()
            return
        }

        UIView.animate(withDuration: 0.2, animations: {
            snapshotView.frame = self.historyCollectionView.convert(cell.frame, to: snapshotView.superview)
            snapshotView.transform = .identity
        }, completion: { _ in
            cell.isHidden = false
            snapshotView.removeFromSuperview()
        })
        resetHistoryDraggingState()
    }

    func showTrashDropZone() {
        let presentationContainer = window ?? self
        configureTrashDropZone(in: presentationContainer)
        presentationContainer.layoutIfNeeded()
        trashDropZoneView.alpha = 0
        trashDropZoneView.transform = CGAffineTransform(
            translationX: 0,
            y: Layout.trashDropZoneVisibleHeight
        )
        trashDropZoneView.isHidden = false
        renderTrashDropZone(isHighlighted: false)
        UIView.animate(withDuration: 0.2) {
            self.trashDropZoneView.alpha = 1
            self.trashDropZoneView.transform = .identity
        }
    }

    func resetHistoryDraggingState() {
        draggingHistoryIndexPath = nil
        draggingHistorySnapshotView = nil
        UIView.animate(withDuration: 0.2, animations: {
            self.trashDropZoneView.alpha = 0
            self.trashDropZoneView.transform = CGAffineTransform(
                translationX: 0,
                y: Layout.trashDropZoneVisibleHeight
            )
        }, completion: { _ in
            self.trashDropZoneView.isHidden = true
            self.trashDropZoneView.alpha = 1
            self.trashDropZoneView.transform = .identity
            self.configureTrashDropZone(in: self)
        })
    }

    func renderTrashDropZone(isHighlighted: Bool) {
        let backgroundColor = isHighlighted ? UIColor.systemRed : .systemGray
        trashDropZoneShapeLayer.fillColor = backgroundColor.withAlphaComponent(0.9).cgColor
        trashImageView.transform = isHighlighted ? CGAffineTransform(scaleX: 1.15, y: 1.15) : .identity
    }

    func isDraggingOverTrash(at location: CGPoint) -> Bool {
        guard let presentationContainer = draggingHistorySnapshotView?.superview else { return false }
        let point = trashDropZoneView.convert(location, from: presentationContainer)
        return trashDropZonePath.contains(point)
    }

    func configureTrashDropZone(in container: UIView) {
        if trashDropZoneView.superview !== container {
            container.addSubview(trashDropZoneView)
        }
        trashDropZoneView.snp.remakeConstraints { make in
            make.centerX.equalToSuperview()
            make.bottom.equalTo(container.safeAreaLayoutGuide).offset(
                Layout.trashDropZoneRadius - Layout.trashDropZoneVisibleHeight
            )
            make.width.equalTo(Layout.trashDropZoneRadius * 2)
            make.height.equalTo(Layout.trashDropZoneRadius)
        }
    }
}

extension ColorAdjustmentView {

    private enum AdjustmentMode: CaseIterable {
        case wheel
        case box
        case rgb

        var title: String {
            switch self {
            case .wheel: NSLocalizedString("colorAdjustment.mode.wheel", comment: "Color adjustment wheel mode")
            case .box: NSLocalizedString("colorAdjustment.mode.box", comment: "Color adjustment box mode")
            case .rgb: "RGB"
            }
        }
    }
}
