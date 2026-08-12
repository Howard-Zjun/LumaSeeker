//
//  ImageAnalysisViewModel.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/11.
//

import RxCocoa
import RxSwift
import UIKit

final class ImageAnalysisViewModel: NSObject {

    private let selectedImageRelay = PublishRelay<UIImage>()
    var selectedImageObservable: Observable<UIImage> { selectedImageRelay.asObservable() }
    
    private let activityRelay = PublishRelay<EventActivity<ImageAnalysisEvent>>()
    var activityObservable: Observable<EventActivity<ImageAnalysisEvent>> { activityRelay.asObservable() }

    enum ColorExtractionMethod {
        case fixedBuckets
        case kMeans
    }

    func analyze(image: UIImage, method: ColorExtractionMethod) {
        selectedImageRelay.accept(image)
        activityRelay.accept(.init(activity: .inProgress, event: .analyzing))

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let colors = self?.extractMainColors(from: image, method: method) ?? []
            let tendency = self?.makeColorTendency(from: colors) ?? "暂时无法判断这张照片的色彩倾向。"

            DispatchQueue.main.async { [weak self] in
                guard let self else { return }

                guard !colors.isEmpty else {
                    self.activityRelay.accept(EventActivity(activity: .failure, event: .failed))
                    return
                }

                let result = ImageAnalysisResult(mainColors: colors, colorTendency: tendency)
                self.activityRelay.accept(EventActivity(activity: .success, event: .completed(result)))
            }
        }
    }

    private func extractMainColors(from image: UIImage, method: ColorExtractionMethod) -> [UIColor] {
        let samples = makeColorSamples(from: image)

        switch method {
        case .fixedBuckets:
            return extractBucketColors(from: samples)
        case .kMeans:
            return extractKMeansColors(from: samples)
        }
    }

    private var sampleWidth: Int { 128 }
    private var sampleHeight: Int { 128 }
    
    private func makeColorSamples(from image: UIImage) -> [ColorSample] {
        guard let cgImage = image.cgImage else { return [] }

        let bytesPerPixel = 4
        let bytesPerRow = sampleWidth * bytesPerPixel
        var pixels = [UInt8](repeating: 0, count: sampleHeight * bytesPerRow)

        guard let context = CGContext(
            data: &pixels,
            width: sampleWidth,
            height: sampleHeight,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        ) else {
            return []
        }

        context.interpolationQuality = .medium
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: sampleWidth, height: sampleHeight))

        var samples: [ColorSample] = []
        samples.reserveCapacity(sampleWidth * sampleHeight)
        for pixelIndex in stride(from: 0, to: pixels.count, by: bytesPerPixel) {
            let red = pixels[pixelIndex]
            let green = pixels[pixelIndex + 1]
            let blue = pixels[pixelIndex + 2]
            let alpha = pixels[pixelIndex + 3]
            guard alpha > 0 else { continue }

            samples.append(ColorSample(red: red, green: green, blue: blue))
        }

        return samples
    }

    private func makeColorTendency(from colors: [UIColor]) -> String {
        let components = colors.compactMap { color -> (CGFloat, CGFloat, CGFloat)? in
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            guard color.getRed(&red, green: &green, blue: &blue, alpha: nil) else { return nil }
            return (red, green, blue)
        }

        guard !components.isEmpty else { return "暂时无法判断这张照片的色彩倾向。" }

        let count = CGFloat(components.count)
        let red = components.reduce(0) { $0 + $1.0 } / count
        let green = components.reduce(0) { $0 + $1.1 } / count
        let blue = components.reduce(0) { $0 + $1.2 } / count
        let brightness = (red + green + blue) / 3
        let saturation = max(red, green, blue) - min(red, green, blue)
        let temperature = red - blue

        let temperatureDescription: String
        if temperature > 0.12 {
            temperatureDescription = "偏暖"
        } else if temperature < -0.12 {
            temperatureDescription = "偏冷"
        } else {
            temperatureDescription = "中性"
        }

        let brightnessDescription = brightness > 0.65 ? "明亮" : brightness < 0.35 ? "偏暗" : "明暗均衡"
        let saturationDescription = saturation > 0.35 ? "饱和度较高" : "饱和度柔和"
        return "整体\(temperatureDescription)，\(brightnessDescription)，\(saturationDescription)。"
    }
}

private extension ImageAnalysisViewModel {
    
