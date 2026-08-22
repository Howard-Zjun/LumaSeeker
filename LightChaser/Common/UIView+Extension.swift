//
//  UIView+Extension.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/23.
//

import UIKit

private enum SpotlightHighlightLayout {
    static let overlayTag = 9_230_823
}

extension UIView {

    func showSpotlightHighlight(
        around targetView: UIView,
        inset: CGFloat = 10,
        cornerRadius: CGFloat = 14,
        flashCount: Float = 2,
        duration: TimeInterval = 1.8
    ) {
        subviews
            .filter { $0.tag == SpotlightHighlightLayout.overlayTag }
            .forEach { $0.removeFromSuperview() }

        let overlayView = UIView(frame: bounds)
        overlayView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        overlayView.tag = SpotlightHighlightLayout.overlayTag
        overlayView.isUserInteractionEnabled = false

        let targetRect = targetView.convert(targetView.bounds, to: self).insetBy(dx: -inset, dy: -inset)
        let spotlightPath = UIBezierPath(rect: overlayView.bounds)
        spotlightPath.append(UIBezierPath(roundedRect: targetRect, cornerRadius: cornerRadius))

        let maskLayer = CAShapeLayer()
        maskLayer.path = spotlightPath.cgPath
        maskLayer.fillRule = .evenOdd
        maskLayer.fillColor = UIColor.black.cgColor
        maskLayer.opacity = 0.4
        overlayView.layer.addSublayer(maskLayer)
        addSubview(overlayView)

        let flashAnimation = CABasicAnimation(keyPath: "opacity")
        flashAnimation.fromValue = 0.3
        flashAnimation.toValue = 0.65
        flashAnimation.duration = duration / TimeInterval(max(flashCount, 1) * 2)
        flashAnimation.autoreverses = true
        flashAnimation.repeatCount = flashCount
        maskLayer.add(flashAnimation, forKey: "spotlightHighlightFlash")

        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak overlayView] in
            overlayView?.removeFromSuperview()
        }
    }
}
