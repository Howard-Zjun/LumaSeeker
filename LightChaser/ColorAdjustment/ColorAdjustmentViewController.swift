//
//  ColorAdjustmentViewController.swift
//  LightChaser
//

import UIKit

final class ColorAdjustmentViewController: UIViewController {

    override func loadView() {
        view = ColorAdjustmentView()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "颜色调控"
    }
}
