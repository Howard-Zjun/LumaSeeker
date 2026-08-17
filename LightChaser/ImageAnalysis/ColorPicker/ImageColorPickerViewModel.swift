//
//  ImageColorPickerViewModel.swift
//  LightChaser
//

import RxCocoa
import RxSwift
import UIKit

final class ImageColorPickerViewModel {

    enum SampleSize: Int, CaseIterable {
        case one = 1
        case three = 3
        case five = 5
        case seven = 7
    }

    struct ColorPickingResult {
        let previewImage: UIImage
        let color: UIColor
        let rgbText: String
        let hexText: String
    }

    private let resultRelay = BehaviorRelay<ColorPickingResult?>(value: nil)
    var resultObservable: Observable<ColorPickingResult> { resultRelay.compactMap { $0 }.asObservable() }

    private var sourceImage: CGImage?
    private var sourceSize = CGSize.zero
    private var sampleSize: SampleSize = .five

    func update(image: UIImage) {
        guard let normalizedImage = image.normalizedCGImage() else { return }
        sourceImage = normalizedImage
        sourceSize = CGSize(width: CGFloat(normalizedImage.width), height: CGFloat(normalizedImage.height))
        updateSelection(at: CGPoint(x: sourceSize.width / 2, y: sourceSize.height / 2))
    }

    func update(sampleSize: SampleSize, at imagePoint: CGPoint) {
        self.sampleSize = sampleSize
        updateSelection(at: imagePoint)
    }

    func updateSelection(at imagePoint: CGPoint) {
        guard let sourceImage,
              let sampleImage = sampleImage(from: sourceImage, centeredAt: imagePoint),
              let color = averageColor(from: sampleImage) else {
            return
        }

        guard let previewImage = makePreviewImage(from: sourceImage, centeredAt: imagePoint) else { return }
        let red = Int((color.red * 255).rounded())
        let green = Int((color.green * 255).rounded())
        let blue = Int((color.blue * 255).rounded())
        resultRelay.accept(ColorPickingResult(
            previewImage: previewImage,
            color: UIColor(red: color.red, green: color.green, blue: color.blue, alpha: 1),
            rgbText: "RGB(\(red), \(green), \(blue))",
            hexText: String(format: "#%02X%02X%02X", red, green, blue)
        ))
    }

    private func sampleImage(from image: CGImage, centeredAt point: CGPoint) -> CGImage? {
        let side = sampleSize.rawValue
        let halfSide = side / 2
        let maxX = max(image.width - side, 0)
        let maxY = max(image.height - side, 0)
        let x = min(max(Int(point.x.rounded()) - halfSide, 0), maxX)
        let y = min(max(Int(point.y.rounded()) - halfSide, 0), maxY)
        return image.cropping(to: CGRect(
            x: CGFloat(x),
            y: CGFloat(y),
            width: CGFloat(min(side, image.width)),
            height: CGFloat(min(side, image.height))
        ))
    }

    private func makePreviewImage(from image: CGImage, centeredAt point: CGPoint) -> UIImage? {
        let previewSide = min(100, min(image.width, image.height))
        let halfSide = previewSide / 2
        let maxX = max(image.width - previewSide, 0)
        let maxY = max(image.height - previewSide, 0)
        let x = min(max(Int(point.x.rounded()) - halfSide, 0), maxX)
        let y = min(max(Int(point.y.rounded()) - halfSide, 0), maxY)
        guard let croppedImage = image.cropping(to: CGRect(
            x: CGFloat(x),
            y: CGFloat(y),
            width: CGFloat(previewSide),
            height: CGFloat(previewSide)
        )) else {
            return nil
        }
        return UIImage(cgImage: croppedImage)
    }

    private func averageColor(from image: CGImage) -> (red: CGFloat, green: CGFloat, blue: CGFloat)? {
        let bytesPerPixel = 4
        let bytesPerRow = image.width * bytesPerPixel
        var pixels = [UInt8](repeating: 0, count: image.height * bytesPerRow)
        guard let context = CGContext(
            data: &pixels,
            width: image.width,
            height: image.height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        ) else {
            return nil
        }
        context.draw(image, in: CGRect(x: 0, y: 0, width: CGFloat(image.width), height: CGFloat(image.height)))

        var redTotal = 0
        var greenTotal = 0
        var blueTotal = 0
        var pixelCount = 0
        for index in stride(from: 0, to: pixels.count, by: bytesPerPixel) {
            guard pixels[index + 3] > 0 else { continue }
            redTotal += Int(pixels[index])
            greenTotal += Int(pixels[index + 1])
            blueTotal += Int(pixels[index + 2])
            pixelCount += 1
        }
        guard pixelCount > 0 else { return nil }
        return (
            CGFloat(redTotal) / CGFloat(pixelCount * 255),
            CGFloat(greenTotal) / CGFloat(pixelCount * 255),
            CGFloat(blueTotal) / CGFloat(pixelCount * 255)
        )
    }
}

private extension UIImage {

    func normalizedCGImage() -> CGImage? {
        guard let cgImage else { return nil }
        guard imageOrientation != .up else { return cgImage }

        let size = CGSize(width: CGFloat(cgImage.width), height: CGFloat(cgImage.height))
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in draw(in: CGRect(origin: .zero, size: size)) }.cgImage
    }
}
