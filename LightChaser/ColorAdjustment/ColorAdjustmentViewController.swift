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

    override func loadView() {
        view = colorAdjustmentView
        colorAdjustmentView.delegate = self
        colorAdjustmentView.setHistoryDataSource(self)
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
        guard let setColorToEditObserver else { return }
        NotificationCenter.default.removeObserver(setColorToEditObserver)
    }

    private func bindViewModel() {
        viewModel.colorEditHistoryObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, _ in owner.colorAdjustmentView.reloadHistory() }
            .disposed(by: disposeBag)

        setColorToEditObserver = NotificationCenter.default.addObserver(
            forName: .setColorToEdit,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let color = notification.userInfo?["colorValue"] as? ColorValue else { return }
            self?.colorAdjustmentView.displayColor(color)
        }
    }
}

extension ColorAdjustmentViewController: ColorAdjustmentViewDelegate {

    func colorAdjustmentView(_ colorAdjustmentView: ColorAdjustmentView, didTapSaveColor color: ColorValue) {
        viewModel.save(color)
        tabBarController?.selectedIndex = 0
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
        guard let color = viewModel.colorEditHistory(at: indexPath.item) else { return cell }
        cell.contentView.backgroundColor = color.color
        cell.contentView.layer.cornerRadius = 10
        cell.contentView.layer.borderWidth = 1
        cell.contentView.layer.borderColor = UIColor.separator.cgColor
        cell.accessibilityLabel = "\(color.rgbText) \(color.hexText)"
        return cell
    }
}
