//
//  ImageAnalysisView.swift
//  LightChaser
//

import RxCocoa
import RxSwift
import SnapKit
import UIKit

final class ImageAnalysisView: UIView {

    private let importPhotoTapRelay = PublishRelay<Void>()
    private let capturePhotoTapRelay = PublishRelay<Void>()

    private let disposeBag = DisposeBag()

    var importPhotoTapObservable: Observable<Void> { importPhotoTapRelay.asObservable() }
    var capturePhotoTapObservable: Observable<Void> { capturePhotoTapRelay.asObservable() }

    private lazy var descriptionLabel: UILabel = {
        let label = UILabel()
        label.text = "选择一张照片，汇总查看主要色系、调色板与色彩倾向。"
        label.font = .preferredFont(forTextStyle: .body)
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        return label
    }()

    private lazy var importContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .secondarySystemBackground
        view.layer.cornerRadius = 12
        return view
    }()

    private lazy var importDividerLabel: UILabel = {
        let label = UILabel()
        label.text = "//"
        label.font = .preferredFont(forTextStyle: .title2)
        label.textColor = .tertiaryLabel
        return label
    }()

    private lazy var importPhotoButton = makeImportButton(title: "照片导入", imageName: "photo.on.rectangle")
    private lazy var capturePhotoButton = makeImportButton(title: "拍摄导入", imageName: "camera")

    private lazy var importButtonsStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [importPhotoButton, importDividerLabel, capturePhotoButton])
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.alignment = .center
        return stackView
    }()

    private lazy var imageView: UIImageView = {
        let imageView = UIImageView()
        imageView.backgroundColor = .secondarySystemBackground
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
        scrollView.isHidden = true
        return scrollView
    }()

    private lazy var resultStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 16
        return stackView
    }()

    private lazy var mainColorsStackView = makeColorStackView()
    private lazy var paletteStackView = makeColorStackView()
    private lazy var colorTendencyLabel = makeDetailLabel(text: "")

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
    }

    func displayAnalyzing() {
        statusLabel.text = "正在分析照片…"
        resultScrollView.isHidden = true
    }

    func displayResult(_ result: ImageAnalysisViewModel.ImageAnalysisResult) {
        statusLabel.text = "分析完成"
        renderColors(result.mainColors, in: mainColorsStackView)
        renderColors(result.mainColors, in: paletteStackView)
        colorTendencyLabel.text = result.colorTendency
        resultScrollView.isHidden = false
    }

    func displayFailure() {
        statusLabel.text = "无法分析这张照片，请重新选择。"
        resultScrollView.isHidden = true
    }

    private func setupView() {
        backgroundColor = .mainBackground
        addSubview(descriptionLabel)
        addSubview(importContainerView)
        importContainerView.addSubview(importButtonsStackView)
        addSubview(imageView)
        addSubview(statusLabel)
        addSubview(resultScrollView)
        resultScrollView.addSubview(resultStackView)

        resultStackView.addArrangedSubview(makeSection(title: "主要色系", content: mainColorsStackView))
        resultStackView.addArrangedSubview(makeSection(title: "调色板", content: paletteStackView))
        resultStackView.addArrangedSubview(makeSection(title: "相近色", detail: "尚未选择指定颜色。"))
        resultStackView.addArrangedSubview(makeSection(title: "场景识别", detail: "待场景识别能力接入。"))
        resultStackView.addArrangedSubview(makeSection(title: "色彩倾向", content: colorTendencyLabel))
        resultStackView.addArrangedSubview(makeSection(title: "指定颜色", detail: "尚未选择指定颜色。"))
        resultStackView.addArrangedSubview(makeSection(title: "色觉辅助", detail: "待色觉辅助能力接入。"))
    }

    private func setupConstraints() {
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(safeAreaLayoutGuide).offset(10)
            make.leading.trailing.equalToSuperview().inset(24)
        }
        importContainerView.snp.makeConstraints { make in
            make.top.equalTo(descriptionLabel.snp.bottom).offset(5)
            make.leading.trailing.equalToSuperview().inset(24)
            make.height.equalTo(importContainerView.snp.width).multipliedBy(0.44)
        }
        importButtonsStackView.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.leading.trailing.equalToSuperview().inset(20)
        }
        importPhotoButton.snp.makeConstraints { make in
            make.width.equalTo(capturePhotoButton)
        }
        importDividerLabel.snp.makeConstraints { make in
            make.width.equalTo(28)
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
    }

    private func bindActions() {
        importPhotoButton.rx.tap.bind(to: importPhotoTapRelay).disposed(by: disposeBag)
        capturePhotoButton.rx.tap.bind(to: capturePhotoTapRelay).disposed(by: disposeBag)
    }

    private func makeImportButton(title: String, imageName: String) -> UIButton {
        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        configuration.image = UIImage(systemName: imageName)
        configuration.imagePadding = 8
        configuration.imagePlacement = .top
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 18, leading: 12, bottom: 18, trailing: 12)
        return UIButton(configuration: configuration)
    }

    private func makeColorStackView() -> UIStackView {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 12
        return stackView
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

    private func makeSection(title: String, detail: String) -> UIView {
        makeSection(title: title, content: makeDetailLabel(text: detail))
    }

    private func renderColors(_ colors: [UIColor], in stackView: UIStackView) {
        stackView.arrangedSubviews.forEach {
            stackView.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        colors.forEach { stackView.addArrangedSubview(makeColorRow(color: $0)) }
    }

    private func makeColorRow(color: UIColor) -> UIView {
        let swatch = UIView()
        swatch.backgroundColor = color
        swatch.layer.cornerRadius = 18
        swatch.layer.borderWidth = 1
        swatch.layer.borderColor = UIColor.separator.cgColor
        swatch.snp.makeConstraints { make in make.size.equalTo(36) }

        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.textColor = .secondaryLabel
        label.text = colorDescription(for: color)

        let row = UIStackView(arrangedSubviews: [swatch, label])
        row.axis = .horizontal
        row.spacing = 10
        row.alignment = .center
        return row
    }

    private func colorDescription(for color: UIColor) -> String {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        guard color.getRed(&red, green: &green, blue: &blue, alpha: nil) else { return "" }
        let redValue = Int((red * 255).rounded())
        let greenValue = Int((green * 255).rounded())
        let blueValue = Int((blue * 255).rounded())
        return "RGB(\(redValue), \(greenValue), \(blueValue))  #\(String(format: "%02X%02X%02X", redValue, greenValue, blueValue))"
    }
}
