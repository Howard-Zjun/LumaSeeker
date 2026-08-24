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

    func normalizedImage() -> UIImage? {
        guard cgImage != nil else { return nil }
        guard imageOrientation != .up else { return self }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: normalizedPixelSize, format: format)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: normalizedPixelSize))
        }
    }
}
