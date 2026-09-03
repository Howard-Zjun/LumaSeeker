//
//  Permission+Extension.swift
//  LumaSeeker
//
//  Created by Howard-Zjun on 2026/8/26.
//

import UIKit
import AVFoundation
import Photos
import MyBaseExtension

extension NSObject {
    
    func toSetting(title: String, message: String) {
        let vc = UIAlertController(title: title, message: message, preferredStyle: .alert)
        let cancelAction = UIAlertAction(title: LocaleKeys.Permission.Settings.cancel, style: .cancel, handler: nil)
        let toSettingAction = UIAlertAction(title: LocaleKeys.Permission.Settings.open, style: .default) { action in
            if let url = URL(string: UIApplication.openSettingsURLString) {
                if UIApplication.shared.canOpenURL(url) {
                    UIApplication.shared.open(url)
                }
            }
        }
        vc.addAction(cancelAction)
        vc.addAction(toSettingAction)
        if let mKeyWindow {
            mKeyWindow.rootViewController?.present(vc, animated: true)
        }
    }
}

// MARK: - 相机权限
extension NSObject {
    
    /// 申请相机权限
    func requestCameraPremission(_ block: @escaping ((AVAuthorizationStatus) -> Void)) {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        
        if status == .notDetermined {
            AVCaptureDevice.requestAccess(for: .video) { _ in
                DispatchQueue.main.async {
                    self.requestCameraPremission(block)
                }
            }
        } else if status == .authorized {
            block(.authorized)
        } else if status == .denied {
            block(.denied)
        } else if status == .restricted {
            block(.restricted)
        }
    }
    
    /// 申请相机权限带成功回调
    func requestCameraPermissionWith(successBlock: @escaping (() -> Void)) {
        let firstRequest = AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined
        
        requestCameraPremission { [weak self] status in
            if status == .authorized {
                successBlock()
            } else if !firstRequest {
                self?.toSetting(
                    title: LocaleKeys.Permission.Camera.Denied.title,
                    message: LocaleKeys.Permission.Camera.Denied.message
                )
            }
        }
    }

}
