//
//  ColorAdjustmentViewController.swift
//  LightChaser
//

import RxSwift
import UIKit
import RxCocoa
import MyBaseExtension

final class ColorAdjustmentViewController: UIViewController {

    private let viewModel = ColorAdjustmentViewModel()

    private let colorAdjustmentView = ColorAdjustmentView()

    private let disposeBag = DisposeBag()
    private var setColorToEditObserver: NSObjectProtocol?
    private var highlightSavedColorObserver: NSObjectProtocol?

    override func loadView() {
        view = colorAdjustmentView
        colorAdjustmentView.delegate = self
        colorAdjustmentView.setHistoryDataSource(self)
        colorAdjustmentView.setHistoryDelegate(self)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        bindViewModel()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    deinit {
        if let setColorToEditObserver {
            NotificationCenter.default.removeObserver(setColorToEditObserver)
        }
        if let highlightSavedColorObserver {
            NotificationCenter.default.removeObserver(highlightSavedColorObserver)
        }
    }

    private func bindViewModel() {
        viewModel.colorEditHistoryObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, _ in owner.colorAdjustmentView.reloadHistory() }
            .disposed(by: disposeBag)

        colorAdjustmentView.inputRequestObservable
            .observe(on: MainScheduler.instance)
            .subscribe(with: self) { owner, request in
                owner.presentValueInput(for: request)
            }
            .disposed(by: disposeBag)

        setColorToEditObserver = NotificationCenter.default.addObserver(
            forName: .setColorToEdit,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let color = notification.userInfo?["colorValue"] as? ColorValue else { return }
            self?.colorAdjustmentView.displayColor(color)
        }

        highlightSavedColorObserver = NotificationCenter.default.addObserver(
            forName: .highlightSavedColor,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.colorAdjustmentView.highlightHistoryItem(at: 0)
        }
    }
}

private extension ColorAdjustmentViewController {

    func presentValueInput(for request: ColorValueInputRequest) {
        let inputViewController = ColorValueInputViewController(
            title: request.title,
            initialValue: request.initialValue,
            minimumValue: request.minimumValue,
            maximumValue: request.maximumValue
        )
        inputViewController.onConfirm = request.onConfirm
        present(inputViewController, animated: true)
    }
}

extension ColorAdjustmentViewController: ColorAdjustmentViewDelegate {

    func colorAdjustmentView(_ colorAdjustmentView: ColorAdjustmentView, didTapSaveColor color: ColorValue) {
        viewModel.save(color)
    }

    func colorAdjustmentView(_ colorAdjustmentView: ColorAdjustmentView, didDeleteHistoryAt index: Int) {
        viewModel.deleteColorEditHistory(at: index)
    }
}

extension ColorAdjustmentViewController: UICollectionViewDataSource {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        viewModel.colorEditHistoryCount
    }

    func collectionView(
        _ collectionView: UICollectionView,
        cellForItemAt indexPath: IndexPath
    ) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "HistoryColorCell", for: indexPath)
        cell.isHidden = false
        guard let color = viewModel.colorEditHistory(at: indexPath.item) else { return cell }
        cell.contentView.backgroundColor = color.color
        cell.contentView.layer.cornerRadius = 10
        cell.contentView.layer.borderWidth = 1
        cell.contentView.layer.borderColor = UIColor.separator.cgColor
        cell.accessibilityLabel = "\(color.rgbText) \(color.hexText)"
        return cell
    }
}

extension ColorAdjustmentViewController: UICollectionViewDelegate {

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let color = viewModel.colorEditHistory(at: indexPath.item) else { return }
        colorAdjustmentView.displayColor(color)
    }
}
