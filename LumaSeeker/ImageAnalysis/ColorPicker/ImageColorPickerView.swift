//
//  ImageColorPickerView.swift
//  LightChaser
//

import SnapKit
import UIKit

protocol ImageColorPickerViewDelegate: AnyObject {
    func imageColorPickerView(_ imageColorPickerView: ImageColorPickerView, didSelectPoint point: CGPoint)
    func imageColorPickerView(_ imageColorPickerView: ImageColorPickerView, didSelectSampleSize sampleSize: ImageColorPickerViewModel.SampleSize)
}

final class ImageColorPickerView: UIView {

    weak var delegate: ImageColorPickerViewDelegate?
    private var samplingFrameSizeConstraint: Constraint?

    private lazy var previewImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 12
        imageView.backgroundColor = .contentBackground
        return imageView
    }()

    private lazy var samplingFrameView: UIView = {
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.layer.borderColor = UIColor.white.cgColor
        view.layer.borderWidth = 2
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOpacity = 0.35
        view.layer.shadowRadius = 2
        return view
    }()

    private lazy var colorPreviewView: UIView = {
        let view = UIView()
        view.layer.cornerRadius = 12
        view.layer.borderColor = UIColor.separator.cgColor
        view.layer.borderWidth = 1
        return view
    }()

    private lazy var rgbLabel = makeValueLabel()
    private lazy var hexLabel = makeValueLabel()

    private lazy var colorInfoStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [rgbLabel, hexLabel])
        stackView.axis = .vertical
        stackView.spacing = 4
        return stackView
    }()

    private lazy var colorResultRowStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [colorPreviewView, colorInfoStackView])
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.spacing = 10
        return stackView
    }()

    private lazy var sampleSizeControl: UISegmentedControl = {
        let control = UISegmentedControl(items: ImageColorPickerViewModel.SampleSize.allCases.map { "\($0.rawValue)" })
        control.selectedSegmentIndex = 2
        return control
    }()

    private lazy var resultInfoStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [colorResultRowStackView, sampleSizeControl])
        stackView.axis = .vertical
        stackView.spacing = 10
        return stackView
    }()

    private lazy var imageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.backgroundColor = .contentBackground
        imageView.layer.cornerRadius = 12
        imageView.clipsToBounds = true
        imageView.isUserInteractionEnabled = true
        return imageView
    }()

    private lazy var emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("colorPicker.selectImage", comment: "Color picker empty state")
        label.font = .preferredFont(forTextStyle: .body)
        label.textColor = .detailTextColor
        return label
    }()

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        setupView()
        setupConstraints()
        setupGestures()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func display(image: UIImage) {
        imageView.image = image
        emptyStateLabel.isHidden = true
    }

    func display(result: ImageColorPickerViewModel.ColorPickingResult) {
        previewImageView.image = result.previewImage
        colorPreviewView.backgroundColor = result.color
        rgbLabel.text = result.rgbText
        hexLabel.text = result.hexText
    }

    func display(sampleSize: ImageColorPickerViewModel.SampleSize) {
        samplingFrameSizeConstraint?.update(offset: max(CGFloat(sampleSize.rawValue) * 8, 16))
        layoutIfNeeded()
    }

    func imagePoint(from location: CGPoint, imageSize: CGSize) -> CGPoint? {
        guard let image = imageView.image, image.size.width > 0, image.size.height > 0 else { return nil }
        let displayedSize = image.size.scaleAspectFit(in: imageView.bounds.size)
        let displayedFrame = CGRect(
            x: (imageView.bounds.width - displayedSize.width) / 2,
            y: (imageView.bounds.height - displayedSize.height) / 2,
            width: displayedSize.width,
            height: displayedSize.height
        )
        guard displayedFrame.contains(location) else { return nil }
        return CGPoint(
            x: (location.x - displayedFrame.minX) / displayedFrame.width * imageSize.width,
            y: (location.y - displayedFrame.minY) / displayedFrame.height * imageSize.height
        )
    }

    private func setupView() {
        backgroundColor = .mainBackground
        addSubview(previewImageView)
        previewImageView.addSubview(samplingFrameView)
        addSubview(resultInfoStackView)
        addSubview(imageView)
        imageView.addSubview(emptyStateLabel)
    }

    private func setupConstraints() {
        previewImageView.snp.makeConstraints { make in
            make.top.leading.equalTo(safeAreaLayoutGuide).inset(16)
            make.size.equalTo(112)
        }
        samplingFrameView.snp.makeConstraints { make in
            make.center.equalToSuperview()
            samplingFrameSizeConstraint = make.size.equalTo(40).constraint
        }
        colorPreviewView.snp.makeConstraints { make in
            make.size.equalTo(48)
        }
        resultInfoStackView.snp.makeConstraints { make in
            make.leading.equalTo(previewImageView.snp.trailing).offset(16)
            make.trailing.equalTo(safeAreaLayoutGuide).inset(16)
            make.centerY.equalTo(previewImageView)
        }
        imageView.snp.makeConstraints { make in
            make.top.equalTo(previewImageView.snp.bottom).offset(16)
            make.leading.trailing.equalTo(safeAreaLayoutGuide).inset(16)
            make.bottom.equalTo(safeAreaLayoutGuide).inset(16)
        }
        emptyStateLabel.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }
    }

    private func setupGestures() {
        sampleSizeControl.addTarget(self, action: #selector(didChangeSampleSize), for: .valueChanged)
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(didPanImage(_:)))
        imageView.addGestureRecognizer(panGesture)
    }
}

private extension ImageColorPickerView {

    func makeValueLabel() -> UILabel {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textColor = .titleTextColor
        label.numberOfLines = 1
        return label
    }
}

extension ImageColorPickerView {

    @objc private func didChangeSampleSize() {
        let sampleSize = ImageColorPickerViewModel.SampleSize.allCases[sampleSizeControl.selectedSegmentIndex]
        delegate?.imageColorPickerView(self, didSelectSampleSize: sampleSize)
    }

    @objc private func didPanImage(_ gesture: UIPanGestureRecognizer) {
        let location = gesture.location(in: imageView)
        delegate?.imageColorPickerView(self, didSelectPoint: location)
    }
}

private extension CGSize {

    func scaleAspectFit(in containerSize: CGSize) -> CGSize {
        guard width > 0, height > 0, containerSize.width > 0, containerSize.height > 0 else { return .zero }
        let scale = min(containerSize.width / width, containerSize.height / height)
        return CGSize(width: width * scale, height: height * scale)
    }
}
