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

    private lazy var historyBarButtonItem = UIBarButtonItem(
        image: UIImage(systemName: "clock.arrow.circlepath"),
        style: .plain,
        target: self,
        action: #selector(didTapHistory)
    )

    override func loadView() {
        view = imageAnalysisView
        imageAnalysisView.delegate = self
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.rightBarButtonItem = historyBarButtonItem
        bindViewModel()
    }

    private func bindViewModel() {
        viewModel.selectedColorObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, color in owner.imageAnalysisView.displaySelectedColor(color) }
            .disposed(by: disposeBag)

        viewModel.selectedImageObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, image in
                owner.selectedImageForColorPicking = image
                owner.imageAnalysisView.displaySelectedImage(image)
                owner.navigationItem.rightBarButtonItems = [owner.historyBarButtonItem, owner.imageColorPickerBarButtonItem]
            }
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

extension ImageAnalysisViewController {

    @objc private func didTapHistory() {
        let historyViewController = ImageAnalysisHistoryViewController()
        historyViewController.onApplyRecord = { [weak self] record in
            self?.viewModel.apply(historyRecord: record)
            self?.navigationController?.popViewController(animated: true)
        }
        historyViewController.onReanalyzeRecord = { [weak self] record in
            guard let self, let image = record.image else { return }
            self.viewModel.analyze(
                image: image,
                method: App.account.controlFunctionResult.analysisColorAlgorithm,
                updatingHistoryRecordID: record.id
            )
            self.navigationController?.popViewController(animated: true)
        }
        navigationController?.pushViewController(historyViewController, animated: true)
    }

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

    func imageAnalysisViewDidTapImportPhoto(_ imageAnalysisView: ImageAnalysisView) {
        presentPhotoPicker()
    }

    func imageAnalysisViewDidTapCapturePhoto(_ imageAnalysisView: ImageAnalysisView) {
        requestCameraPermissionWith { [weak self] in
            self?.presentCameraPicker()
        }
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
