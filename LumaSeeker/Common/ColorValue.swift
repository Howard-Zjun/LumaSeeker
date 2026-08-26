//
//  ColorValue.swift
//  LightChaser
//

import UIKit

protocol ColorValue {

    var hue: Int { get }
    var saturation: Int { get }
    var brightness: Int { get }
    var red: Int { get }
    var green: Int { get }
    var blue: Int { get }
}

struct HSBColorValue: ColorValue, Equatable {

    let hue: Int
    let saturation: Int
    let brightness: Int

    var red: Int { ColorConversion.rgb(fromHue: hue, saturation: saturation, brightness: brightness).red }
    var green: Int { ColorConversion.rgb(fromHue: hue, saturation: saturation, brightness: brightness).green }
    var blue: Int { ColorConversion.rgb(fromHue: hue, saturation: saturation, brightness: brightness).blue }

    init(hue: Int, saturation: Int, brightness: Int) {
        self.hue = hue.clamp0_360
        self.saturation = saturation.clamp0_100
        self.brightness = brightness.clamp0_100
    }
}

struct RGBColorValue: ColorValue, Codable, Equatable {

    let red: Int
    let green: Int
    let blue: Int

    var hue: Int { ColorConversion.hsb(fromRed: red, green: green, blue: blue).hue }
    var saturation: Int { ColorConversion.hsb(fromRed: red, green: green, blue: blue).saturation }
    var brightness: Int { ColorConversion.hsb(fromRed: red, green: green, blue: blue).brightness }

    init(red: Int, green: Int, blue: Int) {
        self.red = red.clamp0_255
        self.green = green.clamp0_255
        self.blue = blue.clamp0_255
    }

    init(hsbColorValue: HSBColorValue) {
        self.init(red: hsbColorValue.red, green: hsbColorValue.green, blue: hsbColorValue.blue)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let red = try? container.decode(Int.self, forKey: .red),
           let green = try? container.decode(Int.self, forKey: .green),
           let blue = try? container.decode(Int.self, forKey: .blue) {
            self.init(red: red, green: green, blue: blue)
            return
        }

        if let hue = try? container.decode(Int.self, forKey: .hue),
           let saturation = try? container.decode(Int.self, forKey: .saturation),
           let brightness = try? container.decode(Int.self, forKey: .brightness) {
            self.init(hsbColorValue: HSBColorValue(hue: hue, saturation: saturation, brightness: brightness))
            return
        }

        self.init(hsbColorValue: HSBColorValue(
            hue: Int(try container.decode(CGFloat.self, forKey: .hue) * 360),
            saturation: Int(try container.decode(CGFloat.self, forKey: .saturation) * 100),
            brightness: Int(try container.decode(CGFloat.self, forKey: .brightness) * 100)
        ))
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(red, forKey: .red)
        try container.encode(green, forKey: .green)
        try container.encode(blue, forKey: .blue)
    }

    private enum CodingKeys: String, CodingKey {
        case hue
        case saturation
        case brightness
        case red
        case green
        case blue
    }
}

extension ColorValue {

    var color: UIColor {
        UIColor(red: CGFloat(red) / 255, green: CGFloat(green) / 255, blue: CGFloat(blue) / 255, alpha: 1)
    }

    var hsbColorValue: HSBColorValue {
        guard let ret = self as? HSBColorValue else {
            return HSBColorValue(hue: hue, saturation: saturation, brightness: brightness)
        }
        return ret
    }

    var rgbColorValue: RGBColorValue {
        guard let ret = self as? RGBColorValue else {
            return RGBColorValue(red: red, green: green, blue: blue)
        }
        return ret
    }

    var rgbText: String { "RGB(\(red), \(green), \(blue))" }

    var hexText: String { String(format: "#%02X%02X%02X", red, green, blue) }

    var hsbText: String { "HSB(\(hue)°, \(saturation)%, \(brightness)%)" }
}

private enum ColorConversion {

    static func hsb(fromRed red: Int, green: Int, blue: Int) -> (hue: Int, saturation: Int, brightness: Int) {
        let maximum = max(red, green, blue)
        let minimum = min(red, green, blue)
        let difference = maximum - minimum

        guard difference > 0 else { return (0, 0, Int(CGFloat(maximum) / 255 * 100)) }

        let hue: Int
        if maximum == red {
            hue = Int(60 * (CGFloat(green - blue) / CGFloat(difference)))
        } else if maximum == green {
            hue = Int(60 * (CGFloat(blue - red) / CGFloat(difference) + 2))
        } else {
            hue = Int(60 * (CGFloat(red - green) / CGFloat(difference) + 4))
        }

        return (
            hue < 0 ? hue + 360 : hue,
            Int(CGFloat(difference) / CGFloat(maximum) * 100),
            Int(CGFloat(maximum) / 255 * 100)
        )
    }

    static func rgb(fromHue hue: Int, saturation: Int, brightness: Int) -> (red: Int, green: Int, blue: Int) {
        let normalizedHue = hue.clamp0_360
        let normalizedSaturation = CGFloat(saturation.clamp0_100) / 100
        let normalizedBrightness = CGFloat(brightness.clamp0_100) / 100
        let sector = normalizedHue / 60 % 6
        let fraction = CGFloat(normalizedHue) / 60 - CGFloat(normalizedHue / 60)
        let value = normalizedBrightness * 255
        let p = value * (1 - normalizedSaturation)
        let q = value * (1 - fraction * normalizedSaturation)
        let t = value * (1 - (1 - fraction) * normalizedSaturation)

        let components: (CGFloat, CGFloat, CGFloat)
        switch sector {
        case 0: components = (value, t, p)
        case 1: components = (q, value, p)
        case 2: components = (p, value, t)
        case 3: components = (p, q, value)
        case 4: components = (t, p, value)
        default: components = (value, p, q)
        }

        return (Int(components.0), Int(components.1), Int(components.2))
    }
}
