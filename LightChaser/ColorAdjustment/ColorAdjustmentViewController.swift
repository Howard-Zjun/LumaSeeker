//
//  ColorAdjustmentViewController.swift
//  LightChaser
//

import RxSwift
import UIKit
import RxCocoa

final class ColorAdjustmentViewController: UIViewController {

    private let viewModel = ColorAdjustmentViewModel()
    
    private let colorAdjustmentView = ColorAdjustmentView()
    
    private let disposeBag = DisposeBag()

    override func loadView() {
        view = colorAdjustmentView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        bindViewModel()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    private func bindViewModel() {
        colorAdjustmentView.saveColorTapObservable
            .bind(with: self) { owner, color in
                NotificationCenter.default.post(name: .saveColor, object: nil, userInfo: ["colorValue" : color])
                owner.tabBarController?.selectedIndex = 0
            }
            .disposed(by: disposeBag)
        NotificationCenter.default.addObserver(forName: .setColorToEdit, object: nil, queue: .main) { [weak self] notification in
            guard let self else { return }
            guard let colorValue = notification.userInfo?["colorValue"] as? ColorValue else { return }
            colorAdjustmentView.displayColor(colorValue)
        }
    }
}