    func extractBucketColors(from samples: [ColorSample]) -> [UIColor] {
        var buckets: [ColorBucket: ColorAccumulator] = [:]
        for sample in samples {
            let bucket = ColorBucket(red: sample.red / 32, green: sample.green / 32, blue: sample.blue / 32)
            var accumulator = buckets[bucket, default: ColorAccumulator()]
            accumulator.append(sample)
            buckets[bucket] = accumulator
        }

        return buckets.values
            .sorted { $0.count > $1.count }
            .prefix(Account.maxLevelDisplayAnalysisColorMaxCount)
            .map(\.color)
    }
}

private extension ImageAnalysisViewModel {
    func extractKMeansColors(from samples: [ColorSample]) -> [UIColor] {
        let clusterCount = min(5, samples.count)
        guard clusterCount > 0 else { return [] }

        var centroids = makeInitialCentroids(from: samples, count: clusterCount)
        for _ in 0..<12 {
            var clusters = Array(repeating: ColorAccumulator(), count: centroids.count)

            for sample in samples {
                let nearestIndex = centroids.indices.min { firstIndex, secondIndex in
                    sample.squaredDistance(to: centroids[firstIndex]) < sample.squaredDistance(to: centroids[secondIndex])
                } ?? 0
                clusters[nearestIndex].append(sample)
            }

            let updatedCentroids = zip(clusters, centroids).map { cluster, currentCentroid in
                cluster.count > 0 ? cluster.averageSample : currentCentroid
            }
            let hasChanged = zip(centroids, updatedCentroids).contains { current, updated in
                current.squaredDistance(to: updated) > 1
            }
            centroids = updatedCentroids

            if !hasChanged {
                break
            }
        }

        var finalClusters = Array(repeating: ColorAccumulator(), count: centroids.count)
        for sample in samples {
            let nearestIndex = centroids.indices.min { firstIndex, secondIndex in
                sample.squaredDistance(to: centroids[firstIndex]) < sample.squaredDistance(to: centroids[secondIndex])
            } ?? 0
            finalClusters[nearestIndex].append(sample)
        }

        return finalClusters
            .filter { $0.count > 0 }
            .sorted { $0.count > $1.count }
            .map(\.color)
    }

    func makeInitialCentroids(from samples: [ColorSample], count: Int) -> [ColorSample] {
        var centroids = [samples[0]]

        while centroids.count < count {
            guard let nextCentroid = samples.max(by: { first, second in
                first.nearestSquaredDistance(to: centroids) < second.nearestSquaredDistance(to: centroids)
            }) else {
                break
            }
            centroids.append(nextCentroid)
        }

        return centroids
    }
}

extension ImageAnalysisViewModel {
    
    enum ImageAnalysisEvent: AsyncEvent {
        case analyzing
        case completed(ImageAnalysisResult)
        case failed
    }
    
    struct ImageAnalysisResult {
        let mainColors: [UIColor]
        let colorTendency: String
    }
}
private struct ColorBucket: Hashable {
    let red: UInt8
    let green: UInt8
    let blue: UInt8
}

private struct ColorSample {
    let red: UInt8
    let green: UInt8
    let blue: UInt8

    func squaredDistance(to other: ColorSample) -> Int {
        let redDifference = Int(red) - Int(other.red)
        let greenDifference = Int(green) - Int(other.green)
        let blueDifference = Int(blue) - Int(other.blue)
        return redDifference * redDifference + greenDifference * greenDifference + blueDifference * blueDifference
    }

    func nearestSquaredDistance(to centroids: [ColorSample]) -> Int {
        centroids.map { squaredDistance(to: $0) }.min() ?? 0
    }
}

private struct ColorAccumulator {
    private(set) var count = 0
    private var redTotal = 0
    private var greenTotal = 0
    private var blueTotal = 0

    mutating func append(_ sample: ColorSample) {
        count += 1
        redTotal += Int(sample.red)
        greenTotal += Int(sample.green)
        blueTotal += Int(sample.blue)
    }

    var averageSample: ColorSample {
        let divisor = max(count, 1)
        return ColorSample(
            red: UInt8(redTotal / divisor),
            green: UInt8(greenTotal / divisor),
            blue: UInt8(blueTotal / divisor)
        )
    }

    var color: UIColor {
        let sample = averageSample
        return UIColor(
            red: CGFloat(sample.red) / 255,
            green: CGFloat(sample.green) / 255,
            blue: CGFloat(sample.blue) / 255,
            alpha: 1
        )
    }
}
