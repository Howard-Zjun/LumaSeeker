//
//  ImageAnalysisView.swift
//  LightChaser
//

import SnapKit
import UIKit

protocol ImageAnalysisViewDelegate: AnyObject {
    func imageAnalysisViewDidTapImportPhoto(_ imageAnalysisView: ImageAnalysisView)
    func imageAnalysisViewDidTapCapturePhoto(_ imageAnalysisView: ImageAnalysisView)
    func imageAnalysisViewDidTapEditSelectedColor(_ imageAnalysisView: ImageAnalysisView)
    func imageAnalysisView(_ imageAnalysisView: ImageAnalysisView, didSelectMainColorAt index: Int)
}

final class ImageAnalysisView: UIView {

    weak var delegate: ImageAnalysisViewDelegate?

    private lazy var descriptionLabel: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("imageAnalysis.description", comment: "Image analysis screen description")
        label.font = .preferredFont(forTextStyle: .body)
        label.textColor = .detailTextColor
        label.numberOfLines = 0
        return label
    }()

    private lazy var importContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .contentBackground
        view.layer.cornerRadius = 15
        view.layer.borderColor = UIColor.detailTextColor.cgColor
        view.layer.borderWidth = 1
        return view
    }()

    private lazy var importPhotoButton = makeImportButton(
        title: NSLocalizedString("imageAnalysis.importPhoto", comment: "Import photo button"),
        imageName: "photo.on.rectangle",
        backgroundImageName: "Photo Import"
    )
    private lazy var capturePhotoButton = makeImportButton(
        title: NSLocalizedString("imageAnalysis.capturePhoto", comment: "Capture photo button"),
        imageName: "camera",
        backgroundImageName: "Camera Import"
    )

    private lazy var imageView: UIImageView = {
        let imageView = UIImageView()
        imageView.backgroundColor = .contentBackground
        imageView.contentMode = .scaleAspectFit
        imageView.layer.cornerRadius = 12
        imageView.clipsToBounds = true
        imageView.isHidden = true
        return imageView
    }()

    private lazy var statusLabel = makeDetailLabel(text: "")

    private lazy var resultScrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.alwaysBounceVertical = true
        scrollView.showsVerticalScrollIndicator = true
        return scrollView
    }()

    private lazy var resultStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 16
        return stackView
    }()

    private lazy var selectedColorSectionView = makeSection(title: NSLocalizedString("imageAnalysis.selectedColor", comment: "Selected color section title"), content: selectedColorContentView)
    private lazy var mainColorsSectionView = makeSection(title: NSLocalizedString("imageAnalysis.mainColors", comment: "Main colors section title"), content: mainColorsStackView)

    private lazy var mainColorsStackView = makeColorStackView()
    private lazy var selectedColorSwatchView = makeSelectedColorSwatchView()
    private lazy var selectedColorRGBLabel = makeColorValueLabel(text: "")
    private lazy var selectedColorHEXLabel = makeColorValueLabel(text: "")

    private lazy var selectedColorInfoStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [selectedColorRGBLabel, selectedColorHEXLabel])
        stackView.axis = .vertical
        stackView.spacing = 4
        stackView.alignment = .leading
        return stackView
    }()

    private lazy var selectedColorContentView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [selectedColorSwatchView, selectedColorInfoStackView, editSelectedColorButton])
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.alignment = .center
        return stackView
    }()

    private lazy var editSelectedColorButton: UIButton = {
        let button = makeActionButton(title: NSLocalizedString("common.edit", comment: "Edit button"))
        button.isHidden = true
        return button
    }()

    private var isFloatingImportMenuExpanded = false
    private var floatingImportMenuAutoCollapseWorkItem: DispatchWorkItem?
    private var floatingImportMenuDragOrigin = CGAffineTransform.identity

    private lazy var floatingImportMenuContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .contentBackground
        view.layer.cornerRadius = 28
        view.clipsToBounds = true
        return view
    }()

    private lazy var floatingImportMenuButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle(NSLocalizedString("common.import", comment: "Import button"), for: .normal)
        button.setTitleColor(.label, for: .normal)
        button.titleLabel?.font = .preferredFont(forTextStyle: .subheadline)
        return button
    }()

    private lazy var floatingImportPhotoButton = makeFloatingImportButton(title: NSLocalizedString("imageAnalysis.importPhoto", comment: "Import photo button"), imageName: "photo.on.rectangle")
    private lazy var floatingCapturePhotoButton = makeFloatingImportButton(title: NSLocalizedString("imageAnalysis.capturePhoto", comment: "Capture photo button"), imageName: "camera")

    private lazy var floatingImportOptionsStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [floatingImportPhotoButton, floatingCapturePhotoButton])
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.distribution = .fillEqually
        stackView.isHidden = true
        return stackView
    }()

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        setupView()
        setupConstraints()
        bindActions()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func displaySelectedImage(_ image: UIImage) {
        imageView.image = image
        importContainerView.isHidden = true
        imageView.isHidden = false
        resultScrollView.isHidden = true
    }

    func displayAnalyzing() {
        statusLabel.text = NSLocalizedString("imageAnalysis.analyzing", comment: "Photo analysis progress")
    }

    func displayResult(_ result: ImageAnalysisViewModel.ImageAnalysisResult) {
        statusLabel.text = nil
        renderMainColors(result.mainColors)
        resultScrollView.isHidden = false
    }

    func displayFailure() {
        statusLabel.text = NSLocalizedString("imageAnalysis.analysisFailure", comment: "Photo analysis failure")
    }

    func displaySelectedColor(_ color: ColorValue) {
        selectedColorSwatchView.backgroundColor = color.color
        selectedColorRGBLabel.text = color.rgbText
        selectedColorHEXLabel.text = color.hexText
        editSelectedColorButton.isHidden = false
    }

    private func setupView() {
        backgroundColor = .mainBackground
        addSubview(descriptionLabel)
        addSubview(importContainerView)
        importContainerView.addSubview(importPhotoButton)
        importContainerView.addSubview(capturePhotoButton)
        addSubview(imageView)
        addSubview(statusLabel)
        addSubview(resultScrollView)
        addSubview(floatingImportMenuContainerView)
        resultScrollView.addSubview(resultStackView)
        floatingImportMenuContainerView.addSubview(floatingImportMenuButton)
        floatingImportMenuContainerView.addSubview(floatingImportOptionsStackView)

        selectedColorSectionView.isHidden = true
        mainColorsSectionView.isHidden = true
        resultScrollView.isHidden = true
        resultStackView.addArrangedSubview(selectedColorSectionView)
        resultStackView.addArrangedSubview(mainColorsSectionView)
    }

    private func setupConstraints() {
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(safeAreaLayoutGuide).offset(10)
            make.leading.trailing.equalToSuperview().inset(24)
        }
        importContainerView.snp.makeConstraints { make in
            make.top.equalTo(descriptionLabel.snp.bottom).offset(5)
            make.leading.trailing.equalToSuperview().inset(24)
            make.height.equalTo(152)
        }
        importPhotoButton.snp.makeConstraints { make in
            make.leading.top.bottom.equalToSuperview().inset(5)
            make.trailing.equalTo(importContainerView.snp.centerX).offset(9)
        }
        capturePhotoButton.snp.makeConstraints { make in
            make.trailing.top.bottom.equalToSuperview().inset(5)
            make.leading.equalTo(importContainerView.snp.centerX).offset(-9)
        }
        imageView.snp.makeConstraints { make in
            make.edges.equalTo(importContainerView)
        }
        statusLabel.snp.makeConstraints { make in
            make.top.equalTo(importContainerView.snp.bottom).offset(12)
            make.leading.trailing.equalToSuperview().inset(24)
        }
        resultScrollView.snp.makeConstraints { make in
            make.top.equalTo(statusLabel.snp.bottom).offset(20)
            make.leading.trailing.bottom.equalTo(safeAreaLayoutGuide)
        }
        resultStackView.snp.makeConstraints { make in
            make.edges.equalTo(resultScrollView.contentLayoutGuide).inset(UIEdgeInsets(top: 0, left: 24, bottom: 24, right: 24))
            make.width.equalTo(resultScrollView.frameLayoutGuide).offset(-48)
        }
        floatingImportMenuContainerView.snp.makeConstraints { make in
            make.trailing.equalTo(safeAreaLayoutGuide).inset(20)
            make.bottom.equalTo(safeAreaLayoutGuide).inset(20)
            make.size.equalTo(56)
        }
        floatingImportMenuButton.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        floatingImportOptionsStackView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(12)
        }
    }

    private func bindActions() {
        importPhotoButton.addTarget(self, action: #selector(didTapImportPhoto), for: .touchUpInside)
        capturePhotoButton.addTarget(self, action: #selector(didTapCapturePhoto), for: .touchUpInside)
        editSelectedColorButton.addTarget(self, action: #selector(didTapEditSelectedColor), for: .touchUpInside)
        floatingImportMenuButton.addTarget(self, action: #selector(didTapFloatingImportMenu), for: .touchUpInside)
        floatingImportPhotoButton.addTarget(self, action: #selector(didTapFloatingImportPhoto), for: .touchUpInside)
        floatingCapturePhotoButton.addTarget(self, action: #selector(didTapFloatingCapturePhoto), for: .touchUpInside)
        floatingImportMenuContainerView.addGestureRecognizer(
            UIPanGestureRecognizer(target: self, action: #selector(didPanFloatingImportMenu(_:)))
        )
    }

    private func makeImportButton(title: String, imageName: String, backgroundImageName: String) -> UIButton {
        var configuration = UIButton.Configuration.plain()
        configuration.cornerStyle = .fixed
        configuration.title = title
        configuration.image = UIImage(systemName: imageName)
        configuration.imagePadding = 8
        configuration.imagePlacement = .top
        configuration.imageColorTransformer = UIConfigurationColorTransformer { _ in .detailTextColor }
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.foregroundColor = .detailTextColor
            return attributes
        }
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 18, leading: 12, bottom: 18, trailing: 12)
        configuration.background.image = UIImage(named: backgroundImageName)
        configuration.background.imageContentMode = .scaleToFill
        configuration.background.cornerRadius = 0
        return UIButton(configuration: configuration)
    }

    private func makeFloatingImportButton(title: String, imageName: String) -> UIButton {
        var configuration = UIButton.Configuration.plain()
        configuration.title = title
        configuration.image = UIImage(systemName: imageName)
        configuration.imagePlacement = .top
        configuration.imagePadding = 6
        configuration.imageColorTransformer = UIConfigurationColorTransformer { _ in .label }
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.foregroundColor = .titleTextColor
            attributes.font = .preferredFont(forTextStyle: .caption1)
            return attributes
        }
        return UIButton(configuration: configuration)
    }

    private func makeColorStackView() -> UIStackView {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 12
        return stackView
    }

    private func makeActionButton(title: String) -> UIButton {
        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        configuration.cornerStyle = .medium
        return UIButton(configuration: configuration)
    }

    private func makeDetailLabel(text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: .body)
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        return label
    }

    private func makeSection(title: String, content: UIView) -> UIView {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 8
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .preferredFont(forTextStyle: .headline)
        stackView.addArrangedSubview(titleLabel)
        stackView.addArrangedSubview(content)
        return stackView
    }

    private func renderMainColors(_ colors: [RGBColorValue]) {
        mainColorsStackView.arrangedSubviews.forEach {
            mainColorsStackView.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        let displayedColors = Array(colors.prefix(App.account.displayAnalysisColorMaxCount))
        displayedColors
            .chunked(into: 5)
            .enumerated()
            .forEach { rowIndex, colorRow in
                let rowStackView = UIStackView(arrangedSubviews: colorRow.enumerated().map { columnIndex, color in
                    makeMainColorCard(color: color, index: rowIndex * 5 + columnIndex)
                })
                rowStackView.axis = .horizontal
                rowStackView.alignment = .top
                rowStackView.distribution = .fillEqually
                rowStackView.spacing = 8
                mainColorsStackView.addArrangedSubview(rowStackView)
            }

        mainColorsStackView.axis = .vertical
        mainColorsStackView.spacing = 12
        let hasColors = !displayedColors.isEmpty
        selectedColorSectionView.isHidden = !hasColors
        mainColorsSectionView.isHidden = !hasColors
    }

    private func makeMainColorCard(color: ColorValue, index: Int) -> UIView {
        let swatch = UIButton(type: .custom)
        swatch.backgroundColor = color.color
        swatch.layer.cornerRadius = 8
        swatch.layer.borderWidth = 1
        swatch.layer.borderColor = UIColor.separator.cgColor
        swatch.addTarget(self, action: #selector(didTapMainColor(_:)), for: .touchUpInside)
        swatch.tag = index
        swatch.accessibilityLabel = colorDescription(for: color)
        swatch.snp.makeConstraints { make in
            make.height.equalTo(52)
        }
        return swatch
    }

    private func makeSelectedColorSwatchView() -> UIView {
        let view = UIView()
        view.layer.cornerRadius = 10
        view.layer.borderWidth = 1
        view.layer.borderColor = UIColor.separator.cgColor
        view.snp.makeConstraints { make in
            make.size.equalTo(64)
        }
        return view
    }

    private func makeColorValueLabel(text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: .caption2)
        label.textColor = .detailTextColor
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.7
        return label
    }

    private func colorDescription(for color: ColorValue) -> String {
        "\(color.rgbText)  \(color.hexText)"
    }
}

private extension ImageAnalysisView {
    @objc func didTapImportPhoto() {
        delegate?.imageAnalysisViewDidTapImportPhoto(self)
    }

    @objc func didTapCapturePhoto() {
        delegate?.imageAnalysisViewDidTapCapturePhoto(self)
    }

    @objc func didTapEditSelectedColor() {
        delegate?.imageAnalysisViewDidTapEditSelectedColor(self)
    }

    @objc func didTapFloatingImportMenu() {
        toggleFloatingImportMenu()
    }

    @objc func didTapFloatingImportPhoto() {
        collapseFloatingImportMenu()
        didTapImportPhoto()
    }

    @objc func didTapFloatingCapturePhoto() {
        collapseFloatingImportMenu()
        didTapCapturePhoto()
    }

    func toggleFloatingImportMenu() {
        isFloatingImportMenuExpanded ? collapseFloatingImportMenu() : expandFloatingImportMenu()
    }

    func expandFloatingImportMenu() {
        isFloatingImportMenuExpanded = true
        floatingImportMenuButton.isHidden = true
        floatingImportOptionsStackView.isHidden = false
        floatingImportMenuContainerView.snp.updateConstraints { make in
            make.width.equalTo(200)
            make.height.equalTo(100)
        }
        UIView.animate(withDuration: 0.2) { self.layoutIfNeeded() }
        scheduleFloatingImportMenuAutoCollapse()
    }

    func collapseFloatingImportMenu() {
        floatingImportMenuAutoCollapseWorkItem?.cancel()
        floatingImportMenuAutoCollapseWorkItem = nil
        isFloatingImportMenuExpanded = false
        floatingImportMenuButton.isHidden = false
        floatingImportOptionsStackView.isHidden = true
        floatingImportMenuContainerView.snp.updateConstraints { make in
            make.size.equalTo(56)
        }
        UIView.animate(withDuration: 0.2) { self.layoutIfNeeded() }
    }

    func scheduleFloatingImportMenuAutoCollapse() {
        floatingImportMenuAutoCollapseWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in self?.collapseFloatingImportMenu() }
        floatingImportMenuAutoCollapseWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 5, execute: workItem)
    }

    @objc func didPanFloatingImportMenu(_ gestureRecognizer: UIPanGestureRecognizer) {
        switch gestureRecognizer.state {
        case .began:
            floatingImportMenuDragOrigin = floatingImportMenuContainerView.transform
            floatingImportMenuAutoCollapseWorkItem?.cancel()
        case .changed:
            let translation = gestureRecognizer.translation(in: self)
            floatingImportMenuContainerView.transform = floatingImportMenuDragOrigin.translatedBy(x: translation.x, y: translation.y)
        case .ended, .cancelled, .failed:
            if isFloatingImportMenuExpanded {
                scheduleFloatingImportMenuAutoCollapse()
            }
        default:
            break
        }
    }
}

private extension ImageAnalysisView {
    @objc func didTapMainColor(_ sender: UIButton) {
        delegate?.imageAnalysisView(self, didSelectMainColorAt: sender.tag)
    }
}

private extension Array {
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map { startIndex in
            Array(self[startIndex..<Swift.min(startIndex + size, count)])
        }
    }
}
