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

    private let colorEditHistoryStore: ColorEditHistoryStore = .default
    private let imageAnalysisHistoryStore: ImageAnalysisHistoryStore = .default

    private let selectedImageRelay = PublishRelay<UIImage>()
    var selectedImageObservable: Observable<UIImage> { selectedImageRelay.asObservable() }

    private let analyzingColorResultRelay = BehaviorRelay<ImageAnalysisResult?>(value: nil)
    var analyzingColorResultObservable: Observable<ImageAnalysisResult> { analyzingColorResultRelay.compactMap { $0 }.asObservable() }

    private let eventRelay = PublishRelay<EventActivity<ImageAnalysisEvent>>()
    var eventObservable: Observable<EventActivity<ImageAnalysisEvent>> { eventRelay.asObservable() }

    private let selectedColorRelay = BehaviorRelay<ColorValue?>(value: nil)
    var selectedColorObservable: Observable<ColorValue> { selectedColorRelay.compactMap { $0 }.asObservable() }
    var selectedColor: ColorValue? { selectedColorRelay.value }

    var colorEditHistoryObservable: Observable<[ColorValue]> {
        colorEditHistoryStore.historyObservable.map { $0.map { $0 as ColorValue } }
    }

    enum ColorExtractionMethod {
        case fixedBuckets
        case kMeans
    }

    func setSelectedColor(_ color: ColorValue) {
        selectedColorRelay.accept(color)
    }

    func selectMainColor(at index: Int) {
        guard let result = analyzingColorResultRelay.value,
              result.mainColors.indices.contains(index) else {
            return
        }
        setSelectedColor(result.mainColors[index])
    }

    func appendHistoryEditColor(_ color: ColorValue) {
        colorEditHistoryStore.appendToFirst([color.rgbColorValue])
    }
}

extension ImageAnalysisViewModel {

    func analyze(image: UIImage, method: ColorExtractionMethod, updatingHistoryRecordID: UUID? = nil) {
        selectedImageRelay.accept(image)
        eventRelay.accept(.init(activity: .inProgress, event: .analyzing))

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let colors = self?.extractMainColors(from: image, method: method) ?? []

            DispatchQueue.main.async { [weak self] in
                guard let self else { return }

                guard !colors.isEmpty else {
                    self.eventRelay.accept(.init(activity: .failure, event: .analyzing))
                    return
                }

                self.setSelectedColor(colors[0])
                self.analyzingColorResultRelay.accept(ImageAnalysisResult(mainColors: colors))
                if let updatingHistoryRecordID {
                    self.imageAnalysisHistoryStore.replaceWithNewResultAtTop(
                        id: updatingHistoryRecordID,
                        image: image,
                        mainColors: colors
                    )
                } else {
                    self.imageAnalysisHistoryStore.append(image: image, mainColors: colors)
                }
                self.eventRelay.accept(.init(activity: .success, event: .analyzing))
            }
        }
    }

    func apply(historyRecord: ImageAnalysisHistoryRecord) {
        guard let image = historyRecord.image, !historyRecord.mainColors.isEmpty else { return }
        selectedImageRelay.accept(image)
        setSelectedColor(historyRecord.mainColors[0])
        analyzingColorResultRelay.accept(ImageAnalysisResult(mainColors: historyRecord.mainColors))
    }

    private func extractMainColors(from image: UIImage, method: ColorExtractionMethod) -> [RGBColorValue] {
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

}

private extension ImageAnalysisViewModel {

    func extractBucketColors(from samples: [ColorSample]) -> [RGBColorValue] {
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
            .map(\.colorValue)
    }
}

private extension ImageAnalysisViewModel {
    func extractKMeansColors(from samples: [ColorSample]) -> [RGBColorValue] {
        let clusterCount = min(Account.maxLevelDisplayAnalysisColorMaxCount, samples.count)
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
            .map(\.colorValue)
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
    }

    struct ImageAnalysisResult {
        let mainColors: [RGBColorValue]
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

    var colorValue: RGBColorValue {
        let sample = averageSample
        return .init(red: Int(sample.red),
                     green: Int(sample.green),
                     blue: Int(sample.blue))
    }
}
