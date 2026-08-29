//
//  Colors.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/11.
//

import UIKit
import MyBaseExtension

extension UIColor {
    // Add semantic color tokens here; keep their raw hex values in the private extension below.
    static let mainBackground = hex_E6E6E6_100
    static let titleTextColor = hex_000000_100
    static let detailTextColor = hex_000000_060
    static let confirmationButtonColor = UIColor.systemBlue
    static let warningTextColor = UIColor.systemRed
    static let tabBarSelectedItemColor = hex_000000_080
    static let tabBarUnselectedItemColor = hex_000000_050
    static let loadBackground = hex_000000_050
    static let contentBackground = UIColor.secondarySystemBackground
}

private extension UIColor {
    static let hex_E6E6E6_100 = UIColor(hex: 0xE6E6E6)
    static let hex_000000_100 = UIColor(hex: 0x000000)
    static let hex_000000_090 = UIColor(hex: 0x000000, a: 0.9)
    static let hex_000000_080 = UIColor(hex: 0x000000, a: 0.8)
    static let hex_000000_070 = UIColor(hex: 0x000000, a: 0.7)
    static let hex_000000_060 = UIColor(hex: 0x000000, a: 0.6)
    static let hex_000000_050 = UIColor(hex: 0x000000, a: 0.5)
    static let hex_000000_040 = UIColor(hex: 0x000000, a: 0.4)
    static let hex_000000_030 = UIColor(hex: 0x000000, a: 0.3)
    static let hex_000000_020 = UIColor(hex: 0x000000, a: 0.2)
    static let hex_000000_010 = UIColor(hex: 0x000000, a: 0.1)
}
