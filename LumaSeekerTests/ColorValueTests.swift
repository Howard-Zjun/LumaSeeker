import XCTest
@testable import LumaSeeker

@MainActor
final class ColorValueTests: XCTestCase {
    // RGB 分量限制在 0～255，范围内的值保持不变。
    func testRGBClampsComponents() {
        let value = RGBColorValue(red: -1, green: 256, blue: 128)
        XCTAssertEqual(value.red, 0)
        XCTAssertEqual(value.green, 255)
        XCTAssertEqual(value.blue, 128)
    }

    // 色相限制在 0～360，饱和度和亮度限制在 0～100。
    func testHSBClampsComponents() {
        XCTAssertEqual(HSBColorValue(hue: -1, saturation: 101, brightness: -1), HSBColorValue(hue: 0, saturation: 100, brightness: 0))
        XCTAssertEqual(HSBColorValue(hue: 361, saturation: -1, brightness: 101), HSBColorValue(hue: 360, saturation: 0, brightness: 100))
    }

    // 六个标准色覆盖色相转换的全部扇区。
    func testHSBConvertsStandardColorsToRGB() {
        let cases: [(Int, RGBColorValue)] = [
            (0, RGBColorValue(red: 255, green: 0, blue: 0)),
            (60, RGBColorValue(red: 255, green: 255, blue: 0)),
            (120, RGBColorValue(red: 0, green: 255, blue: 0)),
            (180, RGBColorValue(red: 0, green: 255, blue: 255)),
            (240, RGBColorValue(red: 0, green: 0, blue: 255)),
            (300, RGBColorValue(red: 255, green: 0, blue: 255))
        ]
        for (hue, expected) in cases {
            XCTAssertEqual(HSBColorValue(hue: hue, saturation: 100, brightness: 100).rgbColorValue, expected, "hue=\(hue)")
            XCTAssertEqual(expected.hsbColorValue, HSBColorValue(hue: hue, saturation: 100, brightness: 100))
        }
    }

    // 色相 360° 与 0° 对应同一红色。
    func testHueWrapsAt360Degrees() {
        XCTAssertEqual(HSBColorValue(hue: 360, saturation: 100, brightness: 100).rgbColorValue, RGBColorValue(red: 255, green: 0, blue: 0))
    }

    // 零饱和度产生灰阶，零亮度产生黑色。
    func testAchromaticColors() {
        XCTAssertEqual(HSBColorValue(hue: 180, saturation: 0, brightness: 100).rgbColorValue, RGBColorValue(red: 255, green: 255, blue: 255))
        XCTAssertEqual(HSBColorValue(hue: 180, saturation: 100, brightness: 0).rgbColorValue, RGBColorValue(red: 0, green: 0, blue: 0))
        XCTAssertEqual(RGBColorValue(red: 128, green: 128, blue: 128).hsbColorValue, HSBColorValue(hue: 0, saturation: 0, brightness: 50))
        XCTAssertEqual(RGBColorValue(red: 0, green: 0, blue: 0).hsbColorValue, HSBColorValue(hue: 0, saturation: 0, brightness: 0))
    }

    // 色相扇区内部的颜色也应正确转换。
    func testIntermediateHue() {
        XCTAssertEqual(HSBColorValue(hue: 30, saturation: 100, brightness: 100).rgbColorValue, RGBColorValue(red: 255, green: 127, blue: 0))
    }

    // HEX 使用大写并补齐每个分量的两位字符。
    func testColorTextFormatting() {
        let rgb = RGBColorValue(red: 0, green: 15, blue: 255)
        XCTAssertEqual(rgb.hexText, "#000FFF")
        XCTAssertEqual(rgb.rgbText, "RGB(0, 15, 255)")
        XCTAssertEqual(HSBColorValue(hue: 120, saturation: 50, brightness: 80).hsbText, "HSB(120°, 50%, 80%)")
    }

    // 编码只保存 RGB 字段，解码后保留原值。
    func testRGBEncodingRoundTrip() throws {
        let value = RGBColorValue(red: 12, green: 34, blue: 56)
        let data = try JSONEncoder().encode(value)
        let fields = try JSONDecoder().decode([String: Int].self, from: data)
        XCTAssertEqual(fields, ["red": 12, "green": 34, "blue": 56])
        XCTAssertEqual(try JSONDecoder().decode(RGBColorValue.self, from: data), value)
    }

    // 从 RGB JSON 解码时同样限制数值范围。
    func testRGBDecodingClampsComponents() throws {
        let data = Data(#"{"red":-1,"green":256,"blue":128}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(RGBColorValue.self, from: data), RGBColorValue(red: 0, green: 255, blue: 128))
    }

    // 兼容以整数角度和百分比保存的旧 HSB 数据。
    func testDecodesLegacyIntegerHSB() throws {
        let data = Data(#"{"hue":120,"saturation":100,"brightness":100}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(RGBColorValue.self, from: data), RGBColorValue(red: 0, green: 255, blue: 0))
    }

    // 兼容以 0～1 小数保存的旧 HSB 数据。
    func testDecodesLegacyNormalizedHSB() throws {
        let data = Data(#"{"hue":0.5,"saturation":1.0,"brightness":1.0}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(RGBColorValue.self, from: data), RGBColorValue(red: 0, green: 255, blue: 255))
    }

    // 同时存在两种格式时，优先读取 RGB 字段。
    func testDecodingPrefersRGBOverLegacyHSB() throws {
        let data = Data(#"{"red":255,"green":0,"blue":0,"hue":120,"saturation":100,"brightness":100}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(RGBColorValue.self, from: data), RGBColorValue(red: 255, green: 0, blue: 0))
    }

    // 字段缺失或类型错误时抛出解码错误，不静默生成颜色。
    func testInvalidColorDataThrows() {
        for json in [#"{"red":12}"#, #"{"hue":"invalid","saturation":1,"brightness":1}"#] {
            XCTAssertThrowsError(try JSONDecoder().decode(RGBColorValue.self, from: Data(json.utf8)))
        }
    }
}
