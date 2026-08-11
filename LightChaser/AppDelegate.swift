//
//  AppDelegate.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/11.
//

import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.backgroundColor = .systemBackground
        setWindowRootController(launchOptions: launchOptions)
        window?.makeKeyAndVisible()
        return true
    }
}

extension AppDelegate {
    
    func setWindowRootController(launchOptions: [UIApplication.LaunchOptionsKey: Any]?) {
        window?.rootViewController = HomeViewController()
    }
}
