//
//  Int+Extension.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/13.
//

import UIKit

extension Int {

    var clamp0_255: Int {
        Swift.min(Swift.max(self, 0), 255)
    }

    var clamp0_360: Int {
        Swift.min(Swift.max(self, 0), 360)
    }

    var clamp0_100: Int {
        Swift.min(Swift.max(self, 0), 100)
    }
}
