//
//  ImageAnalysisViewController.swift
//  LightChaser
//

import PhotosUI
import RxSwift
import UIKit
import RxCocoa

final class ImageAnalysisViewController: UIViewController {

    private let viewModel = ImageAnalysisViewModel()
    private let imageAnalysisView = ImageAnalysisView()
    private let disposeBag = DisposeBag()

    override func loadView() {
        view = imageAnalysisView
        imageAnalysisView.delegate = self
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        bindViewModel()
    }

    private func bindViewModel() {
        viewModel.selectedColorObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, color in owner.imageAnalysisView.displaySelectedColor(color) }
            .disposed(by: disposeBag)

        viewModel.selectedImageObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, image in owner.imageAnalysisView.displaySelectedImage(image) }
            .disposed(by: disposeBag)

        viewModel.eventObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, activity in owner.renderLoadView(activity: activity) }
            .disposed(by: disposeBag)

        viewModel.analyzingColorResultObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, result in owner.imageAnalysisView.displayResult(result) }
            .disposed(by: disposeBag)
    }

    private func renderLoadView(activity: EventActivity<ImageAnalysisViewModel.ImageAnalysisEvent>) {
        switch (activity.event, activity.activity) {
        case (.analyzing, .inProgress):
            imageAnalysisView.displayAnalyzing()
            App.loadView.show()
        case (.analyzing, .success):
            App.loadView.dismiss()
        case (.analyzing, .failure):
            App.loadView.dismiss()
            imageAnalysisView.displayFailure()
        }
    }
}

extension ImageAnalysisViewController: ImageAnalysisViewDelegate {

    func imageAnalysisViewDidTapImportPhoto(_ imageAnalysisView: ImageAnalysisView) {
        presentPhotoPicker()
    }

    func imageAnalysisViewDidTapCapturePhoto(_ imageAnalysisView: ImageAnalysisView) {
        presentCameraPicker()
    }

    func imageAnalysisViewDidTapEditSelectedColor(_ imageAnalysisView: ImageAnalysisView) {
        guard let colorValue = viewModel.selectedColor else { return }
        guard let tabBarController,
              let navigationController = tabBarController.viewControllers?[1] as? UINavigationController,
              let colorAdjustmentViewController = navigationController.viewControllers.first as? ColorAdjustmentViewController else {
            return
        }
        _ = colorAdjustmentViewController.view
        NotificationCenter.default.post(name: .setColorToEdit, object: nil, userInfo: ["colorValue" : colorValue])
        tabBarController.selectedIndex = 1
    }

    func imageAnalysisView(_ imageAnalysisView: ImageAnalysisView, didSelectMainColorAt index: Int) {
        viewModel.selectMainColor(at: index)
    }
}

extension ImageAnalysisViewController: PHPickerViewControllerDelegate {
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
            guard let image = image as? UIImage else { return }
            self?.viewModel.analyze(image: image, method: App.account.controlFunctionResult.analysisColorAlgorithm)
        }
    }
}

extension ImageAnalysisViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    private func presentCameraPicker() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else { return }
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = self
        present(picker, animated: true)
    }

    func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
        picker.dismiss(animated: true)
        guard let image = info[.originalImage] as? UIImage else { return }
        viewModel.analyze(image: image, method: App.account.controlFunctionResult.analysisColorAlgorithm)
    }
}
