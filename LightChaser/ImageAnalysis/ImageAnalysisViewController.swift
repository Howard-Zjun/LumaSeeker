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
    private var selectedImageForColorPicking: UIImage?

    private lazy var imageColorPickerBarButtonItem = UIBarButtonItem(
        image: UIImage(systemName: "eyedropper"),
        style: .plain,
        target: self,
        action: #selector(didTapImageColorPicker)
    )

    override func loadView() {
        view = imageAnalysisView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        imageAnalysisView.delegate = self
        bindViewModel()
    }

    private func bindViewModel() {
        imageAnalysisView.importPhotoTapObservable
            .bind(with: self) { owner, _ in owner.presentPhotoPicker() }
            .disposed(by: disposeBag)

        imageAnalysisView.capturePhotoTapObservable
            .bind(with: self) { owner, _ in owner.presentCameraPicker() }
            .disposed(by: disposeBag)

        imageAnalysisView.editSelectedColorTapObservable
            .bind(with: self) { owner, _ in
                guard let colorValue = owner.viewModel.selectedColor else { return }
                guard let tabBarController = owner.tabBarController,
                      let navigationController = tabBarController.viewControllers?[1] as? UINavigationController,
                      let colorAdjustmentViewController = navigationController.viewControllers.first as? ColorAdjustmentViewController else {
                    return
                }
                _ = colorAdjustmentViewController.view
                NotificationCenter.default.post(name: .setColorToEdit, object: nil, userInfo: ["colorValue" : colorValue])
                tabBarController.selectedIndex = 1
            }
            .disposed(by: disposeBag)

        viewModel.selectedColorObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, color in owner.imageAnalysisView.displaySelectedColor(color) }
            .disposed(by: disposeBag)

        viewModel.selectedImageObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, image in
                owner.selectedImageForColorPicking = image
                owner.imageAnalysisView.displaySelectedImage(image)
                owner.navigationItem.rightBarButtonItem = owner.imageColorPickerBarButtonItem
            }
            .disposed(by: disposeBag)

        viewModel.eventObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, activity in owner.renderLoadView(activity: activity) }
            .disposed(by: disposeBag)

        viewModel.analyzingColorResultObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, result in
                App.loadView.dismiss()
                owner.imageAnalysisView.displayResult(result)
            }
            .disposed(by: disposeBag)
    }

    private func renderLoadView(activity: EventActivity<ImageAnalysisViewModel.ImageAnalysisEvent>) {
        App.loadView.show()
    }
}

extension ImageAnalysisViewController {

    @objc private func didTapImageColorPicker() {
        guard let image = selectedImageForColorPicking else { return }
        let viewController = ImageColorPickerViewController(image: image)
        viewController.hidesBottomBarWhenPushed = true
        viewController.didSaveColor = { [weak self] color in
            self?.displaySavedColorInAdjustmentHistory(color)
        }
        navigationController?.pushViewController(viewController, animated: true)
    }

    private func displaySavedColorInAdjustmentHistory(_ color: ColorValue) {
        guard let tabBarController,
              let navigationController = tabBarController.viewControllers?[1] as? UINavigationController,
              let colorAdjustmentViewController = navigationController.viewControllers.first as? ColorAdjustmentViewController else {
            return
        }
        _ = colorAdjustmentViewController.view
        NotificationCenter.default.post(name: .highlightSavedColor, object: nil, userInfo: ["colorValue": color])
        tabBarController.selectedIndex = 1
    }
}

extension ImageAnalysisViewController: ImageAnalysisViewDelegate {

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
