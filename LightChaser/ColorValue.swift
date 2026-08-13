//
//  ColorValue.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/13.
//

import UIKit

struct ColorValue: Codable {

    let hue: CGFloat
    let saturation: CGFloat
    let brightness: CGFloat

    var color: UIColor {
        UIColor(hue: hue, saturation: saturation, brightness: brightness, alpha: 1)
    }

    init(hue: CGFloat, saturation: CGFloat, brightness: CGFloat) {
        self.hue = hue.clamp0_1
        self.saturation = saturation.clamp0_1
        self.brightness = brightness.clamp0_1
    }

    init(red: Int, green: Int, blue: Int) {
        self.init(rgbValue: RGBSlidersView.RGBValue(red: red, green: green, blue: blue, brightness: 1))
    }

    init(color: UIColor) {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        guard color.getRed(&red, green: &green, blue: &blue, alpha: nil) else {
            self.init(red: 128, green: 128, blue: 128)
            return
        }
        self.init(
            red: Int((red * 255).rounded()),
            green: Int((green * 255).rounded()),
            blue: Int((blue * 255).rounded())
        )
    }

    init(rgbValue: RGBSlidersView.RGBValue) {
        let color = UIColor(
            red: CGFloat(rgbValue.red.clamp0_255) / 255,
            green: CGFloat(rgbValue.green.clamp0_255) / 255,
            blue: CGFloat(rgbValue.blue.clamp0_255) / 255,
            alpha: 1
        )

        var convertedHue: CGFloat = 0
        var convertedSaturation: CGFloat = 0
        var ignoredBrightness: CGFloat = 0
        var alpha: CGFloat = 0
        color.getHue(
            &convertedHue,
            saturation: &convertedSaturation,
            brightness: &ignoredBrightness,
            alpha: &alpha
        )

        hue = convertedHue
        saturation = convertedSaturation
        brightness = rgbValue.brightness.clamp0_1
    }
}

extension ColorValue {

    var colorWheelValue: ColorWheelView.ColorWheelValue {
        return ColorWheelView.ColorWheelValue(
            hue: hue,
            saturation: saturation,
            brightness: brightness
        )
    }

    var colorBoxValue: ColorBoxView.ColorBoxValue {
        return ColorBoxView.ColorBoxValue(
            hue: hue,
            saturation: saturation,
            brightness: brightness
        )
    }

    var rgbValue0_1: (red: CGFloat, green: CGFloat, blue: CGFloat, brightness: CGFloat)  {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return (red, green, blue, brightness)
    }

    var rgbValue0_255: RGBSlidersView.RGBValue {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return RGBSlidersView.RGBValue(
            red: Int((red * 255).rounded()),
            green: Int((green * 255).rounded()),
            blue: Int((blue * 255).rounded()),
            brightness: brightness
        )
    }

    var rgbText: String {
        let value = rgbValue0_255
        return "RGB(\(value.red), \(value.green), \(value.blue))"
    }

    var hexText: String {
        let value = rgbValue0_255
        return String(format: "#%02X%02X%02X", value.red, value.green, value.blue)
    }
}
