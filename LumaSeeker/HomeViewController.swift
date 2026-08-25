//
//  HomeViewController.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/11.
//

import UIKit

final class HomeViewController: UITabBarController {

    override func viewDidLoad() {
        super.viewDidLoad()
        configureTabBarAppearance()
        configureTabs()
    }

    private func configureTabBarAppearance() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = .mainBackground

        let itemAppearance = appearance.stackedLayoutAppearance
        itemAppearance.selected.iconColor = .tabBarSelectedItemColor
        itemAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor.tabBarSelectedItemColor]
        itemAppearance.normal.iconColor = .tabBarUnselectedItemColor
        itemAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor.tabBarUnselectedItemColor]

        tabBar.standardAppearance = appearance
        tabBar.scrollEdgeAppearance = appearance
    }

    private func configureTabs() {
        viewControllers = [
            makeNavigationController(
                rootViewController: ImageAnalysisViewController(),
                title: NSLocalizedString("tab.imageAnalysis", comment: "Image analysis tab title"),
                imageName: "photo.on.rectangle.angled"
            ),
            makeNavigationController(
                rootViewController: ColorAdjustmentViewController(),
                title: NSLocalizedString("tab.colorAdjustment", comment: "Color adjustment tab title"),
                imageName: "slider.horizontal.3"
            ),
            makeNavigationController(
                rootViewController: SettingsViewController(),
                title: NSLocalizedString("tab.settings", comment: "Settings tab title"),
                imageName: "gearshape"
            )
        ]
    }

    private func makeNavigationController(
        rootViewController: UIViewController,
        title: String,
        imageName: String
    ) -> UINavigationController {
        let navigationController = UINavigationController(rootViewController: rootViewController)
        navigationController.tabBarItem = UITabBarItem(
            title: title,
            image: UIImage(systemName: imageName),
            selectedImage: nil
        )
        return navigationController
    }
}
