//
//  ImageColorPickerViewController.swift
//  LightChaser
//

import PhotosUI
import RxSwift
import UIKit
import RxCocoa

final class ImageColorPickerViewController: UIViewController {

    private let viewModel = ImageColorPickerViewModel()
    private let colorPickerView = ImageColorPickerView()
    private let disposeBag = DisposeBag()
    private var sourceImageSize = CGSize.zero
    private var selectedImagePoint = CGPoint.zero

    override func loadView() {
        view = colorPickerView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "局部取色"
        colorPickerView.delegate = self
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "photo.on.rectangle"),
            style: .plain,
            target: self,
            action: #selector(didTapChoosePhoto)
        )
        bindViewModel()
        presentPhotoPicker()
    }

    private func bindViewModel() {
        viewModel.resultObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, result in owner.colorPickerView.display(result: result) }
            .disposed(by: disposeBag)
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

extension ImageColorPickerViewController: PHPickerViewControllerDelegate {

    @objc private func didTapChoosePhoto() {
        presentPhotoPicker()
    }

    private func presentPhotoPicker() {
        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        present(picker, animated: true)
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let itemProvider = results.first?.itemProvider,
              itemProvider.canLoadObject(ofClass: UIImage.self) else {
            return
        }
        itemProvider.loadObject(ofClass: UIImage.self) { [weak self] image, _ in
            guard let self, let image = image as? UIImage else { return }
            DispatchQueue.main.async {
                self.sourceImageSize = image.normalizedPixelSize
                self.selectedImagePoint = CGPoint(x: self.sourceImageSize.width / 2, y: self.sourceImageSize.height / 2)
                self.colorPickerView.display(image: image)
                self.viewModel.update(image: image)
            }
        }
    }
}

private extension UIImage {

    var normalizedPixelSize: CGSize {
        guard let cgImage else { return size }
        switch imageOrientation {
        case .left, .leftMirrored, .right, .rightMirrored:
            return CGSize(width: CGFloat(cgImage.height), height: CGFloat(cgImage.width))
        default:
            return CGSize(width: CGFloat(cgImage.width), height: CGFloat(cgImage.height))
        }
    }
}
