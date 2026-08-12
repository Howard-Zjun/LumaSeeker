//
//  CGFloat+Extension.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/13.
//

import CoreGraphics

extension CGFloat {

    var clamp0_1: CGFloat {
        Swift.min(Swift.max(self, 0), 1)
    }
}
