//
//  ImageColorPickerViewController.swift
//  LightChaser
//

import RxSwift
import UIKit
import RxCocoa

final class ImageColorPickerViewController: UIViewController {

    var didSaveColor: ((ColorValue) -> Void)?

    private let image: UIImage
    private let viewModel = ImageColorPickerViewModel()
    private let colorPickerView = ImageColorPickerView()
    private let disposeBag = DisposeBag()
    private var sourceImageSize = CGSize.zero
    private var selectedImagePoint = CGPoint.zero
    private var currentResult: ImageColorPickerViewModel.ColorPickingResult?

    init(image: UIImage) {
        self.image = image
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        view = colorPickerView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = NSLocalizedString("colorPicker.title", comment: "Color picker screen title")
        colorPickerView.delegate = self
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: NSLocalizedString("common.save", comment: "Save button"),
            style: .done,
            target: self,
            action: #selector(didTapSave)
        )
        navigationItem.rightBarButtonItem?.isEnabled = false
        bindViewModel()
        displaySelectedImage()
    }

    private func bindViewModel() {
        viewModel.resultObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, result in
                owner.currentResult = result
                owner.colorPickerView.display(result: result)
                owner.navigationItem.rightBarButtonItem?.isEnabled = true
            }
            .disposed(by: disposeBag)
    }

    private func displaySelectedImage() {
        guard let normalizedImage = image.normalizedImage(), let cgImage = normalizedImage.cgImage else { return }
        sourceImageSize = CGSize(width: CGFloat(cgImage.width), height: CGFloat(cgImage.height))
        selectedImagePoint = CGPoint(x: sourceImageSize.width / 2, y: sourceImageSize.height / 2)
        colorPickerView.display(image: normalizedImage)
        viewModel.update(image: normalizedImage)
    }
}

extension ImageColorPickerViewController: ImageColorPickerViewDelegate {

    func imageColorPickerView(_ imageColorPickerView: ImageColorPickerView, didSelectPoint point: CGPoint) {
        guard let imagePoint = imageColorPickerView.imagePoint(from: point, imageSize: sourceImageSize) else { return }
        selectedImagePoint = imagePoint
        viewModel.updateSelection(at: imagePoint)
    }

    func imageColorPickerView(_ imageColorPickerView: ImageColorPickerView, didSelectSampleSize sampleSize: ImageColorPickerViewModel.SampleSize) {
        imageColorPickerView.display(sampleSize: sampleSize)
        viewModel.update(sampleSize: sampleSize, at: selectedImagePoint)
    }
}

extension ImageColorPickerViewController {

    @objc private func didTapSave() {
        guard let currentResult else { return }
        let color = RGBColorValue(colorPickingResult: currentResult)
        viewModel.save(color)
        navigationController?.popViewController(animated: false)
        didSaveColor?(color)
    }
}

private extension RGBColorValue {

    init(colorPickingResult: ImageColorPickerViewModel.ColorPickingResult) {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        guard colorPickingResult.color.getRed(&red, green: &green, blue: &blue, alpha: nil) else {
            self.init(red: 128, green: 128, blue: 128)
            return
        }
        self.init(red: Int(red * 255), green: Int(green * 255), blue: Int(blue * 255))
    }
}
