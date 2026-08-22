//
//  UIImage+Extension.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/23.
//

import UIKit

extension UIImage {

    var normalizedPixelSize: CGSize {
        guard let cgImage else { return size }
        switch imageOrientation {
        case .left, .leftMirrored, .right, .rightMirrored:
            return CGSize(width: CGFloat(cgImage.height), height: CGFloat(cgImage.width))
        default:
            return CGSize(width: CGFloat(cgImage.width), height: CGFloat(cgImage.height))
        }
    }
}
