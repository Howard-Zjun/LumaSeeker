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
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        bindViewModel()
    }

    private func bindViewModel() {
        imageAnalysisView.importPhotoTapObservable
            .bind(with: self) { owner, _ in owner.presentPhotoPicker() }
            .disposed(by: disposeBag)

        imageAnalysisView.capturePhotoTapObservable
            .bind(with: self) { owner, _ in owner.presentCameraPicker() }
            .disposed(by: disposeBag)

        viewModel.selectedImageObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, image in owner.imageAnalysisView.displaySelectedImage(image) }
            .disposed(by: disposeBag)

        viewModel.activityObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, activity in owner.render(activity: activity) }
            .disposed(by: disposeBag)
    }

    private func render(activity: EventActivity<ImageAnalysisViewModel.ImageAnalysisEvent>) {
        switch activity.activity {
        case .inProgress:
            App.loadView.show()
            imageAnalysisView.displayAnalyzing()
        case .success:
            App.loadView.dismiss()
            guard case let .completed(result) = activity.event else { return }
            imageAnalysisView.displayResult(result)
        case .failure:
            App.loadView.dismiss()
            imageAnalysisView.displayFailure()
        }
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
