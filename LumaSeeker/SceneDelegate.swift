//
//  SceneDelegate.swift
//  Temp
//
//  Created by Howard-Zjun on 2026/8/24.
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?


    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        // Use this method to optionally configure and attach the UIWindow `window` to the provided UIWindowScene `scene`.
        // If using a storyboard, the `window` property will automatically be initialized and attached to the scene.
        // This delegate does not imply the connecting scene or session are new (see `application:configurationForConnectingSceneSession` instead).
        guard let windowScene = (scene as? UIWindowScene) else { return }
        window = .init(windowScene: windowScene)
        window?.backgroundColor = .systemBackground
        setWindowRootController()
        window?.makeKeyAndVisible()
        handleSharedImageURL(connectionOptions.urlContexts.first?.url)
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        // Called when the scene has moved from an inactive state to an active state.
        // Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
    }

    func sceneWillResignActive(_ scene: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (ex. an incoming phone call).
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        // Called as the scene transitions from the background to the foreground.
        // Use this method to undo the changes made on entering the background.
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        // Called as the scene transitions from the foreground to the background.
        // Use this method to save data, release shared resources, and store enough scene-specific state information
        // to restore the scene back to its current state.
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        handleSharedImageURL(URLContexts.first?.url)
    }


}

extension SceneDelegate {

    func setWindowRootController() {
        window?.rootViewController = HomeViewController()
    }

}

extension SceneDelegate {

    private func handleSharedImageURL(_ url: URL?) {
        guard let url,
              url.scheme == "lumaseeker",
              url.host == "analyze-shared-image",
              let fileName = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?
                .first(where: { $0.name == "fileName" })?
                .value,
              fileName == URL(fileURLWithPath: fileName).lastPathComponent,
              let image = loadSharedImage(fileName: fileName),
              let homeViewController = window?.rootViewController as? HomeViewController,
              let navigationController = homeViewController.viewControllers?.first as? UINavigationController,
              let imageAnalysisViewController = navigationController.viewControllers.first as? ImageAnalysisViewController else {
            return
        }

        homeViewController.selectedIndex = 0
        navigationController.popToRootViewController(animated: false)
        imageAnalysisViewController.loadViewIfNeeded()
        imageAnalysisViewController.analyzeSharedImage(image)
    }

    private func loadSharedImage(fileName: String) -> UIImage? {
        guard let containerURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: "group.com.ZJExplore.LumaSeeker"
        ) else {
            return nil
        }

        let fileURL = containerURL
            .appendingPathComponent("SharedImages", isDirectory: true)
            .appendingPathComponent(fileName)
        defer { try? FileManager.default.removeItem(at: fileURL) }

        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return UIImage(data: data)
    }
}
